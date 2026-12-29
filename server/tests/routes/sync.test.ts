import { beforeAll, beforeEach, describe, expect, spyOn, test } from 'bun:test'

import { pool } from '../../src/db.ts'
import {
  type ChapterProgress,
  type LibraryEntry,
  type SyncChanges,
  syncResponseSchema,
} from '../../src/types/sync.ts'
import { createTestApp, password, resetDatabase } from '../helpers/test-app.ts'

const { post, createUser } = createTestApp()
const start = Date.now() - 1_000_000
let users = 0
let token = ''

const manga = (changes: Partial<LibraryEntry> = {}): LibraryEntry => ({
  sourceId: 'komiku',
  mangaKey: 'one-piece',
  title: 'One Piece',
  coverUrl: 'https://image.example.com/cover.webp',
  favorite: false,
  categories: ['Action'],
  addedAt: start,
  updatedAt: start,
  deleted: false,
  ...changes,
})

const chapter = (changes: Partial<ChapterProgress> = {}): ChapterProgress => ({
  sourceId: 'komiku',
  mangaKey: 'one-piece',
  chapterKey: '900.5',
  chapterName: 'Chapter 900.5',
  chapterNumber: 900.5,
  lastPage: 3,
  read: false,
  lastReadAt: start,
  updatedAt: start,
  deleted: false,
  ...changes,
})

const send = (cursor: number, changes: Partial<SyncChanges> = {}, as = token) =>
  post('/sync', { cursor, changes: { library: [], progress: [], ...changes } }, { token: as })

const sync = async (cursor: number, changes: Partial<SyncChanges> = {}, as = token) => {
  const res = await send(cursor, changes, as)
  if (!res.ok) throw new Error(`sync returned ${res.status}: ${await res.text()}`)

  return syncResponseSchema.parse(await res.json())
}

const createDevice = () => {
  let cursor = 0

  return async (changes: Partial<SyncChanges> = {}) => {
    const response = await sync(cursor, changes)
    cursor = response.cursor

    return response.changes
  }
}

const createReader = () => createUser(`reader${users++}@example.com`)

beforeAll(resetDatabase)

beforeEach(async () => {
  token = await createReader()
})

describe('between devices', () => {
  test('rows arrive exactly as they were sent', async () => {
    const [phone, desktop] = [createDevice(), createDevice()]
    await phone({ library: [manga()], progress: [chapter({ lastReadAt: null })] })

    expect(await desktop()).toEqual({ library: [manga()], progress: [chapter({ lastReadAt: null })] })
  })

  test('an edit made offline before another device synced still reaches it', async () => {
    const [phone, desktop] = [createDevice(), createDevice()]
    await desktop({ progress: [chapter({ chapterKey: '2', updatedAt: start + 1000 })] })
    await phone({ progress: [chapter({ chapterKey: '1', updatedAt: start })] })

    expect((await desktop()).progress.map((row) => row.chapterKey)).toEqual(['1'])
  })

  test('reading the same chapter on two devices keeps one row with the newest page', async () => {
    const [phone, desktop] = [createDevice(), createDevice()]
    await phone({ progress: [chapter({ lastPage: 9, updatedAt: start + 2 })] })
    const received = await desktop({ progress: [chapter({ lastPage: 4, updatedAt: start + 1 })] })

    expect(received.progress).toEqual([chapter({ lastPage: 9, updatedAt: start + 2 })])
    expect((await createDevice()()).progress).toHaveLength(1)
  })

  test('removing a manga reaches other devices and keeps its title for history', async () => {
    const [phone, desktop] = [createDevice(), createDevice()]
    await phone({ library: [manga()] })
    await desktop()
    await phone({ library: [manga({ deleted: true, updatedAt: start + 1 })] })

    expect((await desktop()).library).toEqual([manga({ deleted: true, updatedAt: start + 1 })])
  })

  test('a device with a fast clock cannot block later edits from others', async () => {
    const [phone, desktop] = [createDevice(), createDevice()]
    const nextYear = Date.now() + 365 * 24 * 60 * 60 * 1000
    await phone({ progress: [chapter({ lastPage: 1, updatedAt: nextYear, lastReadAt: nextYear })] })
    const [received] = (await desktop()).progress
    expect(received?.updatedAt).toBeLessThanOrEqual(Date.now())
    expect(received?.lastReadAt).toBeLessThanOrEqual(Date.now())

    await Bun.sleep(2)
    await desktop({ progress: [chapter({ lastPage: 2, updatedAt: Date.now() })] })
    expect((await phone()).progress[0]?.lastPage).toBe(2)
  })
})

