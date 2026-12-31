-- Ordered V1 to V2 upgrade. Record each structural change here before applying
-- its new section in development. Rehearse the complete file on a fresh
-- synthetic V1 environment before a manually approved production release.

-- C2. Apply once, coordinated with the media UI rollout.
begin;
alter table public.site_media add column deletion_started_at timestamptz;
revoke truncate, references, trigger, maintain on public.site_media from anon, authenticated;
alter policy "Active users can read site media" on public.site_media using (
 deletion_started_at is null and public.is_active_user() and exists (
 select from public.sites s where s.id=site_id and not s.is_deleted
 and (public.current_app_role() in ('admin','client') or
 (public.current_app_role()='site_manager' and s.site_manager_id=auth.uid()))));

-- Short lived upload authorizations. No slots reserved. Only the service RPC can consume one.
create table public.media_uploads (
 id uuid primary key default gen_random_uuid(),
 site_id uuid not null references public.sites(id) on delete cascade,
 actor uuid not null references public.profiles(id) on delete cascade,
 bytes integer not null check(bytes between 1 and 10485760),
 expires_at timestamptz not null default now()+interval '15 minutes'
);
alter table public.media_uploads enable row level security;
revoke all on public.media_uploads from public, anon, authenticated, service_role;

-- V1 checklist RPC already locks the site. Protect other status writers too.
create function public.require_installation_images() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if (select count(*) from public.site_media where site_id=new.id
     and media_type='image' and deletion_started_at is null) < 3 then
   raise exception 'minimum_images';
 end if;
 return new;
end $$;
revoke all on function public.require_installation_images() from public,anon,authenticated,service_role;
create trigger require_installation_images before update of status on public.sites
for each row when (new.status='completed' and old.status is distinct from new.status)
execute function public.require_installation_images();

