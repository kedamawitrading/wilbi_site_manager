# WILBI checkpoint • 2026-12-29

Read AGENTS.md first. V1 tracks installation work across sites. It is live on Cloudflare Pages (wilbi-site-manager.pages.dev) and in active use. V2 has a tight operational deadline with no confirmed date in this brief.

## Git and isolation

devV2 at 9ee28385789db05bb1f4fb352dd3bd7fd677d6b8 tracks origin/devV2. The initial tree was clean. Uncommitted additions are these two root documents and the Flutter project's docs/v1_schema_gaps.md, supabase/baseline/v1_schema.sql, supabase/dev_seed.sql, supabase/releases/v2_release.sql and supabase/functions/provision-user/.gitkeep.
Develop directly on devV2, created from dev. No V2 feature branches. dev handles stable integration and V1 maintenance. Optional emergency branches start from dev and follow hotfix/* → dev → main. Bring relevant patches into devV2 and reconcile database fixes with development and v2_release.sql. Release via devV2 → dev → main, then resume direct development on dev. Branch switches and Git changes require explicit instructions. Push tested units to personal origin only on instruction. Synchronize company manually. Its main deploys production after backend approval. Preview alone does not isolate the database.

Relative paths below start in wilbi_site_manager/. Production ciigveiceamreqrvngvm matched local env.json, MCP configuration and live URL. MCP used supabase_read_only_user with transaction_read_only on. MCP now targets development zterorjmvxodsebfmygh with write access as postgres. The developer configured the private development R2 bucket. Connectivity testing is pending C2. lib/main.dart and cloudflare-build.sh use compile-time Supabase settings. Local env.dev.json and the default VS Code development launch are configured. Environment variants are ignored. Never use the existing production configuration for development.

## V1 and A2

Flutter web uses Supabase Auth, PostgreSQL RLS, RPCs and provision-user. V1 shipped role dashboards, account activation and password recovery, site CRUD and soft deletion, manager assignment, filtering, maps, installation rounds, checklist status, feedback, responsive dialogs and themes. Earlier deployment smoke checks were user-reported. Keep the latest refresh result and validate stale manager and round dropdown options.

See lib/services/ and lib/features/sites/sites_dashboard.dart. Auth users own profiles via cascading deletion. enforce_admin_limit serializes the two-admin limit. admin_create_profile, admin_update_profile and complete_initial_password_setup support account lifecycle. Sites reference profiles and installation_rounds. Only clients edit draft selections. Confirmation locks installation_selection until approval of a selection_unlock_requests entry. Preserve transaction locks and audit_logs. Assigned managers use update_site_checklist for status. Each site needs a site_installation_checklists row because the reader calls single(). site_media references sites and uploader profiles.

The catalog baseline includes private wilbi_alerts configuration structure and wilbi_round_alerts. See docs/v1_schema_gaps.md for ACL concerns, exact scope, external administrator email configuration and missing provision-user source. The release file has a header only. A2 organization and capture accepted. Baseline frozen. A5 replayed in dependency order on development. Catalog definitions and effective grants matched except for the platform helper definition described below. Defer native dump unless a material gap emerges.
High priority before production release (C4): verify and remediate elevated grants including anon TRUNCATE. Production privilege changes require explicit approval. No V2 changes or production writes.

## Priorities

1. Role-specific notifications, email consent and in-app badges.
2. Media support, primarily site installation photographs using private Cloudflare R2 storage.
3. Server-triggered updates and frontend session validation.
4. System-wide security hardening.

For the deadline-driven initial release, retain the existing administrator email mechanism, prioritize reliable photo uploads and defer nonessential notification infrastructure and visual refinements.

## Tracker

**Stage A complete — Backend reconstruction**

- A1 **COMPLETED** Switch to devV2 branch.
- A2 **COMPLETED** Organize database files and capture V1 baseline.
- A3 **COMPLETED** Create development Supabase project.
- A4 **COMPLETED** Redirect Codex MCP to development.
- A5 **COMPLETED WITH EXCEPTION** Reconstruct and verify V1 database.
- A6 **COMPLETED** Configure supporting services.
- A7 **COMPLETED** Synthetic dataset applied and first administrator bootstrapped.

**Stage B complete — Development environment**

- B1 **COMPLETED** Separate Flutter environment files.
- B2 **COMPLETED** Configure VS Code development launch.
- B3 **COMPLETED** Implement environment protection.
- B4 **COMPLETED** Verify V1 against development.
- B5 **COMPLETED** Configure development R2.
- B6 **COMPLETED** Development foundation checkpoint.

**Stage C — V2 development**

- C1 **NEXT** Implement notifications.
- C2 **PENDING** Implement media support.
- C3 **PENDING** Implement server-triggered updates.
- C4 **PENDING** Implement session validation and security hardening.


## A5 exception and A6 checkpoint

A5 preserved the preinstalled public.rls_auto_enable() and its ACL by omitting only that function block during execution. The existing ensure_rls trigger matched. The development helper adds pg_temp to search_path, uses cmd.object_identity and rethrows errors after logging. Baseline file unchanged. Do not replay on this populated schema.

The developer accepted the A5 exception. During later security testing, create an ordinary test table in public without explicit RLS inside a development-only transaction, check pg_class.relrowsecurity, and roll back.

A6 verified devV2 and MCP project zterorjmvxodsebfmygh. The developer supplied the deployed provision-user index.ts and confirmed production Verify JWT is ON. The function imports its dependencies directly from JSR. Removed the hardcoded production invite redirect so Auth uses the current project's Site URL. Provisioning and authorization logic are unchanged. No custom function secrets are referenced.

The developer configured development email authentication, disabled public signup and anonymous sign-ins, set Site URL and allowed redirect to http://localhost:62446, and retained default templates and sessions. Dedicated development Gmail SMTP is configured separately from production. Verify invite and recovery email delivery during B4.

Deployed provision-user version 1 to development zterorjmvxodsebfmygh. MCP confirmed ACTIVE and Verify JWT ON. The developer confirmed the current signing key is asymmetric. No custom function secrets required. B4 must verify end-to-end provisioning (invitation and initial password setup) and password recovery with controlled development accounts.

Keep notification schema and RPC intact. Development notification automation is deferred. R2 belongs to B5. A7 remains pending instruction.

## A7 development fixtures and accounts

dev_seed.sql was applied to zterorjmvxodsebfmygh. It creates the draft selection, two rounds and six sites with trigger-created checklists and matching derived statuses. Stable IDs preserve existing fixtures on rerun while the selection is draft. No media or fabricated audit entries. The seed is account independent.

The developer confirmed the first administrator was created through development Supabase Auth and the corresponding administrator profile was inserted successfully. The six synthetic sites, two rounds, six checklists and draft installation selection are initialized.

The developer configured a dedicated Gmail account and App Password for development SMTP. Production uses a separate SMTP account. The developer reported B4 acceptance passed.

During B4, provision one site manager and one client through the existing application using provision-user. Verify invitations, initial password setup, password recovery, manager assignment and role-specific behavior. The administrator, site manager and client are the three approved test accounts.

Stage A is complete.

## B1–B3 environment separation

The nested Flutter project now has ignored env.dev.json and env.prod.json files. The development file uses the supplied publishable key. The production file preserves the existing production URL and publishable key from env.json, which remains in place and ignored. No environment JSON files are tracked.

Open the Git root in VS Code. The first launch profile, WILBI - Development, launches Chrome on localhost:62446 with env.dev.json from the nested project. The root .gitignore and .vscode/launch.json contain the ignore rules and launch configuration.

lib/main.dart validates APP_ENV, verifies the corresponding HTTPS project URL, and checks the publishable key format before Supabase initialization. Errors show field names only. Development displays a DEV banner without changing page layout. test/app_configuration_test.dart covers validation and missing configuration startup.

Local cloudflare-build.sh now requires and passes APP_ENV. At V2 release set APP_ENV=production in the live Cloudflare Pages production build environment and retain the production URL and publishable key. Deploy the updated script with the V2 revision. The live configuration has not changed.

Verified on devV2 with MCP scoped to development. Git ignore checks, launch JSON checks, focused Dart analysis, and ten validator cases passed. All three focused Flutter tests passed, including the missing configuration error screen. The Chrome F5 launch settings were checked statically. The developer subsequently confirmed B1–B4 acceptance and that V1 is operational against the isolated development backend.


## B4 acceptance and B5 storage

The developer confirmed B1–B4 are complete, the acceptance tests passed, and V1 works against development Supabase project zterorjmvxodsebfmygh.

The developer configured wilbi-media-dev with Standard storage and public access disabled. Its API credentials have Object Read & Write access scoped to that bucket. CORS allows http://localhost:62446 with GET, PUT and HEAD. Development Supabase has R2_ACCOUNT_ID, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY and R2_BUCKET_NAME configured as Edge Function secrets.

Media objects will stay in private Cloudflare R2 storage. Supabase Edge Functions will authorize requests and generate short-lived presigned URLs for Flutter uploads and retrieval. Supabase PostgreSQL will store media metadata. Permanent R2 credentials stay on the backend. The backend must verify the uploaded object before registering its metadata.

R2 connectivity and end-to-end upload verification are pending C2 tests. C1 is the next implementation task.
