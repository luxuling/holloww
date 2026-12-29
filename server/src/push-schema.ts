import { sql } from './db.ts'

const schema = await Bun.file(new URL('../schema.sql', import.meta.url)).text()

for (const statement of schema.split(';')) {
  const trimmed = statement.trim()
  if (trimmed) await sql.query(trimmed)
}

console.log('schema pushed')
