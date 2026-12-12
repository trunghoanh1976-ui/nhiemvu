-- Security hardening for the shared task system.
-- Apply only after the initial migration has been reviewed in an approved test project.

-- Explicit table privileges: RLS remains the row-level authorization boundary.
revoke all on table
  public.units, public.profiles, public.unit_members, public.documents,
  public.tasks, public.task_updates, public.directives, public.audit_logs,
  public.task_attachments
from anon, authenticated;

grant select, insert, update, delete on table
  public.units, public.profiles, public.unit_members, public.documents,
  public.tasks, public.task_updates, public.directives, public.audit_logs,
  public.task_attachments
to authenticated;

-- No anonymous access to application helper functions.
revoke all on function public.current_app_role() from public, anon;
revoke all on function public.is_unit_member(uuid) from public, anon;
revoke all on function public.can_view_task(uuid) from public, anon;
grant execute on function public.current_app_role() to authenticated;
grant execute on function public.is_unit_member(uuid) to authenticated;
grant execute on function public.can_view_task(uuid) to authenticated;

-- Tighten unit-role updates: unit users may change only progress, status,
-- result and note. Server-maintained and assignment fields are immutable to them.
create or replace function public.guard_unit_task_update()
returns trigger
language plpgsql
security definer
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
      or new.created_at is distinct from old.created_at
      or new.completed_at is distinct from old.completed_at
      or new.updated_at is distinct from old.updated_at
      or new.updated_by is distinct from old.updated_by
      or new.legacy_id is distinct from old.legacy_id
    then
      raise exception 'Tài khoản đơn vị chỉ được cập nhật tiến độ, trạng thái, kết quả và ghi chú.';
    end if;
    if not public.is_unit_member(old.unit_id) then
      raise exception 'Không có quyền cập nhật nhiệm vụ của đơn vị khác.';
    end if;
  end if;

  -- Server owns audit timestamps and actor identity for every role.
  new.updated_by = auth.uid();
  new.updated_at = now();

  -- Completion date is server-derived; a unit cannot forge it.
  if new.status = 'done' then
    new.completed_at = coalesce(old.completed_at, current_date);
  else
    new.completed_at = null;
  end if;
  return new;
end;
$$;

-- Do not allow direct client writes to audit logs. Trigger functions write them
-- under their definer privileges; clients read them only through the RLS policy.
drop policy if exists audit_logs_insert on public.audit_logs;

-- Profiles are provisioned by a trusted administrator workflow, not by self-signup.
-- Authenticated users may read only their own profile unless office/admin policy permits.
drop policy if exists profiles_admin_manage on public.profiles;
create policy profiles_admin_manage on public.profiles
for all to authenticated
using (public.current_app_role() = 'admin')
with check (public.current_app_role() = 'admin');

-- Do not allow client-side changes/deletes to history or directives.
drop policy if exists task_updates_insert on public.task_updates;
create policy task_updates_insert on public.task_updates
for insert to authenticated
with check (
  updated_by = auth.uid()
  and (
    public.current_app_role() in ('admin','office')
    or (public.current_app_role() = 'unit' and public.can_view_task(task_id))
  )
);
drop policy if exists directives_insert on public.directives;
create policy directives_insert on public.directives
for insert to authenticated
with check (
  issued_by = auth.uid()
  and public.current_app_role() in ('admin','office','leader')
);

-- The application must never expose the service-role key to a browser.
