-- Vinh Hoang shared task system
-- PostgreSQL / Supabase migration. Apply only to a reviewed, approved project.
-- Does not modify the live GitHub Pages application.

create extension if not exists pgcrypto;

do $$ begin
  create type public.app_role as enum ('admin','office','leader','unit');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.task_source as enum ('province','commune');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.task_status as enum ('doing','done');
exception when duplicate_object then null; end $$;

create table if not exists public.units (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  code text unique,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  role public.app_role not null default 'unit',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.unit_members (
  unit_id uuid not null references public.units(id) on delete restrict,
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (unit_id, user_id)
);

create table if not exists public.documents (
  id uuid primary key default gen_random_uuid(),
  legacy_id text unique,
  name text not null,
  agency text,
  document_date date,
  summary text,
  created_by uuid references public.profiles(user_id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  legacy_id text unique,
  title text not null,
  source public.task_source not null,
  document_code text,
  unit_id uuid not null references public.units(id) on delete restrict,
  responsible_person text,
  assigned_date date,
  deadline date not null,
  status public.task_status not null default 'doing',
  progress smallint not null default 0 check (progress between 0 and 100),
  result text,
  note text,
  document_id uuid references public.documents(id) on delete set null,
  completed_at date,
  created_by uuid references public.profiles(user_id) on delete set null,
  updated_by uuid references public.profiles(user_id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check ((status <> 'done') or (progress = 100))
);

create index if not exists tasks_unit_id_idx on public.tasks(unit_id);
create index if not exists tasks_deadline_idx on public.tasks(deadline);
create index if not exists tasks_status_idx on public.tasks(status);
create index if not exists tasks_source_idx on public.tasks(source);
create index if not exists tasks_document_id_idx on public.tasks(document_id);

create table if not exists public.task_updates (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  updated_by uuid references public.profiles(user_id) on delete set null,
  progress smallint not null check (progress between 0 and 100),
  status public.task_status not null,
  result text,
  note text,
  update_note text,
  created_at timestamptz not null default now()
);
create index if not exists task_updates_task_created_idx
  on public.task_updates(task_id, created_at desc);

create table if not exists public.directives (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  content text not null,
  issued_by uuid not null references public.profiles(user_id) on delete restrict,
  issued_at timestamptz not null default now(),
  due_date date,
  created_at timestamptz not null default now()
);
create index if not exists directives_task_idx on public.directives(task_id);

create table if not exists public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(user_id) on delete set null,
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists audit_logs_created_idx on public.audit_logs(created_at desc);
create index if not exists audit_logs_actor_idx on public.audit_logs(actor_id);

create table if not exists public.task_attachments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  storage_path text not null,
  file_name text not null,
  content_type text,
  file_size bigint check (file_size is null or file_size >= 0),
  uploaded_by uuid references public.profiles(user_id) on delete set null,
  created_at timestamptz not null default now()
);

create or replace function public.current_app_role()
returns public.app_role
language sql stable security definer
set search_path = public
as $$
  select p.role from public.profiles p
  where p.user_id = auth.uid() and p.is_active = true
  limit 1;
$$;

create or replace function public.is_unit_member(target_unit uuid)
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.unit_members um
    join public.profiles p on p.user_id = um.user_id
    where um.unit_id = target_unit
      and um.user_id = auth.uid()
      and p.is_active = true
  );
$$;

create or replace function public.can_view_task(target_task uuid)
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.tasks t
    where t.id = target_task
      and (
        public.current_app_role() in ('admin','office','leader')
        or (public.current_app_role() = 'unit' and public.is_unit_member(t.unit_id))
      )
  );
$$;

create or replace function public.set_updated_at()
returns trigger language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists units_set_updated_at on public.units;
create trigger units_set_updated_at before update on public.units
for each row execute function public.set_updated_at();
drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles
for each row execute function public.set_updated_at();
drop trigger if exists documents_set_updated_at on public.documents;
create trigger documents_set_updated_at before update on public.documents
for each row execute function public.set_updated_at();
drop trigger if exists tasks_set_updated_at on public.tasks;
create trigger tasks_set_updated_at before update on public.tasks
for each row execute function public.set_updated_at();

