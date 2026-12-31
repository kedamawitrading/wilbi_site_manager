-- V1 catalog capture 2026-12-29. Fresh isolated Supabase development only.
-- Never run on production. Review docs/v1_schema_gaps.md before rehearsal.
-- Requires postgres, provisioned roles, auth.users, auth.uid() and PostgreSQL MAINTAIN.
BEGIN;
SET LOCAL search_path = public, pg_catalog, extensions;
CREATE SCHEMA wilbi_alerts AUTHORIZATION postgres;
REVOKE ALL ON SCHEMA public FROM PUBLIC, anon, authenticated, service_role;
GRANT USAGE ON SCHEMA public TO PUBLIC;
GRANT USAGE ON SCHEMA public TO postgres;
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO service_role;
REVOKE ALL ON SCHEMA wilbi_alerts FROM PUBLIC, anon, authenticated, service_role;
-- Restore postgres defaults before creating objects. Managed role defaults are prerequisites.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON TABLES FROM anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLES TO anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated, service_role;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public REVOKE ALL ON FUNCTIONS FROM anon, authenticated, service_role;
CREATE TYPE public.app_role AS ENUM ('admin', 'site_manager', 'client');
ALTER TYPE public.app_role OWNER TO postgres;
CREATE TYPE public.installation_status AS ENUM ('pending', 'in_progress', 'completed');
ALTER TYPE public.installation_status OWNER TO postgres;
CREATE TYPE public.selection_status AS ENUM ('draft', 'confirmed');
ALTER TYPE public.selection_status OWNER TO postgres;
CREATE TYPE public.media_type AS ENUM ('image', 'video');
ALTER TYPE public.media_type OWNER TO postgres;

