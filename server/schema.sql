create table if not exists manga (
  id text primary key,
  user_id text not null,
  source text not null,
  source_manga_key text not null,
  title text not null,
  cover_url text,
  favorite boolean not null default false,
  categories jsonb not null default '[]',
  added_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create table if not exists history (
  id text primary key,
  user_id text not null,
  manga_id text not null,
  chapter_key text not null,
  chapter_number double precision not null,
  page integer not null default 0,
  last_read_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create index if not exists manga_user_updated_idx on manga (user_id, updated_at);
create index if not exists history_user_updated_idx on history (user_id, updated_at);
