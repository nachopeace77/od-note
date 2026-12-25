-- OD Note: estructura de la base de datos (ya aplicada en el proyecto od-note)

create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 200),
  work text,
  steps jsonb not null default '{}'::jsonb,
  prio text check (prio in ('alta','media','baja')),
  due date,
  done boolean not null default false,
  done_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index tasks_user_idx on public.tasks(user_id);

create table public.settings (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  dim real not null default 0.45,
  bg_path text,
  logo_path text,
  updated_at timestamptz not null default now()
);

alter table public.tasks enable row level security;
alter table public.settings enable row level security;

create policy "tasks own select" on public.tasks for select to authenticated using ((select auth.uid()) = user_id);
create policy "tasks own insert" on public.tasks for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "tasks own update" on public.tasks for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "tasks own delete" on public.tasks for delete to authenticated using ((select auth.uid()) = user_id);

create policy "settings own select" on public.settings for select to authenticated using ((select auth.uid()) = user_id);
create policy "settings own insert" on public.settings for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "settings own update" on public.settings for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

create or replace function public.touch_updated_at() returns trigger language plpgsql set search_path = '' as $$
begin new.updated_at = now(); return new; end; $$;
create trigger tasks_touch before update on public.tasks for each row execute function public.touch_updated_at();
create trigger settings_touch before update on public.settings for each row execute function public.touch_updated_at();

alter publication supabase_realtime add table public.tasks;
alter publication supabase_realtime add table public.settings;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', false, 10485760, array['image/jpeg','image/png','image/webp','image/svg+xml']);

create policy "media own read" on storage.objects for select to authenticated using (bucket_id = 'media' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "media own insert" on storage.objects for insert to authenticated with check (bucket_id = 'media' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "media own update" on storage.objects for update to authenticated using (bucket_id = 'media' and (storage.foldername(name))[1] = (select auth.uid())::text);
create policy "media own delete" on storage.objects for delete to authenticated using (bucket_id = 'media' and (storage.foldername(name))[1] = (select auth.uid())::text);