-- Edge authenticates the actor. Lock profile, then site, matching the checklist writer.
create function public.media_operation(
 p_actor uuid, p_site uuid, p_action text, p_id uuid default null,
 p_bytes integer default null, p_object uuid default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 r public.app_role;
 s public.sites;
 m public.site_media;
 ticket public.media_uploads;
 n integer;
 used_bytes bigint;
begin
 select role into r from public.profiles where id=p_actor and is_active for share;
 if not found then raise exception 'denied'; end if;
 select * into s from public.sites where id=p_site and not is_deleted for update;
 if not found or (r='site_manager' and s.site_manager_id is distinct from p_actor)
    or (r='client' and p_action <> 'list') then raise exception 'denied'; end if;

 select count(*),coalesce(sum(file_size),0) into n,used_bytes
 from public.site_media where site_id=p_site and media_type='image';

 if p_action='list' then
   return jsonb_build_object('role',r,'slots',greatest(0,5-n),'items',coalesce((
     select jsonb_agg(jsonb_build_object('id',id,'key',storage_key,
      'deleting',deletion_started_at is not null) order by uploaded_at,id)
     from public.site_media where site_id=p_site and media_type='image'
     and (r='admin' or deletion_started_at is null)), '[]'::jsonb));
 end if;

 select * into m from public.site_media
 where id=p_id and site_id=p_site and media_type='image';
 if p_action in ('delete','removed') then
   if r<>'admin' then raise exception 'denied'; end if;
   if m.id is null then return '{"done":true}'; end if;
   if p_action='delete' then
     if m.deletion_started_at is null then
       if s.status='completed' and (select count(*) from public.site_media
         where site_id=p_site and media_type='image' and deletion_started_at is null)<=3
       then raise exception 'minimum_images'; end if;
       update public.site_media set deletion_started_at=now() where id=p_id;
     end if;
     return jsonb_build_object('key',m.storage_key);
   end if;
   if m.deletion_started_at is null then raise exception 'denied'; end if;
   delete from public.site_media where id=p_id;
   insert into public.audit_logs(actor_id,action,entity_type,entity_id,old_values)
   values(p_actor,'delete_site_image','site_media',p_id,to_jsonb(m));
   return '{"done":true}';
 end if;

 if p_action='start' then
   if n>=5 or used_bytes+p_bytes>52428800 then raise exception 'capacity'; end if;
   delete from public.media_uploads where site_id=p_site and expires_at<now();
   insert into public.media_uploads(site_id,actor,bytes) values(p_site,p_actor,p_bytes)
   returning * into ticket;
   return jsonb_build_object('id',ticket.id);
 end if;
 if m.id is not null then
   if m.uploaded_by<>p_actor or m.deletion_started_at is not null then raise exception 'denied'; end if;
   return jsonb_build_object('done',true,'key',m.storage_key);
 end if;
 select * into ticket from public.media_uploads where id=p_id and actor=p_actor
 and site_id=p_site and expires_at>clock_timestamp();
 if not found then raise exception 'expired'; end if;
 if n>=5 or used_bytes+ticket.bytes>52428800 then raise exception 'capacity'; end if;
 if p_action='check' then return jsonb_build_object('bytes',ticket.bytes); end if;
 if p_action<>'register' or p_object is null or p_bytes is distinct from ticket.bytes then
    raise exception 'invalid'; end if;
 insert into public.site_media(id,site_id,storage_key,file_name,media_type,mime_type,file_size,uploaded_by)
 values(p_id,p_site,'images/'||p_site||'/'||p_object||'.jpg',p_id||'.jpg','image','image/jpeg',p_bytes,p_actor)
 returning * into m;
 delete from public.media_uploads where id=p_id;
 insert into public.audit_logs(actor_id,action,entity_type,entity_id,new_values)
 values(p_actor,'register_site_image','site_media',p_id,to_jsonb(m));
 return jsonb_build_object('done',true,'key',m.storage_key);
end $$;
revoke all on function public.media_operation(uuid,uuid,text,uuid,integer,uuid) from public,anon,authenticated;
grant execute on function public.media_operation(uuid,uuid,text,uuid,integer,uuid) to service_role;
commit;

-- C4. Harden the application ACLs and revalidate user sessions.
begin;
revoke truncate, references, trigger, maintain on public.profiles, public.audit_logs
 from anon, authenticated;
alter default privileges for role postgres in schema public
 revoke truncate, references, trigger, maintain on tables from anon, authenticated;
revoke execute on function public.create_site_checklist(), public.set_updated_at() from public;

create function public.app_session_valid() returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select from auth.sessions s where s.user_id=auth.uid()
   and s.id::text=auth.jwt()->>'session_id'
   and (s.not_after is null or s.not_after>now()));
$$;
revoke all on function public.app_session_valid() from public, anon, service_role;
grant execute on function public.app_session_valid() to authenticated;

create or replace function public.current_app_role() returns public.app_role
language sql stable security definer set search_path='' as $$
 select role from public.profiles where id=auth.uid() and is_active
 and not must_change_password and public.app_session_valid();
$$;
create or replace function public.is_active_user() returns boolean
language sql stable security definer set search_path='' as $$
 select public.current_app_role() is not null;
$$;
create or replace function public.lock_active_profile_role() returns public.app_role
language plpgsql security definer set search_path='' as $$
declare actor_role public.app_role;
begin
 select role into actor_role from public.profiles where id=auth.uid()
 and is_active and not must_change_password and public.app_session_valid() for share;
 if not found then raise insufficient_privilege using message='Active authorization required'; end if;
 return actor_role;
end $$;

-- Allow the V1 setup page to read its own active profile while setup is pending.
alter policy "Users can read their own profile" on public.profiles
 using (id=(select auth.uid()) and is_active and (select public.app_session_valid()));

-- Return only the caller's state. Assignment changes invalidate open manager dialogs.
create function public.app_session_state() returns jsonb
language plpgsql stable security definer set search_path='' as $$
declare p public.profiles;
begin
 if not public.app_session_valid() then return '{"state":"expired"}'; end if;
 select * into p from public.profiles where id=auth.uid();
 if not found then return '{"state":"missing"}'; end if;
 if not p.is_active then return '{"state":"inactive"}'; end if;
 return jsonb_build_object('state','active','id',p.id,'role',p.role,
  'full_name',p.full_name,'is_active',true,'must_change_password',p.must_change_password,
  'assignments',case when p.role='site_manager' and not p.must_change_password then
   (select jsonb_agg(id order by id) from public.sites where site_manager_id=p.id and not is_deleted)
  end);