describe('reliability', () => {
  test('a rejected request changes nothing', async () => {
    const invalid = await send(0, { library: [manga()], progress: [chapter({ lastPage: -1 })] })

    expect(invalid.status).toBe(400)
    expect((await sync(0)).changes).toEqual({ library: [], progress: [] })
  })

  test('a database failure halfway changes nothing', async () => {
    await pool.query('alter table progress add constraint broken check (last_page <> 13)')
    const logged = spyOn(console, 'error').mockImplementation(() => {})
    const failed = await send(0, { library: [manga()], progress: [chapter({ lastPage: 13 })] })
    logged.mockRestore()
    await pool.query('alter table progress drop constraint broken')

    expect(failed.status).toBe(500)
    expect(await sync(0)).toEqual({ cursor: 0, hasMore: false, changes: { library: [], progress: [] } })
  })

  test('repeating a sync after a lost response sends nothing new to others', async () => {
    const desktop = createDevice()
    await sync(0, { library: [manga()], progress: [chapter()] })
    await desktop()
    await sync(0, { library: [manga()], progress: [chapter()] })

    expect(await desktop()).toEqual({ library: [], progress: [] })
  })

  test('a slow sync overtaken by a fast one is not skipped', async () => {
    await pool.query(`
      create function delay_slow_chapter() returns trigger language plpgsql as
        $$ begin if new.chapter_key = 'slow' then perform pg_sleep(0.4); end if; return new; end $$;
      create trigger delay before insert on progress for each row execute function delay_slow_chapter();
    `)
    const desktop = createDevice()
    const slow = sync(0, { progress: [chapter({ chapterKey: 'slow' })] })
    await Bun.sleep(150)
    await sync(0, { progress: [chapter({ chapterKey: 'fast' })] })
    const first = await desktop()
    await slow
    const second = await desktop()
    await pool.query('drop function delay_slow_chapter cascade')

    const received = [...first.progress, ...second.progress].map((row) => row.chapterKey)
    expect(received.toSorted()).toEqual(['fast', 'slow'])
  })

  test('a large history arrives in pages without gaps', async () => {
    const rows = Array.from({ length: 1200 }, (_, index) => chapter({ chapterKey: String(index) }))
    for (let from = 0; from < rows.length; from += 500) await sync(0, { progress: rows.slice(from, from + 500) })

    const keys: string[] = []
    let response = await sync(0)
    keys.push(...response.changes.progress.map((row) => row.chapterKey))
    while (response.hasMore) {
      response = await sync(response.cursor)
      keys.push(...response.changes.progress.map((row) => row.chapterKey))
    }

    expect(keys).toEqual(rows.map((row) => row.chapterKey))
  })

  test('a cursor from before a database restore pulls everything again', async () => {
    await sync(0, { library: [manga()] })

    expect((await sync(999_999)).changes.library).toHaveLength(1)
  })
})

describe('access', () => {
  test('needs a valid token', async () => {
    expect((await post('/sync', { cursor: 0, changes: { library: [], progress: [] } })).status).toBe(401)
  })

  test('users never see or change each other\'s rows', async () => {
    const other = await createReader()
    await sync(0, { library: [manga()], progress: [chapter()] })
    const received = await sync(0, { library: [manga({ title: 'Mine', updatedAt: start + 5 })] }, other)

    expect(received.changes).toEqual({ library: [manga({ title: 'Mine', updatedAt: start + 5 })], progress: [] })
    expect((await sync(0)).changes.library).toEqual([manga()])
  })

  test('deleting an account deletes its library and progress', async () => {
    const count = async () => {
      const { rows } = await pool.query<{ count: number }>(
        'select (select count(*) from library) + (select count(*) from progress) + (select count(*) from sync_state) as count',
      )

      return rows[0]?.count
    }
    const before = await count()
    await sync(0, { library: [manga()], progress: [chapter()] })
    await post('/auth/delete-user', { password }, { token })

    expect(await count()).toBe(before)
  })
})

describe('input limits', () => {
  test.each([
    ['the same manga twice', { library: [manga(), manga()] }],
    ['the same chapter twice', { progress: [chapter(), chapter()] }],
    ['too many rows', { progress: Array.from({ length: 501 }, (_, i) => chapter({ chapterKey: String(i) })) }],
    ['a null character', { library: [manga({ title: 'a\0b' })] }],
    ['broken unicode', { library: [manga({ title: 'a\ud800' })] }],
    ['an insecure cover address', { library: [manga({ coverUrl: 'http://example.com/a.jpg' })] }],
  ])('rejects %s', async (_name, changes) => {
    expect((await send(0, changes)).status).toBe(400)
  })

  test('rejects invalid JSON and oversized bodies', async () => {
    const { app } = createTestApp()
    const request = (body: string) =>
      app.request('/sync', { method: 'POST', body, headers: { Authorization: `Bearer ${token}` } })

    expect((await request('{')).status).toBe(400)
    expect((await request('x'.repeat(3 * 1024 * 1024))).status).toBe(413)
  })
})

test('an account cannot store more than its limit, but can still change what it has', async () => {
  await pool.query(
    `insert into library select u.id, 'komiku', 'filler-' || n, 't', null, false, '[]', 1, 1, false, 1000000 + n
     from "user" u cross join generate_series(1, 5000) n
     where u.id = (select "userId" from session where token = $1)`,
    [token.split('.')[0]],
  )

  const added = await send(0, { library: [manga({ mangaKey: 'one-too-many' })] })
  expect(added.status).toBe(409)
  expect(await added.json()).toEqual({ error: 'storage-full' })

  const changed = await send(0, { library: [manga({ mangaKey: 'filler-1', title: 'changed' })] })
  expect(changed.status).toBe(200)
})