CREATE TABLE public.installation_selection (
  "id" boolean DEFAULT true NOT NULL,
  "status" selection_status DEFAULT 'draft'::selection_status NOT NULL,
  "confirmed_by" uuid,
  "confirmed_at" timestamp with time zone,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.installation_selection OWNER TO postgres;

CREATE TABLE public.profiles (
  "id" uuid NOT NULL,
  "full_name" text NOT NULL,
  "role" app_role NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "must_change_password" boolean DEFAULT true NOT NULL,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.profiles OWNER TO postgres;

CREATE TABLE public.site_media (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "site_id" uuid NOT NULL,
  "storage_key" text NOT NULL,
  "file_name" text NOT NULL,
  "media_type" media_type NOT NULL,
  "mime_type" text NOT NULL,
  "file_size" bigint NOT NULL,
  "description" text,
  "uploaded_by" uuid NOT NULL,
  "uploaded_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.site_media OWNER TO postgres;

CREATE TABLE public.audit_logs (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "actor_id" uuid,
  "action" text NOT NULL,
  "entity_type" text NOT NULL,
  "entity_id" uuid,
  "old_values" jsonb,
  "new_values" jsonb,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.audit_logs OWNER TO postgres;

CREATE TABLE wilbi_alerts.access_config (
  "id" boolean DEFAULT true NOT NULL,
  "token_hash" text NOT NULL
);
ALTER TABLE wilbi_alerts.access_config OWNER TO postgres;

CREATE TABLE public.site_installation_checklists (
  "site_id" uuid NOT NULL,
  "old_wayfinding_sign_dismantled" boolean DEFAULT false NOT NULL,
  "old_lightbox_sign_dismantled" boolean DEFAULT false NOT NULL,
  "new_wayfinding_sign_mounted" boolean DEFAULT false NOT NULL,
  "new_lightbox_sign_mounted" boolean DEFAULT false NOT NULL,
  "electrical_connection_tested" boolean DEFAULT false NOT NULL,
  "mounting_fitting_tested" boolean DEFAULT false NOT NULL,
  "updated_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.site_installation_checklists OWNER TO postgres;

CREATE TABLE public.selection_unlock_requests (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "requested_by" uuid NOT NULL,
  "request_reason" text NOT NULL,
  "status" text DEFAULT 'pending'::text NOT NULL,
  "reviewed_by" uuid,
  "review_reason" text,
  "requested_at" timestamp with time zone DEFAULT now() NOT NULL,
  "reviewed_at" timestamp with time zone
);
ALTER TABLE public.selection_unlock_requests OWNER TO postgres;

CREATE TABLE public.installation_rounds (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "name" text NOT NULL,
  "sequence" integer NOT NULL,
  "target_sites" integer DEFAULT 0 NOT NULL,
  "is_active" boolean DEFAULT true NOT NULL,
  "created_by" uuid,
  "updated_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
ALTER TABLE public.installation_rounds OWNER TO postgres;

CREATE TABLE public.sites (
  "id" uuid DEFAULT gen_random_uuid() NOT NULL,
  "name" text NOT NULL,
  "latitude" double precision NOT NULL,
  "longitude" double precision NOT NULL,
  "status" installation_status DEFAULT 'pending'::installation_status NOT NULL,
  "installation_round" smallint,
  "is_deleted" boolean DEFAULT false NOT NULL,
  "deleted_at" timestamp with time zone,
  "deleted_by" uuid,
  "created_by" uuid,
  "updated_by" uuid,
  "created_at" timestamp with time zone DEFAULT now() NOT NULL,
  "updated_at" timestamp with time zone DEFAULT now() NOT NULL,
  "city_name" text,
  "directions" text,
  "wildberries_internal_id" bigint,
  "wildberries_external_id" bigint,
  "site_manager_id" uuid,
  "installation_round_id" uuid
);
ALTER TABLE public.sites OWNER TO postgres;
ALTER TABLE wilbi_alerts.access_config ADD CONSTRAINT "access_config_id_check" CHECK (id);
ALTER TABLE wilbi_alerts.access_config ADD CONSTRAINT "access_config_pkey" PRIMARY KEY (id);
ALTER TABLE public.audit_logs ADD CONSTRAINT "audit_logs_pkey" PRIMARY KEY (id);
ALTER TABLE public.installation_rounds ADD CONSTRAINT "installation_rounds_pkey" PRIMARY KEY (id);
ALTER TABLE public.installation_rounds ADD CONSTRAINT "installation_rounds_sequence_key" UNIQUE (sequence);
ALTER TABLE public.installation_selection ADD CONSTRAINT "installation_selection_id_check" CHECK ((id = true));
ALTER TABLE public.installation_selection ADD CONSTRAINT "installation_selection_pkey" PRIMARY KEY (id);
ALTER TABLE public.profiles ADD CONSTRAINT "profiles_pkey" PRIMARY KEY (id);
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "selection_unlock_requests_pkey" PRIMARY KEY (id);
ALTER TABLE public.site_installation_checklists ADD CONSTRAINT "site_installation_checklists_pkey" PRIMARY KEY (site_id);
ALTER TABLE public.site_media ADD CONSTRAINT "site_media_file_size_check" CHECK ((file_size > 0));
ALTER TABLE public.site_media ADD CONSTRAINT "site_media_pkey" PRIMARY KEY (id);
ALTER TABLE public.site_media ADD CONSTRAINT "site_media_storage_key_key" UNIQUE (storage_key);
ALTER TABLE public.sites ADD CONSTRAINT "sites_pkey" PRIMARY KEY (id);
ALTER TABLE public.installation_selection ADD CONSTRAINT "valid_confirmation_state" CHECK ((((status = 'draft'::selection_status) AND (confirmed_by IS NULL) AND (confirmed_at IS NULL)) OR ((status = 'confirmed'::selection_status) AND (confirmed_by IS NOT NULL) AND (confirmed_at IS NOT NULL))));
ALTER TABLE public.sites ADD CONSTRAINT "valid_deletion_state" CHECK ((((is_deleted = false) AND (deleted_at IS NULL)) OR ((is_deleted = true) AND (deleted_at IS NOT NULL))));
ALTER TABLE public.sites ADD CONSTRAINT "valid_installation_round" CHECK (((installation_round IS NULL) OR (installation_round = ANY (ARRAY[1, 2]))));
ALTER TABLE public.sites ADD CONSTRAINT "valid_latitude" CHECK (((latitude >= ('-90'::integer)::double precision) AND (latitude <= (90)::double precision)));
ALTER TABLE public.sites ADD CONSTRAINT "valid_longitude" CHECK (((longitude >= ('-180'::integer)::double precision) AND (longitude <= (180)::double precision)));
ALTER TABLE public.installation_rounds ADD CONSTRAINT "valid_round_name" CHECK ((length(TRIM(BOTH FROM name)) > 0));
ALTER TABLE public.installation_rounds ADD CONSTRAINT "valid_round_sequence" CHECK ((sequence > 0));
ALTER TABLE public.installation_rounds ADD CONSTRAINT "valid_round_target" CHECK ((target_sites >= 0));
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "valid_unlock_request_reason" CHECK ((length(TRIM(BOTH FROM request_reason)) > 0));
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "valid_unlock_request_status" CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "valid_unlock_review_state" CHECK ((((status = 'pending'::text) AND (reviewed_by IS NULL) AND (reviewed_at IS NULL)) OR ((status = ANY (ARRAY['approved'::text, 'rejected'::text])) AND (reviewed_by IS NOT NULL) AND (reviewed_at IS NOT NULL))));
ALTER TABLE public.audit_logs ADD CONSTRAINT "audit_logs_actor_id_fkey" FOREIGN KEY (actor_id) REFERENCES profiles(id) ON DELETE SET NULL;
ALTER TABLE public.installation_rounds ADD CONSTRAINT "installation_rounds_created_by_fkey" FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE SET NULL;
ALTER TABLE public.installation_rounds ADD CONSTRAINT "installation_rounds_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES profiles(id) ON DELETE SET NULL;
ALTER TABLE public.installation_selection ADD CONSTRAINT "installation_selection_confirmed_by_fkey" FOREIGN KEY (confirmed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.profiles ADD CONSTRAINT "profiles_id_fkey" FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "selection_unlock_requests_requested_by_fkey" FOREIGN KEY (requested_by) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.selection_unlock_requests ADD CONSTRAINT "selection_unlock_requests_reviewed_by_fkey" FOREIGN KEY (reviewed_by) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.site_installation_checklists ADD CONSTRAINT "site_installation_checklists_site_id_fkey" FOREIGN KEY (site_id) REFERENCES sites(id) ON DELETE RESTRICT;
ALTER TABLE public.site_installation_checklists ADD CONSTRAINT "site_installation_checklists_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES profiles(id) ON DELETE SET NULL;
ALTER TABLE public.site_media ADD CONSTRAINT "site_media_site_id_fkey" FOREIGN KEY (site_id) REFERENCES sites(id) ON DELETE RESTRICT;
ALTER TABLE public.site_media ADD CONSTRAINT "site_media_uploaded_by_fkey" FOREIGN KEY (uploaded_by) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.sites ADD CONSTRAINT "sites_created_by_fkey" FOREIGN KEY (created_by) REFERENCES profiles(id) ON DELETE SET NULL;
ALTER TABLE public.sites ADD CONSTRAINT "sites_deleted_by_fkey" FOREIGN KEY (deleted_by) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.sites ADD CONSTRAINT "sites_installation_round_id_fkey" FOREIGN KEY (installation_round_id) REFERENCES installation_rounds(id) ON DELETE RESTRICT;
ALTER TABLE public.sites ADD CONSTRAINT "sites_site_manager_id_fkey" FOREIGN KEY (site_manager_id) REFERENCES profiles(id) ON DELETE RESTRICT;
ALTER TABLE public.sites ADD CONSTRAINT "sites_updated_by_fkey" FOREIGN KEY (updated_by) REFERENCES profiles(id) ON DELETE SET NULL;
CREATE INDEX idx_profiles_role ON public.profiles USING btree (role);
CREATE INDEX idx_profiles_active ON public.profiles USING btree (is_active);
CREATE INDEX idx_sites_status ON public.sites USING btree (status);
CREATE INDEX idx_sites_installation_round ON public.sites USING btree (installation_round);
CREATE INDEX idx_sites_active ON public.sites USING btree (is_deleted);
CREATE UNIQUE INDEX idx_sites_wb_internal_id ON public.sites USING btree (wildberries_internal_id) WHERE (wildberries_internal_id IS NOT NULL);
CREATE UNIQUE INDEX idx_sites_wb_external_id ON public.sites USING btree (wildberries_external_id) WHERE (wildberries_external_id IS NOT NULL);
CREATE INDEX idx_sites_manager ON public.sites USING btree (site_manager_id);
CREATE INDEX idx_sites_round_id ON public.sites USING btree (installation_round_id);
CREATE INDEX idx_site_media_site_id ON public.site_media USING btree (site_id);
CREATE INDEX idx_audit_logs_actor ON public.audit_logs USING btree (actor_id);
CREATE INDEX idx_audit_logs_created_at ON public.audit_logs USING btree (created_at DESC);
CREATE UNIQUE INDEX idx_one_pending_unlock_request ON public.selection_unlock_requests USING btree (status) WHERE (status = 'pending'::text);
CREATE INDEX idx_unlock_requests_requester ON public.selection_unlock_requests USING btree (requested_by);
CREATE INDEX idx_unlock_requests_status ON public.selection_unlock_requests USING btree (status);
CREATE INDEX idx_unlock_requests_requested_at ON public.selection_unlock_requests USING btree (requested_at);

CREATE OR REPLACE FUNCTION public.lock_active_profile_role()
 RETURNS app_role
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_role public.app_role;
BEGIN
    SELECT p.role
    INTO v_role
    FROM public.profiles p
    WHERE p.id = (SELECT auth.uid())
      AND p.is_active = TRUE
    FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active authentication required';
    END IF;

    RETURN v_role;
END;
$function$
;
ALTER FUNCTION public.lock_active_profile_role() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.lock_active_profile_role() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.lock_active_profile_role() TO authenticated;

CREATE OR REPLACE FUNCTION public.assign_site_manager(p_site_id uuid, p_manager_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID;
    v_role public.app_role;
    v_site public.sites%ROWTYPE;
    v_old_manager UUID;
    v_valid_manager UUID;
BEGIN
    v_actor := (SELECT auth.uid());

    -- Lock and validate the acting user's active profile.
    v_role := public.lock_active_profile_role();

    IF v_role IS DISTINCT FROM 'admin'::public.app_role THEN
        RAISE EXCEPTION 'Only administrators can assign site managers';
    END IF;

    -- Lock and validate the target manager profile.
    IF p_manager_id IS NOT NULL THEN
        SELECT p.id
        INTO v_valid_manager
        FROM public.profiles p
        WHERE p.id = p_manager_id
          AND p.role = 'site_manager'::public.app_role
          AND p.is_active = TRUE
        FOR SHARE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Target must be an active site manager';
        END IF;
    END IF;

    -- Lock the target site.
    SELECT *
    INTO v_site
    FROM public.sites
    WHERE id = p_site_id
      AND is_deleted = FALSE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Site not found or unavailable';
    END IF;

    v_old_manager := v_site.site_manager_id;

    IF v_old_manager IS NOT DISTINCT FROM p_manager_id THEN
        RETURN jsonb_build_object(
            'site_id', p_site_id,
            'site_manager_id', v_old_manager,
            'changed', FALSE
        );
    END IF;

    UPDATE public.sites
    SET
        site_manager_id = p_manager_id,
        updated_by = v_actor
    WHERE id = p_site_id;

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
        'assign_site_manager',
        'site',
        p_site_id,
        jsonb_build_object('site_manager_id', v_old_manager),
        jsonb_build_object('site_manager_id', p_manager_id)
    );

    RETURN jsonb_build_object(
        'site_id', p_site_id,
        'site_manager_id', p_manager_id,
        'changed', TRUE
    );
END;
$function$
;
ALTER FUNCTION public.assign_site_manager(p_site_id uuid, p_manager_id uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.assign_site_manager(p_site_id uuid, p_manager_id uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.assign_site_manager(p_site_id uuid, p_manager_id uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_update_profile(p_profile_id uuid, p_full_name text, p_role app_role, p_is_active boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID := (SELECT auth.uid());
    v_actor_role public.app_role;
    v_profile public.profiles%ROWTYPE;
    v_old_values JSONB;
    v_new_values JSONB;
BEGIN
    -- 1. Serialize profile-management operations FIRST.
    PERFORM pg_advisory_xact_lock(20261218, 1);

    -- 2. Validate the acting administrator.
    v_actor_role := public.lock_active_profile_role();

    IF v_actor_role IS DISTINCT FROM 'admin'::public.app_role THEN
        RAISE EXCEPTION 'Only administrators can manage profiles';
    END IF;

    -- 3. Validate input.
    IF p_profile_id IS NULL THEN
        RAISE EXCEPTION 'Profile ID is required';
    END IF;

    IF NULLIF(BTRIM(p_full_name), '') IS NULL THEN
        RAISE EXCEPTION 'Full name cannot be empty';
    END IF;

    IF p_role IS NULL OR p_is_active IS NULL THEN
        RAISE EXCEPTION 'Role and active status are required';
    END IF;

    -- 4. Lock target profile.
    SELECT *
    INTO v_profile
    FROM public.profiles
    WHERE id = p_profile_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Target profile not found';
    END IF;

    -- 5. Prevent self-demotion or self-deactivation.
    IF p_profile_id = v_actor
       AND (
           p_role IS DISTINCT FROM 'admin'::public.app_role
           OR p_is_active IS DISTINCT FROM TRUE
       )
    THEN
        RAISE EXCEPTION
            'Administrators cannot deactivate or demote their own account';
    END IF;

    -- 6. Capture old values.
    v_old_values := jsonb_build_object(
        'full_name', v_profile.full_name,
        'role', v_profile.role,
        'is_active', v_profile.is_active
    );

    -- 7. Apply changes.
    UPDATE public.profiles
    SET
        full_name = BTRIM(p_full_name),
        role = p_role,
        is_active = p_is_active
    WHERE id = p_profile_id
    RETURNING * INTO v_profile;

    -- 8. Capture new values.
    v_new_values := jsonb_build_object(
        'full_name', v_profile.full_name,
        'role', v_profile.role,
        'is_active', v_profile.is_active
    );

    -- 9. Audit actual changes only.
    IF v_old_values IS DISTINCT FROM v_new_values THEN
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
            'admin_update_profile',
            'profile',
            p_profile_id,
            v_old_values,
            v_new_values
        );
    END IF;

    RETURN jsonb_build_object(
        'id', v_profile.id,
        'full_name', v_profile.full_name,
        'role', v_profile.role,
        'is_active', v_profile.is_active,
        'updated_at', v_profile.updated_at
    );
END;
$function$
;
ALTER FUNCTION public.admin_update_profile(p_profile_id uuid, p_full_name text, p_role app_role, p_is_active boolean) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.admin_update_profile(p_profile_id uuid, p_full_name text, p_role app_role, p_is_active boolean) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_update_profile(p_profile_id uuid, p_full_name text, p_role app_role, p_is_active boolean) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_create_profile(p_profile_id uuid, p_full_name text, p_role app_role)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID := (SELECT auth.uid());
    v_actor_role public.app_role;
    v_profile public.profiles%ROWTYPE;
BEGIN
    -- 1. Serialize profile-management operations.
    PERFORM pg_advisory_xact_lock(20261218, 1);

    -- 2. Validate the acting administrator.
    v_actor_role := public.lock_active_profile_role();

    IF v_actor_role IS DISTINCT FROM 'admin'::public.app_role THEN
        RAISE EXCEPTION 'Only administrators can provision profiles';
    END IF;

    -- 3. Validate input.
    IF p_profile_id IS NULL THEN
        RAISE EXCEPTION 'Auth user ID is required';
    END IF;

    IF NULLIF(BTRIM(p_full_name), '') IS NULL THEN
        RAISE EXCEPTION 'Full name cannot be empty';
    END IF;

    IF p_role IS NULL THEN
        RAISE EXCEPTION 'Profile role is required';
    END IF;

    -- 4. Create the profile.
    INSERT INTO public.profiles (
        id,
        full_name,
        role,
        is_active,
        must_change_password
    )
    VALUES (
        p_profile_id,
        BTRIM(p_full_name),
        p_role,
        TRUE,
        TRUE
    )
    RETURNING * INTO v_profile;

    -- 5. Audit profile creation.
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
        'admin_create_profile',
        'profile',
        v_profile.id,
        NULL,
        jsonb_build_object(
            'full_name', v_profile.full_name,
            'role', v_profile.role,
            'is_active', v_profile.is_active,
            'must_change_password', v_profile.must_change_password
        )
    );

    RETURN jsonb_build_object(
        'id', v_profile.id,
        'full_name', v_profile.full_name,
        'role', v_profile.role,
        'is_active', v_profile.is_active,
        'must_change_password', v_profile.must_change_password,
        'created_at', v_profile.created_at
    );
END;
$function$
;
ALTER FUNCTION public.admin_create_profile(p_profile_id uuid, p_full_name text, p_role app_role) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.admin_create_profile(p_profile_id uuid, p_full_name text, p_role app_role) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_create_profile(p_profile_id uuid, p_full_name text, p_role app_role) TO authenticated;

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
    IF v_actor IS NULL THEN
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
ALTER FUNCTION public.complete_initial_password_setup() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.complete_initial_password_setup() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.complete_initial_password_setup() TO authenticated;

CREATE OR REPLACE FUNCTION public.current_app_role()
 RETURNS app_role
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT p.role
    FROM public.profiles AS p
    WHERE p.id = (SELECT auth.uid())
      AND p.is_active = TRUE
    LIMIT 1;
$function$
;
ALTER FUNCTION public.current_app_role() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.current_app_role() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.current_app_role() TO authenticated;

CREATE OR REPLACE FUNCTION public.is_active_user()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = (SELECT auth.uid())
          AND p.is_active = TRUE
    );
$function$
;
ALTER FUNCTION public.is_active_user() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.is_active_user() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_active_user() TO authenticated;

CREATE OR REPLACE FUNCTION public.create_site(p_name text, p_latitude double precision, p_longitude double precision)
 RETURNS sites
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID;
    v_new_site public.sites;
BEGIN
    -- 1. Identify the authenticated user.
    v_actor_id := (SELECT auth.uid());

    IF v_actor_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    -- 2. Verify that the user is active.
    IF NOT public.is_active_user() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    -- 3. Verify administrator role.
    IF public.current_app_role() IS DISTINCT FROM
       'admin'::public.app_role THEN
        RAISE EXCEPTION 'Administrator permission required';
    END IF;

    -- 4. Validate the site name.
    IF p_name IS NULL OR LENGTH(TRIM(p_name)) = 0 THEN
        RAISE EXCEPTION 'Site name cannot be empty';
    END IF;

    -- 5. Validate coordinates.
    IF p_latitude IS NULL OR p_latitude NOT BETWEEN -90 AND 90 THEN
        RAISE EXCEPTION 'Invalid latitude';
    END IF;

    IF p_longitude IS NULL OR p_longitude NOT BETWEEN -180 AND 180 THEN
        RAISE EXCEPTION 'Invalid longitude';
    END IF;

    -- 6. Insert the site.
    INSERT INTO public.sites (
        name,
        latitude,
        longitude,
        created_by,
        updated_by
    )
    VALUES (
        TRIM(p_name),
        p_latitude,
        p_longitude,
        v_actor_id,
        v_actor_id
    )
    RETURNING * INTO v_new_site;

    -- 7. Record the audit event.
    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        new_values
    )
    VALUES (
        v_actor_id,
        'site_created',
        'site',
        v_new_site.id,
        TO_JSONB(v_new_site)
    );

    -- 8. Return the newly created record.
    RETURN v_new_site;
END;
$function$
;
ALTER FUNCTION public.create_site(p_name text, p_latitude double precision, p_longitude double precision) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.create_site(p_name text, p_latitude double precision, p_longitude double precision) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_site(p_name text, p_latitude double precision, p_longitude double precision) TO authenticated;

CREATE OR REPLACE FUNCTION public.create_site_checklist()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    INSERT INTO public.site_installation_checklists (site_id)
    VALUES (NEW.id)
    ON CONFLICT (site_id) DO NOTHING;

    RETURN NEW;
END;
$function$
;
ALTER FUNCTION public.create_site_checklist() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.create_site_checklist() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_site_checklist() TO PUBLIC;

CREATE OR REPLACE FUNCTION public.confirm_installation_selection()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID;
    v_role public.app_role;
    v_selection public.installation_selection%ROWTYPE;
    v_selected_count INTEGER;
    v_round_count INTEGER;
    v_active_round_count INTEGER;
    v_assignments JSONB;
    v_confirmed_at TIMESTAMPTZ;
BEGIN
    v_actor := (SELECT auth.uid());

    -- 1. Validate the acting user's active profile.
    v_role := public.lock_active_profile_role();

    IF v_role IS DISTINCT FROM 'client'::public.app_role THEN
        RAISE EXCEPTION 'Only clients can confirm installation selection';
    END IF;

    -- 2. Lock the singleton selection row first.
    SELECT *
    INTO v_selection
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Global installation selection record not found';
    END IF;

    IF v_selection.status = 'confirmed'::public.selection_status THEN
        RAISE EXCEPTION 'Installation selection is already confirmed';
    END IF;

    -- 3. Lock all selected active site records in consistent order.
    PERFORM s.id
    FROM public.sites s
    WHERE s.installation_round_id IS NOT NULL
      AND s.is_deleted = FALSE
    ORDER BY s.id
    FOR SHARE;

    -- 4. Reject an empty selection.
    SELECT COUNT(*)
    INTO v_selected_count
    FROM public.sites s
    WHERE s.installation_round_id IS NOT NULL
      AND s.is_deleted = FALSE;

    IF v_selected_count = 0 THEN
        RAISE EXCEPTION 'Cannot confirm an empty installation selection';
    END IF;

    -- 5. Ensure no deleted site remains assigned.
    IF EXISTS (
        SELECT 1
        FROM public.sites s
        WHERE s.installation_round_id IS NOT NULL
          AND s.is_deleted = TRUE
    ) THEN
        RAISE EXCEPTION 'Selection contains deleted sites';
    END IF;

    -- 6. Lock the referenced active rounds.
    PERFORM r.id
    FROM public.installation_rounds r
    WHERE r.is_active = TRUE
      AND r.id IN (
          SELECT DISTINCT s.installation_round_id
          FROM public.sites s
          WHERE s.installation_round_id IS NOT NULL
            AND s.is_deleted = FALSE
      )
    ORDER BY r.id
    FOR SHARE;

    -- 7. Verify every selected site references an active round.
    SELECT COUNT(DISTINCT s.installation_round_id)
    INTO v_round_count
    FROM public.sites s
    WHERE s.installation_round_id IS NOT NULL
      AND s.is_deleted = FALSE;

    SELECT COUNT(*)
    INTO v_active_round_count
    FROM public.installation_rounds r
    WHERE r.is_active = TRUE
      AND r.id IN (
          SELECT DISTINCT s.installation_round_id
          FROM public.sites s
          WHERE s.installation_round_id IS NOT NULL
            AND s.is_deleted = FALSE
      );

    IF v_round_count <> v_active_round_count THEN
        RAISE EXCEPTION 'Selection contains assignments to inactive or unavailable rounds';
    END IF;

    -- 8. Independently enforce maximum capacity per round.
    IF EXISTS (
        SELECT 1
        FROM public.installation_rounds r
        JOIN (
            SELECT
                s.installation_round_id AS round_id,
                COUNT(*)::INTEGER AS assigned_count
            FROM public.sites s
            WHERE s.installation_round_id IS NOT NULL
              AND s.is_deleted = FALSE
            GROUP BY s.installation_round_id
        ) assigned
          ON assigned.round_id = r.id
        WHERE r.is_active = TRUE
          AND assigned.assigned_count > r.target_sites
    ) THEN
        RAISE EXCEPTION 'One or more installation rounds exceed their maximum site capacity';
    END IF;

    -- 9. Capture the complete selection for auditing.
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'site_id', s.id,
                'installation_round_id', s.installation_round_id
            )
            ORDER BY s.id
        ),
        '[]'::JSONB
    )
    INTO v_assignments
    FROM public.sites s
    WHERE s.installation_round_id IS NOT NULL
      AND s.is_deleted = FALSE;

    -- 10. Confirm the selection.
    v_confirmed_at := NOW();

    UPDATE public.installation_selection
    SET
        status = 'confirmed'::public.selection_status,
        confirmed_by = v_actor,
        confirmed_at = v_confirmed_at
    WHERE id = TRUE;

    -- 11. Audit confirmation.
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
        'confirm_installation_selection',
        'installation_selection',
        NULL,
        jsonb_build_object(
            'status', v_selection.status,
            'confirmed_by', v_selection.confirmed_by,
            'confirmed_at', v_selection.confirmed_at
        ),
        jsonb_build_object(
            'status', 'confirmed',
            'confirmed_by', v_actor,
            'confirmed_at', v_confirmed_at,
            'selected_sites', v_selected_count,
            'assignments', v_assignments
        )
    );

    RETURN jsonb_build_object(
        'status', 'confirmed',
        'confirmed_by', v_actor,
        'confirmed_at', v_confirmed_at,
        'selected_sites', v_selected_count,
        'assignments', v_assignments
    );
END;
$function$
;
ALTER FUNCTION public.confirm_installation_selection() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.confirm_installation_selection() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.confirm_installation_selection() TO authenticated;

CREATE OR REPLACE FUNCTION public.create_installation_round(p_name text, p_sequence integer, p_target_sites integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID := (SELECT auth.uid());
    v_role public.app_role;
    v_selection_status public.selection_status;
    v_round public.installation_rounds%ROWTYPE;
BEGIN
    v_role := public.lock_active_profile_role();

    IF v_role <> 'admin' THEN
        RAISE EXCEPTION 'Only administrators can create installation rounds';
    END IF;

    IF p_name IS NULL OR btrim(p_name) = '' THEN
        RAISE EXCEPTION 'Round name cannot be empty';
    END IF;

    IF p_sequence IS NULL OR p_sequence <= 0 THEN
        RAISE EXCEPTION 'Round sequence must be greater than zero';
    END IF;

    IF p_target_sites IS NULL OR p_target_sites < 0 THEN
        RAISE EXCEPTION 'Round capacity cannot be negative';
    END IF;

    -- Lock the singleton selection before changing round configuration.
    SELECT status
    INTO v_selection_status
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation selection record not found';
    END IF;

    IF v_selection_status <> 'draft' THEN
        RAISE EXCEPTION 'Round configuration cannot change while selection is confirmed';
    END IF;

    INSERT INTO public.installation_rounds (
        name,
        sequence,
        target_sites,
        is_active,
        created_by,
        updated_by
    )
    VALUES (
        btrim(p_name),
        p_sequence,
        p_target_sites,
        TRUE,
        v_actor_id,
        v_actor_id
    )
    RETURNING * INTO v_round;

    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        new_values
    )
    VALUES (
        v_actor_id,
        'create_installation_round',
        'installation_round',
        v_round.id,
        jsonb_build_object(
            'name', v_round.name,
            'sequence', v_round.sequence,
            'target_sites', v_round.target_sites,
            'is_active', v_round.is_active
        )
    );

    RETURN jsonb_build_object(
        'id', v_round.id,
        'name', v_round.name,
        'sequence', v_round.sequence,
        'target_sites', v_round.target_sites,
        'is_active', v_round.is_active,
        'created_at', v_round.created_at
    );
END;
$function$
;
ALTER FUNCTION public.create_installation_round(p_name text, p_sequence integer, p_target_sites integer) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.create_installation_round(p_name text, p_sequence integer, p_target_sites integer) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.create_installation_round(p_name text, p_sequence integer, p_target_sites integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.enforce_admin_limit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    existing_admin_count INTEGER;
BEGIN
    IF NEW.role = 'admin'::public.app_role THEN

        -- Serialize concurrent admin creation attempts.
        PERFORM pg_advisory_xact_lock(20261218, 1);

        SELECT COUNT(*)
        INTO existing_admin_count
        FROM public.profiles
        WHERE role = 'admin'::public.app_role
          AND id <> NEW.id;

        IF existing_admin_count >= 2 THEN
            RAISE EXCEPTION
                'Maximum number of administrator accounts reached';
        END IF;

    END IF;

    RETURN NEW;
END;
$function$
;
ALTER FUNCTION public.enforce_admin_limit() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.enforce_admin_limit() FROM PUBLIC, anon, authenticated, service_role;

CREATE OR REPLACE FUNCTION public.deactivate_installation_round(p_round_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID := (SELECT auth.uid());
    v_role public.app_role;
    v_selection_status public.selection_status;
    v_round public.installation_rounds%ROWTYPE;
    v_assigned_count INTEGER;
BEGIN
    v_role := public.lock_active_profile_role();

    IF v_role <> 'admin' THEN
        RAISE EXCEPTION 'Only administrators can deactivate installation rounds';
    END IF;

    IF p_round_id IS NULL THEN
        RAISE EXCEPTION 'Round ID is required';
    END IF;

    -- Lock singleton selection first.
    SELECT status
    INTO v_selection_status
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation selection record not found';
    END IF;

    IF v_selection_status <> 'draft' THEN
        RAISE EXCEPTION 'Round configuration cannot change while selection is confirmed';
    END IF;

    -- Lock the target round.
    SELECT *
    INTO v_round
    FROM public.installation_rounds
    WHERE id = p_round_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation round not found';
    END IF;

    IF NOT v_round.is_active THEN
        RAISE EXCEPTION 'Installation round is already inactive';
    END IF;

    -- Prevent deactivation while sites remain assigned.
    SELECT COUNT(*)::INTEGER
    INTO v_assigned_count
    FROM public.sites
    WHERE installation_round_id = p_round_id
      AND is_deleted = FALSE;

    IF v_assigned_count > 0 THEN
        RAISE EXCEPTION
            'Cannot deactivate round while % site(s) remain assigned',
            v_assigned_count;
    END IF;

    UPDATE public.installation_rounds
    SET
        is_active = FALSE,
        updated_by = v_actor_id
    WHERE id = p_round_id
    RETURNING * INTO v_round;

    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor_id,
        'deactivate_installation_round',
        'installation_round',
        v_round.id,
        jsonb_build_object(
            'is_active', TRUE
        ),
        jsonb_build_object(
            'is_active', FALSE
        )
    );

    RETURN jsonb_build_object(
        'id', v_round.id,
        'name', v_round.name,
        'sequence', v_round.sequence,
        'is_active', v_round.is_active,
        'deactivated_at', v_round.updated_at
    );
END;
$function$
;
ALTER FUNCTION public.deactivate_installation_round(p_round_id uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.deactivate_installation_round(p_round_id uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.deactivate_installation_round(p_round_id uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.request_selection_unlock(p_reason text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID;
    v_role public.app_role;
    v_selection public.installation_selection%ROWTYPE;
    v_request_id UUID;
    v_requested_at TIMESTAMPTZ;
BEGIN
    v_actor := (SELECT auth.uid());

    -- 1. Validate active client identity.
    v_role := public.lock_active_profile_role();

    IF v_role IS DISTINCT FROM 'client'::public.app_role THEN
        RAISE EXCEPTION 'Only clients can request selection unlock';
    END IF;

    -- 2. Validate request reason.
    IF p_reason IS NULL OR length(btrim(p_reason)) = 0 THEN
        RAISE EXCEPTION 'An unlock request reason is required';
    END IF;

    IF length(btrim(p_reason)) > 2000 THEN
        RAISE EXCEPTION 'Unlock request reason cannot exceed 2000 characters';
    END IF;

    -- 3. Lock the singleton selection row first.
    SELECT *
    INTO v_selection
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Global installation selection record not found';
    END IF;

    IF v_selection.status IS DISTINCT FROM 'confirmed'::public.selection_status THEN
        RAISE EXCEPTION 'Selection must be confirmed before an unlock can be requested';
    END IF;

    -- 4. Insert the unlock request.
    -- The existing partial unique index guarantees one pending request globally.
    v_requested_at := NOW();

    INSERT INTO public.selection_unlock_requests (
        requested_by,
        request_reason,
        status,
        requested_at
    )
    VALUES (
        v_actor,
        btrim(p_reason),
        'pending',
        v_requested_at
    )
    RETURNING id INTO v_request_id;

    -- 5. Audit the request.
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
        'request_selection_unlock',
        'selection_unlock_request',
        v_request_id,
        NULL,
        jsonb_build_object(
            'requested_by', v_actor,
            'request_reason', btrim(p_reason),
            'status', 'pending',
            'requested_at', v_requested_at
        )
    );

    RETURN jsonb_build_object(
        'request_id', v_request_id,
        'requested_by', v_actor,
        'status', 'pending',
        'requested_at', v_requested_at
    );
END;
$function$
;
ALTER FUNCTION public.request_selection_unlock(p_reason text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.request_selection_unlock(p_reason text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.request_selection_unlock(p_reason text) TO authenticated;

CREATE OR REPLACE FUNCTION public.review_selection_unlock_request(p_request_id uuid, p_decision text, p_review_reason text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID := (SELECT auth.uid());
    v_role public.app_role;
    v_selection public.installation_selection%ROWTYPE;
    v_request public.selection_unlock_requests%ROWTYPE;
    v_decision TEXT := lower(btrim(p_decision));
    v_review_reason TEXT := NULLIF(btrim(p_review_reason), '');
BEGIN
    -- Authenticate and lock the active actor profile.
    v_role := public.lock_active_profile_role();

    IF v_role <> 'admin' THEN
        RAISE EXCEPTION 'Only administrators can review unlock requests';
    END IF;

    IF p_request_id IS NULL THEN
        RAISE EXCEPTION 'A request ID is required';
    END IF;

    IF v_decision IS NULL
        OR v_decision NOT IN ('approved', 'rejected') THEN
        RAISE EXCEPTION 'Decision must be approved or rejected';
    END IF;

    -- A rejection must include a meaningful explanation.
    IF v_decision = 'rejected' AND v_review_reason IS NULL THEN
        RAISE EXCEPTION 'A review explanation is required when rejecting a request';
    END IF;

    -- Lock order: singleton selection first.
    SELECT *
    INTO v_selection
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation selection record not found';
    END IF;

    IF v_selection.status <> 'confirmed' THEN
        RAISE EXCEPTION 'The installation selection is not confirmed';
    END IF;

    -- Lock the request after the singleton selection.
    SELECT *
    INTO v_request
    FROM public.selection_unlock_requests
    WHERE id = p_request_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unlock request not found';
    END IF;

    IF v_request.status <> 'pending' THEN
        RAISE EXCEPTION 'This unlock request has already been reviewed';
    END IF;

    -- Record the review decision.
    UPDATE public.selection_unlock_requests
    SET
        status = v_decision,
        reviewed_by = v_actor_id,
        reviewed_at = NOW(),
        review_reason = v_review_reason
    WHERE id = p_request_id
    RETURNING * INTO v_request;

    -- Approval atomically unlocks the selection.
    IF v_decision = 'approved' THEN
        UPDATE public.installation_selection
        SET
            status = 'draft',
            confirmed_by = NULL,
            confirmed_at = NULL
        WHERE id = TRUE;

        INSERT INTO public.audit_logs (
            actor_id,
            action,
            entity_type,
            entity_id,
            old_values,
            new_values
        )
        VALUES (
            v_actor_id,
            'unlock_selection',
            'installation_selection',
            NULL,
            jsonb_build_object(
                'status', v_selection.status,
                'confirmed_by', v_selection.confirmed_by,
                'confirmed_at', v_selection.confirmed_at
            ),
            jsonb_build_object(
                'status', 'draft',
                'confirmed_by', NULL,
                'confirmed_at', NULL
            )
        );
    END IF;

    -- Audit the request decision for both approval and rejection.
    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor_id,
        'review_selection_unlock_request',
        'selection_unlock_request',
        v_request.id,
        jsonb_build_object(
            'status', 'pending',
            'request_reason', v_request.request_reason
        ),
        jsonb_build_object(
            'status', v_request.status,
            'reviewed_by', v_request.reviewed_by,
            'reviewed_at', v_request.reviewed_at,
            'review_reason', v_request.review_reason
        )
    );

    RETURN jsonb_build_object(
        'request_id', v_request.id,
        'decision', v_request.status,
        'reviewed_by', v_request.reviewed_by,
        'reviewed_at', v_request.reviewed_at,
        'review_reason', v_request.review_reason,
        'selection_status',
            CASE
                WHEN v_decision = 'approved' THEN 'draft'
                ELSE 'confirmed'
            END
    );
END;
$function$
;
ALTER FUNCTION public.review_selection_unlock_request(p_request_id uuid, p_decision text, p_review_reason text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.review_selection_unlock_request(p_request_id uuid, p_decision text, p_review_reason text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.review_selection_unlock_request(p_request_id uuid, p_decision text, p_review_reason text) TO authenticated;

CREATE OR REPLACE FUNCTION public.reorder_installation_rounds(p_round_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID := (SELECT auth.uid());
    v_role public.app_role;
    v_selection_status public.selection_status;

    v_active_count INTEGER;
    v_matching_count INTEGER;
    v_distinct_count INTEGER;

    v_max_sequence BIGINT;
    v_sequence_slots INTEGER[];
    v_old_ids UUID[];
    v_old_order JSONB;
    v_new_order JSONB;
BEGIN
    v_role := public.lock_active_profile_role();

    IF v_role <> 'admin' THEN
        RAISE EXCEPTION 'Only administrators can reorder installation rounds';
    END IF;

    IF p_round_ids IS NULL THEN
        RAISE EXCEPTION 'Round ID array is required';
    END IF;

    -- Lock the singleton selection first.
    SELECT status
    INTO v_selection_status
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation selection record not found';
    END IF;

    IF v_selection_status <> 'draft' THEN
        RAISE EXCEPTION 'Round configuration cannot change while selection is confirmed';
    END IF;

    -- Lock all rounds so sequence changes cannot race.
    PERFORM 1
    FROM public.installation_rounds
    ORDER BY id
    FOR UPDATE;

    SELECT COUNT(*)::INTEGER
    INTO v_active_count
    FROM public.installation_rounds
    WHERE is_active = TRUE;

    IF cardinality(p_round_ids) <> v_active_count THEN
        RAISE EXCEPTION
            'The submitted list must contain every active round exactly once';
    END IF;

    SELECT COUNT(DISTINCT submitted.id)::INTEGER
    INTO v_distinct_count
    FROM unnest(p_round_ids) AS submitted(id);

    IF v_distinct_count <> cardinality(p_round_ids) THEN
        RAISE EXCEPTION 'Duplicate round IDs are not allowed';
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_matching_count
    FROM unnest(p_round_ids) AS submitted(id)
    JOIN public.installation_rounds r
      ON r.id = submitted.id
     AND r.is_active = TRUE;

    IF v_matching_count <> v_active_count THEN
        RAISE EXCEPTION
            'The submitted list contains an invalid or inactive round';
    END IF;

    -- Preserve the existing active sequence numbers.
    SELECT
        COALESCE(
            array_agg(id ORDER BY sequence),
            ARRAY[]::UUID[]
        ),
        COALESCE(
            array_agg(sequence ORDER BY sequence),
            ARRAY[]::INTEGER[]
        ),
        COALESCE(
            jsonb_agg(
                jsonb_build_object(
                    'id', id,
                    'sequence', sequence
                )
                ORDER BY sequence
            ),
            '[]'::JSONB
        )
    INTO v_old_ids, v_sequence_slots, v_old_order
    FROM public.installation_rounds
    WHERE is_active = TRUE;

    -- No reordering is necessary if the order is unchanged.
    IF v_old_ids = p_round_ids THEN
        RETURN jsonb_build_object(
            'changed', FALSE,
            'rounds', v_old_order
        );
    END IF;

    -- Find the highest sequence across active and inactive rounds.
    SELECT COALESCE(MAX(sequence), 0)::BIGINT
    INTO v_max_sequence
    FROM public.installation_rounds;

    -- Temporary sequence numbers must fit in INTEGER.
    IF v_max_sequence + v_active_count > 2147483647 THEN
        RAISE EXCEPTION 'Insufficient sequence number space for safe reordering';
    END IF;

    -- Move active rounds into an unused temporary sequence range.
    UPDATE public.installation_rounds r
    SET sequence = (v_max_sequence + submitted.ordinality)::INTEGER
    FROM unnest(p_round_ids) WITH ORDINALITY
         AS submitted(id, ordinality)
    WHERE r.id = submitted.id;

    -- Assign the preserved sequence slots in the requested order.
    UPDATE public.installation_rounds r
    SET
        sequence = v_sequence_slots[submitted.ordinality],
        updated_by = v_actor_id
    FROM unnest(p_round_ids) WITH ORDINALITY
         AS submitted(id, ordinality)
    WHERE r.id = submitted.id;

    SELECT jsonb_agg(
        jsonb_build_object(
            'id', submitted.id,
            'sequence', v_sequence_slots[submitted.ordinality]
        )
        ORDER BY submitted.ordinality
    )
    INTO v_new_order
    FROM unnest(p_round_ids) WITH ORDINALITY
         AS submitted(id, ordinality);

    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor_id,
        'reorder_installation_rounds',
        'installation_rounds',
        NULL,
        jsonb_build_object('rounds', v_old_order),
        jsonb_build_object('rounds', v_new_order)
    );

    RETURN jsonb_build_object(
        'changed', TRUE,
        'rounds', v_new_order
    );
END;
$function$
;
ALTER FUNCTION public.reorder_installation_rounds(p_round_ids uuid[]) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.reorder_installation_rounds(p_round_ids uuid[]) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.reorder_installation_rounds(p_round_ids uuid[]) TO authenticated;

CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog'
AS $function$
DECLARE
  cmd record;
  tbl name;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        SELECT c.relname INTO tbl FROM pg_catalog.pg_class c WHERE c.oid = cmd.objid;
        EXECUTE format('alter table if exists %I.%I enable row level security', cmd.schema_name, tbl);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$function$
;
ALTER FUNCTION public.rls_auto_enable() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.rls_auto_enable() TO PUBLIC;

CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
    NEW.updated_at = NOW();

    RETURN NEW;
END;
$function$
;
ALTER FUNCTION public.set_updated_at() OWNER TO postgres;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.set_updated_at() TO PUBLIC;

CREATE OR REPLACE FUNCTION public.soft_delete_site(p_site_id uuid)
 RETURNS sites
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID;
    v_old_site public.sites;
    v_deleted_site public.sites;
BEGIN
    -- 1. Identify the authenticated user.
    v_actor_id := (SELECT auth.uid());

    IF v_actor_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    -- 2. Verify that the user is active.
    IF NOT public.is_active_user() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    -- 3. Verify administrator role.
    IF public.current_app_role() IS DISTINCT FROM
       'admin'::public.app_role THEN
        RAISE EXCEPTION 'Administrator permission required';
    END IF;

    -- 4. Validate the site ID.
    IF p_site_id IS NULL THEN
        RAISE EXCEPTION 'Site ID is required';
    END IF;

    -- 5. Retrieve and lock the existing site.
    SELECT s.*
    INTO v_old_site
    FROM public.sites AS s
    WHERE s.id = p_site_id
      AND s.is_deleted = FALSE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Site not found or already deleted';
    END IF;

    -- 6. Prevent deletion of selected sites.
    IF v_old_site.installation_round IS NOT NULL THEN
        RAISE EXCEPTION
            'Cannot delete a site assigned to an installation round';
    END IF;

    -- 7. Prevent deletion of sites with installation activity.
    IF v_old_site.status <> 'pending'::public.installation_status THEN
        RAISE EXCEPTION
            'Cannot delete a site that has installation activity';
    END IF;

    -- 8. Perform the soft deletion.
    UPDATE public.sites
    SET
        is_deleted = TRUE,
        deleted_at = NOW(),
        deleted_by = v_actor_id,
        updated_by = v_actor_id
    WHERE id = p_site_id
    RETURNING * INTO v_deleted_site;

    -- 9. Record the audit event.
    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor_id,
        'site_deleted',
        'site',
        v_deleted_site.id,
        TO_JSONB(v_old_site),
        TO_JSONB(v_deleted_site)
    );

    -- 10. Return the updated record.
    RETURN v_deleted_site;
END;
$function$
;
ALTER FUNCTION public.soft_delete_site(p_site_id uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.soft_delete_site(p_site_id uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.soft_delete_site(p_site_id uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.save_installation_selection(p_assignments jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor UUID;
    v_role public.app_role;
    v_selection public.installation_selection%ROWTYPE;
    v_old_assignments JSONB;
    v_new_assignments JSONB;
    v_selected_count INTEGER;
BEGIN
    v_actor := (SELECT auth.uid());

    -- 1. Validate the acting user's active profile.
    v_role := public.lock_active_profile_role();

    IF v_role IS DISTINCT FROM 'client'::public.app_role THEN
        RAISE EXCEPTION 'Only clients can modify installation selection';
    END IF;

    -- 2. Validate the input structure.
    IF p_assignments IS NULL
       OR jsonb_typeof(p_assignments) IS DISTINCT FROM 'array'
    THEN
        RAISE EXCEPTION 'Assignments must be a JSON array';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(p_assignments) AS item(value)
        WHERE jsonb_typeof(item.value) IS DISTINCT FROM 'object'
           OR NOT (item.value ? 'site_id')
           OR NOT (item.value ? 'installation_round_id')
           OR jsonb_typeof(item.value->'site_id') IS DISTINCT FROM 'string'
           OR jsonb_typeof(item.value->'installation_round_id') IS DISTINCT FROM 'string'
           OR NULLIF(item.value->>'site_id', '') IS NULL
           OR NULLIF(item.value->>'installation_round_id', '') IS NULL
    ) THEN
        RAISE EXCEPTION 'Each assignment must contain valid site_id and installation_round_id strings';
    END IF;

    -- Invalid UUID strings raise PostgreSQL cast errors.
    -- Duplicate site assignments are not permitted.
    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(p_assignments) AS item(value)
        GROUP BY (item.value->>'site_id')::UUID
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION 'A site can only be assigned once';
    END IF;

    -- 3. Lock the singleton selection row first.
    SELECT *
    INTO v_selection
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Global installation selection record not found';
    END IF;

    IF v_selection.status = 'confirmed'::public.selection_status THEN
        RAISE EXCEPTION 'Installation selection is confirmed and locked';
    END IF;

    -- 4. Lock active sites in consistent order.
    PERFORM s.id
    FROM public.sites s
    WHERE s.is_deleted = FALSE
    ORDER BY s.id
    FOR UPDATE;

    -- 5. Lock and validate requested active rounds.
    PERFORM r.id
    FROM public.installation_rounds r
    WHERE r.is_active = TRUE
      AND r.id IN (
          SELECT (item.value->>'installation_round_id')::UUID
          FROM jsonb_array_elements(p_assignments) AS item(value)
      )
    ORDER BY r.id
    FOR SHARE;

    IF (
        SELECT COUNT(DISTINCT (item.value->>'installation_round_id')::UUID)
        FROM jsonb_array_elements(p_assignments) AS item(value)
    ) <> (
        SELECT COUNT(*)
        FROM public.installation_rounds r
        WHERE r.is_active = TRUE
          AND r.id IN (
              SELECT (item.value->>'installation_round_id')::UUID
              FROM jsonb_array_elements(p_assignments) AS item(value)
          )
    ) THEN
        RAISE EXCEPTION 'One or more requested installation rounds are unavailable';
    END IF;

    -- 6. Enforce maximum capacity for every requested round.
    IF EXISTS (
        SELECT 1
        FROM public.installation_rounds r
        JOIN (
            SELECT
                (item.value->>'installation_round_id')::UUID AS round_id,
                COUNT(*)::INTEGER AS assigned_count
            FROM jsonb_array_elements(p_assignments) AS item(value)
            GROUP BY (item.value->>'installation_round_id')::UUID
        ) proposed
          ON proposed.round_id = r.id
        WHERE r.is_active = TRUE
          AND proposed.assigned_count > r.target_sites
    ) THEN
        RAISE EXCEPTION 'One or more installation rounds exceed their maximum site capacity';
    END IF;

    -- 7. Validate that every requested site exists and is active.
    IF (
        SELECT COUNT(*)
        FROM jsonb_array_elements(p_assignments)
    ) <> (
        SELECT COUNT(*)
        FROM public.sites s
        WHERE s.is_deleted = FALSE
          AND s.id IN (
              SELECT (item.value->>'site_id')::UUID
              FROM jsonb_array_elements(p_assignments) AS item(value)
          )
    ) THEN
        RAISE EXCEPTION 'One or more requested sites are unavailable';
    END IF;

    -- 8. Capture the previous selection.
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'site_id', s.id,
                'installation_round_id', s.installation_round_id
            )
            ORDER BY s.id
        ),
        '[]'::JSONB
    )
    INTO v_old_assignments
    FROM public.sites s
    WHERE s.is_deleted = FALSE
      AND s.installation_round_id IS NOT NULL;

    -- 9. Clear existing assignments, then apply submitted draft.
    UPDATE public.sites
    SET
        installation_round_id = NULL,
        updated_by = v_actor
    WHERE is_deleted = FALSE
      AND installation_round_id IS NOT NULL;

    UPDATE public.sites s
    SET
        installation_round_id = (item.value->>'installation_round_id')::UUID,
        updated_by = v_actor
    FROM jsonb_array_elements(p_assignments) AS item(value)
    WHERE s.id = (item.value->>'site_id')::UUID
      AND s.is_deleted = FALSE;

    -- 10. Capture resulting selection.
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'site_id', s.id,
                'installation_round_id', s.installation_round_id
            )
            ORDER BY s.id
        ),
        '[]'::JSONB
    )
    INTO v_new_assignments
    FROM public.sites s
    WHERE s.is_deleted = FALSE
      AND s.installation_round_id IS NOT NULL;

    SELECT COUNT(*)
    INTO v_selected_count
    FROM public.sites s
    WHERE s.is_deleted = FALSE
      AND s.installation_round_id IS NOT NULL;

    -- 11. Audit changes only when assignments actually changed.
    IF v_old_assignments IS DISTINCT FROM v_new_assignments THEN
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
            'save_installation_selection',
            'installation_selection',
            NULL,
            jsonb_build_object(
                'status', v_selection.status,
                'assignments', v_old_assignments
            ),
            jsonb_build_object(
                'status', v_selection.status,
                'assignments', v_new_assignments
            )
        );
    END IF;

    RETURN jsonb_build_object(
        'status', v_selection.status,
        'selected_sites', v_selected_count,
        'assignments', v_new_assignments
    );
END;
$function$
;
ALTER FUNCTION public.save_installation_selection(p_assignments jsonb) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.save_installation_selection(p_assignments jsonb) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.save_installation_selection(p_assignments jsonb) TO authenticated;

CREATE OR REPLACE FUNCTION public.update_site(p_site_id uuid, p_name text, p_latitude double precision, p_longitude double precision)
 RETURNS sites
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID;
    v_old_site public.sites;
    v_updated_site public.sites;
BEGIN
    -- 1. Identify the authenticated user.
    v_actor_id := (SELECT auth.uid());

    IF v_actor_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
    END IF;

    -- 2. Verify that the user is active.
    IF NOT public.is_active_user() THEN
        RAISE EXCEPTION 'Account is inactive';
    END IF;

    -- 3. Verify administrator role.
    IF public.current_app_role() IS DISTINCT FROM
       'admin'::public.app_role THEN
        RAISE EXCEPTION 'Administrator permission required';
    END IF;

    -- 4. Validate the site ID.
    IF p_site_id IS NULL THEN
        RAISE EXCEPTION 'Site ID is required';
    END IF;

    -- 5. Validate the site name.
    IF p_name IS NULL OR LENGTH(TRIM(p_name)) = 0 THEN
        RAISE EXCEPTION 'Site name cannot be empty';
    END IF;

    -- 6. Validate coordinates.
    IF p_latitude IS NULL OR p_latitude NOT BETWEEN -90 AND 90 THEN
        RAISE EXCEPTION 'Invalid latitude';
    END IF;

    IF p_longitude IS NULL OR p_longitude NOT BETWEEN -180 AND 180 THEN
        RAISE EXCEPTION 'Invalid longitude';
    END IF;

    -- 7. Retrieve and lock the existing site.
    SELECT s.*
    INTO v_old_site
    FROM public.sites AS s
    WHERE s.id = p_site_id
      AND s.is_deleted = FALSE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Site not found or has been deleted';
    END IF;

    -- 8. Update only editable fields.
    UPDATE public.sites
    SET
        name = TRIM(p_name),
        latitude = p_latitude,
        longitude = p_longitude,
        updated_by = v_actor_id
    WHERE id = p_site_id
    RETURNING * INTO v_updated_site;

    -- 9. Record the audit event.
    INSERT INTO public.audit_logs (
        actor_id,
        action,
        entity_type,
        entity_id,
        old_values,
        new_values
    )
    VALUES (
        v_actor_id,
        'site_updated',
        'site',
        v_updated_site.id,
        TO_JSONB(v_old_site),
        TO_JSONB(v_updated_site)
    );

    -- 10. Return the updated site.
    RETURN v_updated_site;
END;
$function$
;
ALTER FUNCTION public.update_site(p_site_id uuid, p_name text, p_latitude double precision, p_longitude double precision) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.update_site(p_site_id uuid, p_name text, p_latitude double precision, p_longitude double precision) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.update_site(p_site_id uuid, p_name text, p_latitude double precision, p_longitude double precision) TO authenticated;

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
           AND v_site.site_manager_id = v_actor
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
ALTER FUNCTION public.update_site_checklist(p_site_id uuid, p_old_wayfinding_sign_dismantled boolean, p_old_lightbox_sign_dismantled boolean, p_new_wayfinding_sign_mounted boolean, p_new_lightbox_sign_mounted boolean, p_electrical_connection_tested boolean, p_mounting_fitting_tested boolean) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.update_site_checklist(p_site_id uuid, p_old_wayfinding_sign_dismantled boolean, p_old_lightbox_sign_dismantled boolean, p_new_wayfinding_sign_mounted boolean, p_new_lightbox_sign_mounted boolean, p_electrical_connection_tested boolean, p_mounting_fitting_tested boolean) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.update_site_checklist(p_site_id uuid, p_old_wayfinding_sign_dismantled boolean, p_old_lightbox_sign_dismantled boolean, p_new_wayfinding_sign_mounted boolean, p_new_lightbox_sign_mounted boolean, p_electrical_connection_tested boolean, p_mounting_fitting_tested boolean) TO authenticated;

CREATE OR REPLACE FUNCTION public.update_installation_round(p_round_id uuid, p_name text, p_target_sites integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_actor_id UUID := (SELECT auth.uid());
    v_role public.app_role;
    v_selection_status public.selection_status;
    v_round public.installation_rounds%ROWTYPE;
    v_old_values JSONB;
    v_new_values JSONB;
    v_assigned_count INTEGER;
BEGIN
    v_role := public.lock_active_profile_role();

    IF v_role <> 'admin' THEN
        RAISE EXCEPTION 'Only administrators can update installation rounds';
    END IF;

    IF p_round_id IS NULL THEN
        RAISE EXCEPTION 'Round ID is required';
    END IF;

    IF p_name IS NULL OR btrim(p_name) = '' THEN
        RAISE EXCEPTION 'Round name cannot be empty';
    END IF;

    IF p_target_sites IS NULL OR p_target_sites < 0 THEN
        RAISE EXCEPTION 'Round capacity cannot be negative';
    END IF;

    -- Lock the singleton selection first.
    SELECT status
    INTO v_selection_status
    FROM public.installation_selection
    WHERE id = TRUE
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation selection record not found';
    END IF;

    IF v_selection_status <> 'draft' THEN
        RAISE EXCEPTION 'Round configuration cannot change while selection is confirmed';
    END IF;

    -- Lock the target round.
    SELECT *
    INTO v_round
    FROM public.installation_rounds
    WHERE id = p_round_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Installation round not found';
    END IF;

    -- Count currently assigned, non-deleted sites.
    SELECT COUNT(*)::INTEGER
    INTO v_assigned_count
    FROM public.sites
    WHERE installation_round_id = p_round_id
      AND is_deleted = FALSE;

    IF p_target_sites < v_assigned_count THEN
        RAISE EXCEPTION
            'Capacity cannot be lower than the current assigned site count (%)',
            v_assigned_count;
    END IF;

    v_old_values := jsonb_build_object(
        'name', v_round.name,
        'target_sites', v_round.target_sites
    );

    UPDATE public.installation_rounds
    SET
        name = btrim(p_name),
        target_sites = p_target_sites,
        updated_by = v_actor_id
    WHERE id = p_round_id
    RETURNING * INTO v_round;

    v_new_values := jsonb_build_object(
        'name', v_round.name,
        'target_sites', v_round.target_sites
    );

    IF v_old_values IS DISTINCT FROM v_new_values THEN
        INSERT INTO public.audit_logs (
            actor_id,
            action,
            entity_type,
            entity_id,
            old_values,
            new_values
        )
        VALUES (
            v_actor_id,
            'update_installation_round',
            'installation_round',
            v_round.id,
            v_old_values,
            v_new_values
        );
    END IF;

    RETURN jsonb_build_object(
        'id', v_round.id,
        'name', v_round.name,
        'sequence', v_round.sequence,
        'target_sites', v_round.target_sites,
        'is_active', v_round.is_active,
        'assigned_sites', v_assigned_count,
        'updated_at', v_round.updated_at
    );
END;
$function$
;
ALTER FUNCTION public.update_installation_round(p_round_id uuid, p_name text, p_target_sites integer) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.update_installation_round(p_round_id uuid, p_name text, p_target_sites integer) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.update_installation_round(p_round_id uuid, p_name text, p_target_sites integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.wilbi_round_alerts(p_token text)
 RETURNS TABLE(event_id uuid, event_action text, event_time timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM wilbi_alerts.access_config
        WHERE token_hash =
            encode(sha256(convert_to(p_token, 'UTF8')), 'hex')
    ) THEN
        RAISE EXCEPTION 'Unauthorized';
    END IF;

    RETURN QUERY
    SELECT
        a.id,
        a.action,
        a.created_at
    FROM public.audit_logs a
    WHERE a.created_at >= now() - INTERVAL '24 hours'
      AND a.action IN (
        'save_installation_selection',
        'confirm_installation_selection',
        'request_selection_unlock',
        'review_selection_unlock_request',
        'unlock_selection',
        'create_installation_round',
        'update_installation_round',
        'deactivate_installation_round',
        'reorder_installation_rounds'
      )
    ORDER BY a.created_at ASC;
END;
$function$
;
ALTER FUNCTION public.wilbi_round_alerts(p_token text) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.wilbi_round_alerts(p_token text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.wilbi_round_alerts(p_token text) TO anon;
CREATE TRIGGER enforce_maximum_two_admins BEFORE INSERT OR UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION enforce_admin_limit();
CREATE TRIGGER set_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_sites_updated_at BEFORE UPDATE ON public.sites FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_create_site_checklist AFTER INSERT ON public.sites FOR EACH ROW EXECUTE FUNCTION create_site_checklist();
CREATE TRIGGER trg_installation_rounds_updated_at BEFORE UPDATE ON public.installation_rounds FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_site_checklists_updated_at BEFORE UPDATE ON public.site_installation_checklists FOR EACH ROW EXECUTE FUNCTION set_updated_at();
ALTER TABLE public.installation_selection ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.installation_selection NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.installation_selection FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.installation_selection TO authenticated;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.profiles FROM PUBLIC, anon, authenticated, service_role;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.profiles TO anon;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.profiles TO authenticated;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.profiles TO service_role;
ALTER TABLE public.site_media ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_media NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.site_media FROM PUBLIC, anon, authenticated, service_role;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.site_media TO anon;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.site_media TO authenticated;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.site_media TO service_role;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.audit_logs FROM PUBLIC, anon, authenticated, service_role;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.audit_logs TO anon;
GRANT SELECT, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.audit_logs TO authenticated;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.audit_logs TO service_role;
ALTER TABLE wilbi_alerts.access_config DISABLE ROW LEVEL SECURITY;
ALTER TABLE wilbi_alerts.access_config NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE wilbi_alerts.access_config FROM PUBLIC, anon, authenticated, service_role;
ALTER TABLE public.site_installation_checklists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_installation_checklists NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.site_installation_checklists FROM PUBLIC, anon, authenticated, service_role;
GRANT TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON TABLE public.site_installation_checklists TO service_role;
GRANT SELECT ON TABLE public.site_installation_checklists TO authenticated;
ALTER TABLE public.selection_unlock_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.selection_unlock_requests NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.selection_unlock_requests FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.selection_unlock_requests TO authenticated;
ALTER TABLE public.installation_rounds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.installation_rounds NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.installation_rounds FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.installation_rounds TO authenticated;
ALTER TABLE public.sites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sites NO FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.sites FROM PUBLIC, anon, authenticated, service_role;
GRANT SELECT ON TABLE public.sites TO authenticated;
CREATE POLICY "Active users can read selection" ON public.installation_selection AS PERMISSIVE FOR SELECT TO authenticated USING (( SELECT is_active_user() AS is_active_user));
CREATE POLICY "Admins can read all profiles" ON public.profiles AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT current_app_role() AS current_app_role) = 'admin'::app_role));
CREATE POLICY "Users can read their own profile" ON public.profiles AS PERMISSIVE FOR SELECT TO authenticated USING (((id = ( SELECT auth.uid() AS uid)) AND ( SELECT is_active_user() AS is_active_user)));
CREATE POLICY "Active users can read site media" ON public.site_media AS PERMISSIVE FOR SELECT TO authenticated USING (( SELECT is_active_user() AS is_active_user));
CREATE POLICY "Admins can read audit logs" ON public.audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT current_app_role() AS current_app_role) = 'admin'::app_role));
CREATE POLICY "Active users can read site checklists" ON public.site_installation_checklists AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active_user() AND (EXISTS ( SELECT 1
   FROM sites s
  WHERE ((s.id = site_installation_checklists.site_id) AND (s.is_deleted = false))))));
CREATE POLICY "Admins and requesters can read unlock requests" ON public.selection_unlock_requests AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active_user() AND ((current_app_role() = 'admin'::app_role) OR ((current_app_role() = 'client'::app_role) AND (requested_by = ( SELECT auth.uid() AS uid))))));
CREATE POLICY "Active users can read installation rounds" ON public.installation_rounds AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active_user() AND ((current_app_role() = 'admin'::app_role) OR (is_active = true))));
CREATE POLICY "Active users can read sites" ON public.sites AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT is_active_user() AS is_active_user) AND (is_deleted = false)));
DO $event$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_event_trigger WHERE evtname = 'ensure_rls') THEN
    CREATE EVENT TRIGGER ensure_rls ON ddl_command_end
      WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      EXECUTE FUNCTION public.rls_auto_enable();
  ELSIF NOT EXISTS (SELECT FROM pg_event_trigger WHERE evtname = 'ensure_rls'
    AND evtfoid = 'public.rls_auto_enable()'::regprocedure AND evtenabled = 'O'
    AND evtevent = 'ddl_command_end' AND evttags = ARRAY['CREATE TABLE','CREATE TABLE AS','SELECT INTO']::text[]) THEN
    RAISE EXCEPTION 'Review existing ensure_rls configuration';
  END IF;
END
$event$;
COMMIT;