end $$;
revoke all on function public.app_session_state() from public, anon, service_role;
grant execute on function public.app_session_state() to authenticated;

CREATE OR REPLACE FUNCTION public.complete_initial_password_setup()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID := (SELECT auth.uid());
    v_profile public.profiles%ROWTYPE;
BEGIN
    -- 1. Require an authenticated user.
    IF NOT public.app_session_valid() THEN
        RAISE EXCEPTION 'Authentication is required';
    END IF;

    -- 2. Lock the authenticated user's own profile.
    SELECT *
    INTO v_profile
    FROM public.profiles
    WHERE id = v_actor
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User profile not found';
    END IF;

    -- 3. Require an active account.
    IF v_profile.is_active IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    -- 4. Only permit completion when setup is required.
    IF v_profile.must_change_password IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Initial password setup is not required';
    END IF;

    -- An invitation session alone does not establish a password.
    IF NOT EXISTS (SELECT FROM auth.users WHERE id=v_actor AND nullif(encrypted_password,'') IS NOT NULL) THEN
        RAISE EXCEPTION 'Password setup is required';
    END IF;

    -- 5. Clear only the password-setup requirement.
    UPDATE public.profiles
    SET
        must_change_password = FALSE,
        updated_at = pg_catalog.now()
    WHERE id = v_actor
    RETURNING * INTO v_profile;

    RETURN jsonb_build_object(
        'id', v_profile.id,
        'must_change_password', v_profile.must_change_password
    );
END;
$function$
;

