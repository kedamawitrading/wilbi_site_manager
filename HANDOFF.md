# WILBI checkpoint • 2026-12-29

Read AGENTS.md first. V1 tracks installation work across sites. It is live on Cloudflare Pages (wilbi-site-manager.pages.dev) and in active use. V2 has a tight operational deadline with no confirmed date in this brief.

## Git and isolation

devV2 at 9ee28385789db05bb1f4fb352dd3bd7fd677d6b8 tracks origin/devV2. The initial tree was clean. Uncommitted additions are these two root documents and the Flutter project's docs/v1_schema_gaps.md, supabase/baseline/v1_schema.sql, supabase/dev_seed.sql, supabase/releases/v2_release.sql and supabase/functions/provision-user/.gitkeep.
Develop directly on devV2, created from dev. No V2 feature branches. dev handles stable integration and V1 maintenance. Optional emergency branches start from dev and follow hotfix/* → dev → main. Bring relevant patches into devV2 and reconcile database fixes with development and v2_release.sql. Release via devV2 → dev → main, then resume direct development on dev. Branch switches and Git changes require explicit instructions. Push tested units to personal origin only on instruction. Synchronize company manually. Its main deploys production after backend approval. Preview alone does not isolate the database.

Relative paths below start in wilbi_site_manager/. Production ciigveiceamreqrvngvm matched local env.json, MCP configuration and live URL. MCP used supabase_read_only_user with transaction_read_only on. MCP now targets development zterorjmvxodsebfmygh with write access as postgres. The developer configured the private development R2 bucket. Authenticated media operations passed developer acceptance. lib/main.dart and cloudflare-build.sh use compile-time Supabase settings. Local env.dev.json and the default VS Code development launch are configured. Environment variants are ignored. Never use the existing production configuration for development.

## V1 and A2

Flutter web uses Supabase Auth, PostgreSQL RLS, RPCs and provision-user. V1 shipped role dashboards, account activation and password recovery, site CRUD and soft deletion, manager assignment, filtering, maps, installation rounds, checklist status, feedback, responsive dialogs and themes. Earlier deployment smoke checks were user-reported. Keep the latest refresh result and validate stale manager and round dropdown options.

See lib/services/ and lib/features/sites/sites_dashboard.dart. Auth users own profiles via cascading deletion. enforce_admin_limit serializes the two-admin limit. admin_create_profile, admin_update_profile and complete_initial_password_setup support account lifecycle. Sites reference profiles and installation_rounds. Only clients edit draft selections. Confirmation locks installation_selection until approval of a selection_unlock_requests entry. Preserve transaction locks and audit_logs. Assigned managers use update_site_checklist for status. Each site needs a site_installation_checklists row because the reader calls single(). site_media references sites and uploader profiles.

The catalog baseline includes private wilbi_alerts configuration structure and wilbi_round_alerts. See docs/v1_schema_gaps.md for ACL concerns, exact scope, external administrator email configuration and missing provision-user source. The release file has a header only. A2 organization and capture accepted. Baseline frozen. A5 replayed in dependency order on development. Catalog definitions and effective grants matched except for the platform helper definition described below. Defer native dump unless a material gap emerges.
High priority before production release (C4): verify and remediate elevated grants including anon TRUNCATE. Production privilege changes require explicit approval. C2 SQL applied to development only.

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

- C1 **PENDING** Implement notifications.
- C2 **ACCEPTED** Implement media support.
- C3 **PENDING** Implement server-triggered updates.
- C4 **NEXT** Implement session validation and security hardening.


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

Approved order is C2 → C4 → C1 → C3. C4 awaits explicit implementation instructions.


## C2 development checkpoint

Foundation 89aff259417a3574d4bfd41210028f403d994f0e. The owner approved media first, followed by security, notifications and server-triggered updates. C2 supersedes earlier media proposals.

- supabase/releases/v2_release.sql contains the C2 section applied to development zterorjmvxodsebfmygh. It narrows site_media reads and removes API role TRUNCATE, REFERENCES, TRIGGER and MAINTAIN privileges for anon and authenticated on that table. The service-only media_operation RPC locks the active actor profile then site. media_uploads holds 15-minute authorizations without reserving slots. Expired tickets are pruned on later starts for that site.
- Completion uses the existing checklist RPC and a trigger on the resulting site status transition. Incomplete saves stay independent of images. New completions require 3 verified registered photographs. Existing completed sites retain status and can receive images. Any completed site with 3 or fewer images blocks further deletion. The existing shared site lock serializes competing changes. Pending deletions immediately stop counting toward completion and occupy capacity until finalized.
- supabase/functions/site-media/index.ts deployed to development as site-media v3 with Verify JWT on. Administrators can view, upload and delete. Managers can view and upload on currently assigned sites only. Clients can view accessible sites. All require active profiles. The function verifies identity and uses server-side object keys. R2 stays private. PUT URLs expire in 180 seconds and GET URLs in 90 seconds. Previously issued reads can persist until expiry or object removal.
- A site has 5 image slots shared across uploaders, 10 MiB per compressed upload and 50 MiB total. Browser PUT does not impose a reliable pre-transfer byte ceiling. The server checks declared size, R2 length, bounded bytes and JPEG decode before writing those exact bytes to a unique private final key. The browser can only write temporary keys. Finalization consumes the upload ticket once. A retry resolves the same registered ID. Admin deletion marks the row first, removes the object and then audits and removes the row. Retry pending deletion from the admin gallery after interruption.
- Configure lifecycle expiration only for temporary/ objects after one day. Never apply this to images/. On an ambiguous final write or database timeout, compare old candidate keys to site_media.storage_key including pending deletions after operations settle before removing confirmed orphans. Automatic cleanup of these ambiguous candidates is pending. Storage keys and permanent credentials stay server-side in the media workflow.
- Flutter changes cover pubspec.yaml (web), sites_dashboard.dart and widgets/site_details_view.dart, site_checklist_panel.dart, site_photos.dart, media_browser.dart and media_stub.dart. Browser selection/camera, editable previews, sequential progress, retries and gallery share one dialog. Source limits are 32 MiB, 48 MP and 12000 pixels per side. Dimensions are checked after browser decode. Canvas outputs JPEG at quality 0.83 up to 1920 pixels. Other Flutter targets have a stub. The user checks the three perspectives (front and back, front, assembly). No automatic subject verification.
- Save opens confirmation only when editing into completion. Existing images can be confirmed alone. Failed selections can be reviewed, removed or retried. Previously successful registrations persist through cancellation or checklist failure. AppFeedback handles toasts including the exact minimum message. AppAlert handles interactive decisions and checklist retry.
- Development rollback tests passed for site assignment, removal of assignment, inactive and client restrictions, manager deletion rejection, grants, size and ticket expiry, incomplete saves, 0–2 image rejection, 3–5 completion, repeated registration, overlapping tickets at capacity, deletion minimum, repeated removal, slot recovery and stale registration. Tests used synthetic metadata inside a rolled-back transaction. They did not transfer real objects or simulate simultaneous network requests. The development Flutter web debug build succeeded. Dart analysis of sites found only the three existing informational lints.
- Production requires separate private storage, secrets, CORS and the temporary lifecycle rule. Rehearse SQL and coordinate function and frontend activation. The status trigger takes effect at SQL commit. Older V1 sessions can save partial progress but new completion below three will fail until users refresh into the media-capable build. Communicate this interval and verify V1 compatibility before release.

## C2 accepted — 2026-12-30

The developer confirmed live administrator single and multiple uploads, selection and preview, full-screen viewing, deletion, checklist confirmation, rejection below three images, successful completion with sufficient evidence and enforcement of the five-image cap. Assigned site manager upload and completion passed, as did manager deletion and assignment restrictions, client read-only access and hiding unauthorized controls. The mandatory minimum remains three registered images.

R2 returned HTTP 403 SignatureDoesNotMatch on direct signed requests. The developer corrected the development R2 credentials and confirmed live operations. This checkpoint retains the accepted site-media v3 development-only administrator probe on transfer failure. Retire it before release. media_browser.dart and media_failure.dart provide sanitized diagnostics through site_photos.dart and AppAlert. test/media_failure_test.dart covers response filtering and transport classification.

## C4 outstanding verification

C4 has not started. Earlier rollback checks and browser acceptance cover only part of the security matrix. Verify direct API and RPC authorization independently of UI controls, including administrator-only registered deletion, assigned and unassigned managers, client read-only access, inactive accounts and mid-session changes in role or assignment. Test stale responses, signed URL expiry, object substitution and overwrite protection. Exercise actual concurrent upload, deletion and completion requests, interrupted finalization and deletion recovery, upload authorization expiry, temporary lifecycle cleanup and orphan reconciliation. Review elevated database grants including anon TRUNCATE and verify automatic RLS enablement. These checks remain open.
