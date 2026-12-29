import { expect, test } from 'bun:test'

import { kiryuu } from '../../src/sources/kiryuu.ts'
import { replayFetch } from './fixtures.ts'

const respondWithImages = (...urls: string[]) => ({
  'GET https://v8.kiryuu.to/wp-json/wp/v2/manga/278284?_fields=slug': {
    status: 200,
    headers: {},
    body: '{"slug":"solo-leveling"}',
  },
  'GET https://v8.kiryuu.to/manga/solo-leveling/chapter-1.336493/': {
    status: 200,
    headers: {},
    body: `<section data-image-data="1">${urls.map((url) => `<img src="${url}">`).join('')}</section>`,
  },
})

const getPageUrls = (...urls: string[]) =>
  replayFetch(respondWithImages(...urls), () => kiryuu.getPageUrls('278284', '336493'))

test('encodes spaces in image addresses', async () => {
  expect(await getPageUrls('https://cdn.kiryuu.io/v2/S/Solo Leveling/Chapter 00.1/00.jpg')).toEqual([
    'https://cdn.kiryuu.io/v2/S/Solo%20Leveling/Chapter%2000.1/00.jpg',
  ])
})

test('moves uploads from old domains to the current one and leaves other hosts alone', async () => {
  expect(
    await getPageUrls('https://kiryuu02.com/wp-content/uploads/1.png', 'http://cdn.example.com/wp-content/2.png'),
  ).toEqual(['https://v8.kiryuu.to/wp-content/uploads/1.png', 'https://cdn.example.com/wp-content/2.png'])
})