-- Preserve the C2 service-only ACL and transaction protocol, including its site lock.
create or replace function public.media_operation(
 p_actor uuid, p_site uuid, p_action text, p_id uuid default null,
 p_bytes integer default null, p_object uuid default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
 r public.app_role;
 s public.sites;
 m public.site_media;
 ticket public.media_uploads;
 n integer;
 used_bytes bigint;
begin
 select role into r from public.profiles where id=p_actor and is_active and not must_change_password for share;
 if not found then raise exception 'denied'; end if;
 select * into s from public.sites where id=p_site and not is_deleted for update;
 if not found or (r='site_manager' and s.site_manager_id is distinct from p_actor)
    or (r='client' and p_action <> 'list') then raise exception 'denied'; end if;

 select count(*),coalesce(sum(file_size),0) into n,used_bytes
 from public.site_media where site_id=p_site and media_type='image';

 if p_action='list' then
   return jsonb_build_object('role',r,'slots',greatest(0,5-n),'items',coalesce((
     select jsonb_agg(jsonb_build_object('id',id,'key',storage_key,
      'deleting',deletion_started_at is not null) order by uploaded_at,id)
     from public.site_media where site_id=p_site and media_type='image'
     and (r='admin' or deletion_started_at is null)), '[]'::jsonb));
 end if;

 select * into m from public.site_media
 where id=p_id and site_id=p_site and media_type='image';
 if p_action in ('delete','removed') then
   if r<>'admin' then raise exception 'denied'; end if;
   if m.id is null then return '{"done":true}'; end if;
   if p_action='delete' then
     if m.deletion_started_at is null then
       if s.status='completed' and (select count(*) from public.site_media
         where site_id=p_site and media_type='image' and deletion_started_at is null)<=3
       then raise exception 'minimum_images'; end if;
       update public.site_media set deletion_started_at=now() where id=p_id;
     end if;
     return jsonb_build_object('key',m.storage_key);
   end if;
   if m.deletion_started_at is null then raise exception 'denied'; end if;
   delete from public.site_media where id=p_id;
   insert into public.audit_logs(actor_id,action,entity_type,entity_id,old_values)
   values(p_actor,'delete_site_image','site_media',p_id,to_jsonb(m));
   return '{"done":true}';
 end if;

 if p_action='start' then
   if n>=5 or used_bytes+p_bytes>52428800 then raise exception 'capacity'; end if;
   delete from public.media_uploads where site_id=p_site and expires_at<now();
   insert into public.media_uploads(site_id,actor,bytes) values(p_site,p_actor,p_bytes)
   returning * into ticket;
   return jsonb_build_object('id',ticket.id);
 end if;
 if m.id is not null then
   if m.uploaded_by<>p_actor or m.deletion_started_at is not null then raise exception 'denied'; end if;
   return jsonb_build_object('done',true,'key',m.storage_key);
 end if;
 select * into ticket from public.media_uploads where id=p_id and actor=p_actor
 and site_id=p_site and expires_at>clock_timestamp();
 if not found then raise exception 'expired'; end if;
 if n>=5 or used_bytes+ticket.bytes>52428800 then raise exception 'capacity'; end if;
 if p_action='check' then return jsonb_build_object('bytes',ticket.bytes); end if;
 if p_action<>'register' or p_object is null or p_bytes is distinct from ticket.bytes then
    raise exception 'invalid'; end if;
 insert into public.site_media(id,site_id,storage_key,file_name,media_type,mime_type,file_size,uploaded_by)
 values(p_id,p_site,'images/'||p_site||'/'||p_object||'.jpg',p_id||'.jpg','image','image/jpeg',p_bytes,p_actor)
 returning * into m;
 delete from public.media_uploads where id=p_id;
 insert into public.audit_logs(actor_id,action,entity_type,entity_id,new_values)
 values(p_actor,'register_site_image','site_media',p_id,to_jsonb(m));
 return jsonb_build_object('done',true,'key',m.storage_key);
end $$;

commit;

-- C4. A NULL manager must never satisfy the checklist assignment test.
begin;
CREATE OR REPLACE FUNCTION public.update_site_checklist(p_site_id uuid, p_old_wayfinding_sign_dismantled boolean, p_old_lightbox_sign_dismantled boolean, p_new_wayfinding_sign_mounted boolean, p_new_lightbox_sign_mounted boolean, p_electrical_connection_tested boolean, p_mounting_fitting_tested boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID;
    v_role public.app_role;
    v_site public.sites%ROWTYPE;
    v_old_checklist public.site_installation_checklists%ROWTYPE;
    v_new_checklist public.site_installation_checklists%ROWTYPE;
    v_new_status public.installation_status;
BEGIN
    v_actor := (SELECT auth.uid());

    -- Lock and validate the acting user's active profile.
    v_role := public.lock_active_profile_role();

    -- Lock the site before checking manager assignment.
    SELECT *
    INTO v_site
    FROM public.sites
    WHERE id = p_site_id
      AND is_deleted = FALSE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Site not found or unavailable';
    END IF;

    -- Only an admin or the assigned site manager can update.
    IF v_role IS DISTINCT FROM 'admin'::public.app_role
       AND NOT (
           v_role = 'site_manager'::public.app_role
           AND v_site.site_manager_id IS NOT DISTINCT FROM v_actor
       )
    THEN
        RAISE EXCEPTION 'Not authorized to update this site checklist';
    END IF;

    -- Lock and retrieve the previous checklist.
    SELECT *
    INTO v_old_checklist
    FROM public.site_installation_checklists
    WHERE site_id = p_site_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Site checklist not found';
    END IF;

    -- Derive status from all six checklist items.
    IF NOT (
        p_old_wayfinding_sign_dismantled
        OR p_old_lightbox_sign_dismantled
        OR p_new_wayfinding_sign_mounted
        OR p_new_lightbox_sign_mounted
        OR p_electrical_connection_tested
        OR p_mounting_fitting_tested
    ) THEN
        v_new_status := 'pending'::public.installation_status;

    ELSIF (
        p_old_wayfinding_sign_dismantled
        AND p_old_lightbox_sign_dismantled
        AND p_new_wayfinding_sign_mounted
        AND p_new_lightbox_sign_mounted
        AND p_electrical_connection_tested
        AND p_mounting_fitting_tested
    ) THEN
        v_new_status := 'completed'::public.installation_status;

    ELSE
        v_new_status := 'in_progress'::public.installation_status;
    END IF;

    -- Update checklist.
    UPDATE public.site_installation_checklists
    SET
        old_wayfinding_sign_dismantled = p_old_wayfinding_sign_dismantled,
        old_lightbox_sign_dismantled = p_old_lightbox_sign_dismantled,
        new_wayfinding_sign_mounted = p_new_wayfinding_sign_mounted,
        new_lightbox_sign_mounted = p_new_lightbox_sign_mounted,
        electrical_connection_tested = p_electrical_connection_tested,
        mounting_fitting_tested = p_mounting_fitting_tested,
        updated_by = v_actor
    WHERE site_id = p_site_id
    RETURNING * INTO v_new_checklist;

    -- Update derived site status in the same transaction.
    UPDATE public.sites
    SET
        status = v_new_status,
        updated_by = v_actor
    WHERE id = p_site_id;

    -- Audit checklist and status transition.
    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor,
        'update_site_checklist',
        'site_installation_checklist',
        p_site_id,
        jsonb_build_object(
            'checklist', to_jsonb(v_old_checklist),
            'status', v_site.status
        ),
        jsonb_build_object(
            'checklist', to_jsonb(v_new_checklist),
            'status', v_new_status
        )
    );

    RETURN jsonb_build_object(
        'site_id', p_site_id,
        'status', v_new_status,
        'checklist', to_jsonb(v_new_checklist)
    );
END;
$function$
;

commit;

-- C4. These four tables use owner-executed RPCs. Preserve all managed role defaults.
begin;
revoke truncate, references, trigger, maintain on public.profiles, public.audit_logs,
 public.site_media, public.site_installation_checklists from service_role;
commit;

-- C3: private Broadcast. No application tables added to any publication.
-- Apply once after C4. Require the managed Realtime schema and RLS.
begin;
do $$
begin
 if not exists (select from pg_class where oid='realtime.messages'::regclass
                and relrowsecurity)
    or to_regprocedure('realtime.send(jsonb,text,text,boolean)') is null then
   raise exception 'Private Realtime Broadcast is not configured';
 end if;
end $$;

-- Scope the allow policy to the joining user. Restrictive policies also
-- protect this namespace if unrelated permissive policies exist.
create policy wilbi_receive on realtime.messages for select to authenticated
 using (extension='broadcast' and realtime.topic()='wilbi:' || auth.uid()::text
        and topic=realtime.topic() and public.is_active_user());
create policy wilbi_private on realtime.messages as restrictive for select to anon, authenticated
 using (topic not like 'wilbi:%' or
        (extension='broadcast' and topic=realtime.topic()
         and topic='wilbi:' || auth.uid()::text and public.is_active_user()));
create policy wilbi_server_only on realtime.messages as restrictive for insert to anon, authenticated
 with check (topic not like 'wilbi:%');

-- A category is the whole signal. No record, key, reason or URL is sent.
-- Sites use statement triggers so bulk selection saves don't fan out per site.
create function public.wilbi_invalidate() returns trigger
language plpgsql security definer set search_path='' as $$
declare
 kind text := tg_argv[0];
 affected uuid;
 manager uuid;
 recipient uuid;
begin
 if kind='profile' then
   affected := case when tg_op='DELETE' then old.id else new.id end;
   -- A previously joined socket may need to clear access after revocation.
   perform realtime.send('{}'::jsonb,'profile','wilbi:' || affected::text,true);
   kind := 'users';
 elsif kind='unlock' then
   affected := case when tg_op='DELETE' then old.requested_by else new.requested_by end;
 elsif kind='media' then
   select s.site_manager_id into manager from public.sites s
    where s.id=case when tg_op='DELETE' then old.site_id else new.site_id end
      and not s.is_deleted;
   if not found then return null; end if;
 end if;
 for recipient in
   select p.id from public.profiles p
   where p.is_active and not p.must_change_password
     and case kind
       when 'users' then p.role='admin'
       when 'unlock' then p.role='admin' or (p.role='client' and p.id=affected)
       when 'media' then p.role in ('admin','client')
                         or (p.role='site_manager' and p.id=manager)
       else true
     end
 loop
   perform realtime.send('{}'::jsonb,kind,'wilbi:' || recipient::text,true);
 end loop;
 return null;
exception when others then
 -- A transient broadcast failure must not abort a V1/C2 write.
 raise warning 'WILBI invalidation unavailable (%)',sqlstate;
 return null;
end $$;
revoke all on function public.wilbi_invalidate() from public, anon, authenticated, service_role;

create trigger wilbi_sites after insert or update or delete on public.sites
 for each statement execute function public.wilbi_invalidate('sites');
create trigger wilbi_checklist after insert or update or delete on public.site_installation_checklists
 for each statement execute function public.wilbi_invalidate('checklist');
create trigger wilbi_rounds after insert or update or delete on public.installation_rounds
 for each statement execute function public.wilbi_invalidate('rounds');
create trigger wilbi_selection after insert or update or delete on public.installation_selection
 for each statement execute function public.wilbi_invalidate('selection');
create trigger wilbi_unlock after insert or update or delete on public.selection_unlock_requests
 for each row execute function public.wilbi_invalidate('unlock');
create trigger wilbi_media after insert or update or delete on public.site_media
 for each row execute function public.wilbi_invalidate('media');
create trigger wilbi_profile after insert or update or delete on public.profiles
 for each row execute function public.wilbi_invalidate('profile');
commit;

-- R4. Require an Auth password change during the current mandatory setup.
-- No password material, timestamp or client-writable evidence.
begin;

create table public.password_setup_receipts (
  profile_id uuid primary key references public.profiles(id) on delete cascade
);
alter table public.password_setup_receipts enable row level security;
revoke all on public.password_setup_receipts from public, anon, authenticated, service_role;

create function public.wilbi_reset_setup_receipt() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  -- Also reset when an administrator explicitly reasserts the requirement.
  delete from public.password_setup_receipts where profile_id = new.id;
  return null;
end $$;
revoke all on function public.wilbi_reset_setup_receipt() from public, anon, authenticated, service_role;

create trigger wilbi_reset_setup_receipt
after update of must_change_password on public.profiles
for each row execute function public.wilbi_reset_setup_receipt();

create function public.wilbi_note_password_change() returns trigger
language plpgsql security definer set search_path='' as $$
begin
  -- Serialize against rearming and completion. Leave ordinary recovery alone.
  perform 1 from public.profiles
    where id = new.id and must_change_password for update;
  if not found then return null; end if;

  delete from public.password_setup_receipts where profile_id = new.id;
  if nullif(new.encrypted_password, '') is not null then
    insert into public.password_setup_receipts(profile_id)
      select id from public.profiles where id = new.id and is_active;
  end if;
  return null;
end $$;
revoke all on function public.wilbi_note_password_change() from public, anon, authenticated, service_role;

create trigger wilbi_note_password_change
after update of encrypted_password on auth.users
for each row when (old.encrypted_password is distinct from new.encrypted_password)
execute function public.wilbi_note_password_change();

create or replace function public.complete_initial_password_setup()
returns jsonb language plpgsql security definer set search_path='' as $$
declare
  actor uuid := auth.uid();
  profile public.profiles%rowtype;
begin
  if not public.app_session_valid() then
    raise exception 'Authentication is required';
  end if;
  select * into profile from public.profiles where id = actor for update;
  if not found then raise exception 'User profile not found'; end if;
  if not profile.is_active then raise exception 'Account is inactive'; end if;
  if not profile.must_change_password then
    raise exception 'Initial password setup is not required';
  end if;

  delete from public.password_setup_receipts where profile_id = actor;
  if not found then raise exception 'Password setup is required'; end if;

  update public.profiles set must_change_password = false, updated_at = now()
    where id = actor;
  return jsonb_build_object('id', actor, 'must_change_password', false);
end $$;
commit;
