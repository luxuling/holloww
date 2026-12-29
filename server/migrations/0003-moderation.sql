alter table "user" add column "blocked" boolean not null default false;

create table settings (
  id boolean primary key default true check (id),
  signup_open boolean not null
);

insert into settings (signup_open) values (false);
