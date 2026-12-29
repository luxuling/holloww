import { expect, test } from 'bun:test'

import { htmlToText } from '../../src/utils/html.ts'

test('turns WordPress HTML into plain text', () => {
  expect(htmlToText('<p>He&#8217;s back&#x2026;</p><p>A &amp; B &unknown;</p>\n')).toBe('He’s back…\nA & B &unknown;')
})

test('decodes each entity only once', () => {
  expect(htmlToText('&amp;lt;b&amp;gt;')).toBe('&lt;b&gt;')
})