-- Unit accounts may update progress fields only; protect assignment and task master data.
create or replace function public.guard_unit_task_update()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  if public.current_app_role() = 'unit' then
    if new.title is distinct from old.title
      or new.source is distinct from old.source
      or new.document_code is distinct from old.document_code
      or new.unit_id is distinct from old.unit_id
      or new.responsible_person is distinct from old.responsible_person
      or new.assigned_date is distinct from old.assigned_date
      or new.deadline is distinct from old.deadline
      or new.document_id is distinct from old.document_id
      or new.created_by is distinct from old.created_by
    then
      raise exception 'Tài khoản đơn vị không có quyền sửa thông tin giao nhiệm vụ.';
    end if;
    if not public.is_unit_member(old.unit_id) then
      raise exception 'Không có quyền cập nhật nhiệm vụ của đơn vị khác.';
    end if;
  end if;
  new.updated_by = auth.uid();
  return new;
end;
$$;

drop trigger if exists tasks_guard_unit_update on public.tasks;
create trigger tasks_guard_unit_update before update on public.tasks
for each row execute function public.guard_unit_task_update();

alter table public.units enable row level security;
alter table public.profiles enable row level security;
alter table public.unit_members enable row level security;
alter table public.documents enable row level security;
alter table public.tasks enable row level security;
alter table public.task_updates enable row level security;
alter table public.directives enable row level security;
alter table public.audit_logs enable row level security;
alter table public.task_attachments enable row level security;

-- Units: all signed-in roles can read active unit names; admin/office manage the directory.
drop policy if exists units_read on public.units;
create policy units_read on public.units for select to authenticated
using (is_active or public.current_app_role() in ('admin','office'));
drop policy if exists units_manage on public.units;
create policy units_manage on public.units for all to authenticated
using (public.current_app_role() in ('admin','office'))
with check (public.current_app_role() in ('admin','office'));

-- Profiles: a user can read their own profile; admin/office can view profiles for administration.
drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated
using (user_id = auth.uid() or public.current_app_role() in ('admin','office'));
drop policy if exists profiles_admin_manage on public.profiles;
create policy profiles_admin_manage on public.profiles for all to authenticated
using (public.current_app_role() = 'admin')
with check (public.current_app_role() = 'admin');

drop policy if exists unit_members_read on public.unit_members;
create policy unit_members_read on public.unit_members for select to authenticated
using (user_id = auth.uid() or public.current_app_role() in ('admin','office','leader'));
drop policy if exists unit_members_manage on public.unit_members;
create policy unit_members_manage on public.unit_members for all to authenticated
using (public.current_app_role() in ('admin','office'))
with check (public.current_app_role() in ('admin','office'));

drop policy if exists documents_read on public.documents;
create policy documents_read on public.documents for select to authenticated
using (
  public.current_app_role() in ('admin','office','leader')
  or exists (
    select 1 from public.tasks t
    where t.document_id = documents.id
      and public.is_unit_member(t.unit_id)
  )
);
drop policy if exists documents_manage on public.documents;
create policy documents_manage on public.documents for all to authenticated
using (public.current_app_role() in ('admin','office'))
with check (public.current_app_role() in ('admin','office'));

drop policy if exists tasks_read on public.tasks;
create policy tasks_read on public.tasks for select to authenticated
using (
  public.current_app_role() in ('admin','office','leader')
  or (public.current_app_role() = 'unit' and public.is_unit_member(unit_id))
);
drop policy if exists tasks_insert on public.tasks;
create policy tasks_insert on public.tasks for insert to authenticated
with check (public.current_app_role() in ('admin','office'));
drop policy if exists tasks_update on public.tasks;
create policy tasks_update on public.tasks for update to authenticated
using (
  public.current_app_role() in ('admin','office')
  or (public.current_app_role() = 'unit' and public.is_unit_member(unit_id))
)
with check (
  public.current_app_role() in ('admin','office')
  or (public.current_app_role() = 'unit' and public.is_unit_member(unit_id))
);
drop policy if exists tasks_delete on public.tasks;
create policy tasks_delete on public.tasks for delete to authenticated
using (public.current_app_role() in ('admin','office'));

