import { z } from 'zod'

import type { MangaStatus, MangaSummary } from '../types/source.ts'
import { decodeEntities, htmlToText } from '../utils/html.ts'
import { SourceError } from '../utils/source-error.ts'
import { defineSource } from './define-source.ts'

const ID = 'kiryuu'
const AJAX = '/wp-admin/admin-ajax.php'
const MANGA = '/wp-json/wp/v2/manga'
const MANGA_FIELDS = 'id,slug,title,content,metadata.meta.thumbnail,metadata.tax'

const mangaSchema = z.object({
  id: z.number(),
  slug: z.string(),
  title: z.object({ rendered: z.string() }),
  content: z.object({ rendered: z.string() }),
  metadata: z.object({
    meta: z.object({ thumbnail: z.string().nullish() }),
    tax: z.array(z.object({ name: z.string(), slug: z.string(), taxonomy: z.string() })),
  }),
})

const slugSchema = mangaSchema.pick({ slug: true })

type Manga = z.infer<typeof mangaSchema>

const statuses: Record<string, MangaStatus> = {
  ongoing: 'ongoing',
  completed: 'completed',
  'on-hiatus': 'hiatus',
  hiatus: 'hiatus',
}

const getTerms = (manga: Manga, taxonomy: string) =>
  manga.metadata.tax.filter((term) => term.taxonomy === taxonomy)

const isNovel = (manga: Manga) => getTerms(manga, 'type').some((term) => term.slug === 'novel')

const toSummary = (manga: Manga): MangaSummary => ({
  key: String(manga.id),
  title: decodeEntities(manga.title.rendered),
  coverUrl: manga.metadata.meta.thumbnail || null,
})

const parseSearchPage = (html: string, page: number) => {
  const slugs = new Set<string>()
  let hasNextPage = false

  new HTMLRewriter()
    .on('a[href*="/manga/"]', {
      element: (link) => {
        const slug = link.getAttribute('href')?.match(/\/manga\/([^/]+)\/$/)?.[1]
        if (slug) slugs.add(slug)
      },
    })
    .on('button[onclick]', {
      element: (button) => {
        if (button.getAttribute('onclick')?.includes(`'page', '${page + 1}'`)) hasNextPage = true
      },
    })
    .transform(html)

  if (slugs.size === 0 && !html.includes('No results found')) {
    throw new SourceError(ID, 'changed', 'search page has no recognizable results')
  }

  return { slugs: [...slugs], hasNextPage }
}

const parseChapters = (html: string) => {
  const chapters: { key: string; number: string; date: string | null }[] = []
  let hasList = false

  new HTMLRewriter()
    .on('#chapter-list', { element: () => void (hasList = true) })
    .on('[data-chapter-number]', {
      element: (row) => {
        chapters.push({ key: '', number: row.getAttribute('data-chapter-number') ?? '', date: null })
      },
    })
    .on('[data-chapter-number] a[href*="/chapter-"]', {
      element: (link) => {
        const chapter = chapters.at(-1)
        if (chapter) chapter.key = link.getAttribute('href')?.match(/\.(\d+)\/$/)?.[1] ?? ''
      },
    })
    .on('[data-chapter-number] time', {
      element: (time) => {
        const chapter = chapters.at(-1)
        if (chapter) chapter.date = time.getAttribute('datetime')
      },
    })
    .transform(html)

  if (!hasList) throw new SourceError(ID, 'changed', 'chapter list is missing')

  return chapters.map(({ key, number, date }) => ({
    key,
    name: `Chapter ${number}`,
    number: Number.parseFloat(number),
    publishedAt: date ? Date.parse(date) : null,
  }))
}

// Old chapters still point to earlier domains of the site, which no longer serve their uploads.
const toCurrentDomain = (url: string, origin: string) =>
  url.replace(/^https?:\/\/[^/]*kiryuu[^/]*(?=\/wp-content\/)/, origin)

const parsePageUrls = (html: string) => {
  const urls: string[] = []

  new HTMLRewriter()
    .on('section[data-image-data] img', {
      element: (image) => void urls.push(decodeEntities(image.getAttribute('src') ?? '')),
    })
    .transform(html)

  return urls
}

export const kiryuu = defineSource({
  id: ID,
  name: 'Kiryuu',
  baseUrl: 'https://v8.kiryuu.to',
  requestsPerSecond: 4,
  mangaKey: /^\d+$/,
  chapterKey: /^\d+$/,

  create: (site) => {
    const getMangaBySlugs = async (slugs: string[]) => {
      if (slugs.length === 0) return []

      const found = await site.getJson(MANGA, z.array(mangaSchema), {
        query: { 'slug[]': slugs, per_page: slugs.length, _fields: MANGA_FIELDS },
      })
      if (found.length === 0) throw new SourceError(ID, 'changed', 'search results have no matching manga')

      const bySlug = new Map(found.map((manga) => [manga.slug, manga]))

      return slugs.flatMap((slug) => bySlug.get(slug) ?? [])
    }

    const getList = async (page: number, orderby: string, query: string) => {
      const html = await site.getText(AJAX, {
        query: { action: 'advanced_search' },
        form: { page: String(page), order: 'desc', orderby, query },
      })
      const { slugs, hasNextPage } = parseSearchPage(html, page)
      const mangas = await getMangaBySlugs(slugs)

      return { items: mangas.filter((manga) => !isNovel(manga)).map(toSummary), hasNextPage }
    }

    return {
      list: (sort, page) => getList(page, sort === 'popular' ? 'popular' : 'updated', ''),

      search: (query, page) => getList(page, 'popular', query),

      getDetails: async (mangaKey) => {
        const manga = await site.getJson(`${MANGA}/${mangaKey}`, mangaSchema, {
          query: { _fields: MANGA_FIELDS },
        })

        return {
          ...toSummary(manga),
          description: htmlToText(manga.content.rendered),
          status: statuses[getTerms(manga, 'status')[0]?.slug ?? ''] ?? 'unknown',
          genres: getTerms(manga, 'genre').map((term) => decodeEntities(term.name)),
        }
      },

      getChapters: async (mangaKey) =>
        parseChapters(await site.getText(AJAX, { query: { action: 'chapter_list', manga_id: mangaKey, page: 1 } })),

      // The site finds a chapter by the ID that ends its address and ignores the number before it.
      // NOTE: the shorter /?p=<id> can lead to a different chapter.
      getPageUrls: async (mangaKey, chapterKey) => {
        const { slug } = await site.getJson(`${MANGA}/${mangaKey}`, slugSchema, { query: { _fields: 'slug' } })
        const html = await site.getText(`/manga/${slug}/chapter-1.${chapterKey}/`)

        return parsePageUrls(html).map((url) => toCurrentDomain(url, site.origin))
      },
    }
  },
})
