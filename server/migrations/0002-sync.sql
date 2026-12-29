create table sync_state (
  user_id text primary key references "user" (id) on delete cascade,
  seq bigint not null
);

create table library (
  user_id text not null references "user" (id) on delete cascade,
  source_id text not null,
  manga_key text not null,
  title text not null,
  cover_url text,
  favorite boolean not null,
  categories jsonb not null,
  added_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null,
  server_seq bigint not null,
  primary key (user_id, source_id, manga_key)
);

create table progress (
  user_id text not null references "user" (id) on delete cascade,
  source_id text not null,
  manga_key text not null,
  chapter_key text not null,
  chapter_name text not null,
  chapter_number double precision not null,
  last_page integer not null,
  read boolean not null,
  last_read_at bigint,
  updated_at bigint not null,
  deleted boolean not null,
  server_seq bigint not null,
  primary key (user_id, source_id, manga_key, chapter_key)
);

create unique index library_user_seq_idx on library (user_id, server_seq);
create unique index progress_user_seq_idx on progress (user_id, server_seq);
