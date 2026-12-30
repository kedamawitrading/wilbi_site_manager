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