drop policy if exists task_updates_read on public.task_updates;
create policy task_updates_read on public.task_updates for select to authenticated
using (public.can_view_task(task_id));
drop policy if exists task_updates_insert on public.task_updates;
create policy task_updates_insert on public.task_updates for insert to authenticated
with check (
  updated_by = auth.uid()
  and (
    public.current_app_role() in ('admin','office')
    or (public.current_app_role() = 'unit' and public.can_view_task(task_id))
  )
);

drop policy if exists directives_read on public.directives;
create policy directives_read on public.directives for select to authenticated
using (public.can_view_task(task_id));
drop policy if exists directives_insert on public.directives;
create policy directives_insert on public.directives for insert to authenticated
with check (
  issued_by = auth.uid()
  and public.current_app_role() in ('admin','office','leader')
);

drop policy if exists audit_logs_read on public.audit_logs;
create policy audit_logs_read on public.audit_logs for select to authenticated
using (public.current_app_role() in ('admin','office'));
drop policy if exists audit_logs_insert on public.audit_logs;
create policy audit_logs_insert on public.audit_logs for insert to authenticated
with check (actor_id = auth.uid());

drop policy if exists attachments_read on public.task_attachments;
create policy attachments_read on public.task_attachments for select to authenticated
using (public.can_view_task(task_id));
drop policy if exists attachments_insert on public.task_attachments;
create policy attachments_insert on public.task_attachments for insert to authenticated
with check (
  uploaded_by = auth.uid()
  and public.can_view_task(task_id)
);

-- Seed the units already present in the current application.
insert into public.units (name, code, sort_order) values
 ('Thường trực Đảng ủy','TTDU',1),
 ('Văn phòng Đảng ủy','VPDU',2),
 ('Ban Xây dựng Đảng','BXDĐ',3),
 ('Ủy ban Kiểm tra Đảng ủy','UBKT',4),
 ('HĐND xã','HĐND',5),
 ('UBND xã','UBND',6),
 ('Ủy ban MTTQ Việt Nam xã','MTTQ',7),
 ('Công an xã','CAX',8),
 ('Ban Chỉ huy Quân sự xã','BCHQS',9),
 ('Các chi bộ trực thuộc','CHIBO',10)
on conflict (name) do nothing;

-- IMPORTANT: create auth users through the approved Auth administration flow,
-- then create their profiles and unit_members rows. Never insert passwords here.

-- Keep a durable history whenever progress/result/status changes.
create or replace function public.record_task_update()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  if new.progress is distinct from old.progress
    or new.status is distinct from old.status
    or new.result is distinct from old.result
    or new.note is distinct from old.note
  then
    insert into public.task_updates
      (task_id, updated_by, progress, status, result, note, update_note)
    values
      (new.id, auth.uid(), new.progress, new.status, new.result, new.note, null);

    insert into public.audit_logs(actor_id, action, entity_type, entity_id, details)
    values (
      auth.uid(),
      'update',
      'task',
      new.id::text,
      jsonb_build_object(
        'progress_changed', new.progress is distinct from old.progress,
        'status_changed', new.status is distinct from old.status,
        'result_changed', new.result is distinct from old.result,
        'note_changed', new.note is distinct from old.note
      )
    );
  end if;
  return new;
end;
$$;

drop trigger if exists tasks_record_progress_history on public.tasks;
create trigger tasks_record_progress_history
after update on public.tasks
for each row execute function public.record_task_update();

create or replace function public.record_task_creation()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.audit_logs(actor_id, action, entity_type, entity_id, details)
  values (auth.uid(), 'insert', 'task', new.id::text,
          jsonb_build_object('legacy_id', new.legacy_id, 'source', new.source));
  return new;
end;
$$;

drop trigger if exists tasks_record_creation on public.tasks;
create trigger tasks_record_creation
after insert on public.tasks
for each row execute function public.record_task_creation();
