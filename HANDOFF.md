# WILBI checkpoint • 2026-12-31

Read AGENTS.md first. V1 tracks installation work across sites. It is live on Cloudflare Pages (wilbi-site-manager.pages.dev) and in active use. V2 has a tight operational deadline with no confirmed date in this brief.

## Git and isolation

Accepted C2 checkpoint da510c708f7ec5a58b4f2e5183a2a279d095175c on devV2 tracks origin/devV2. C4 is functionally accepted and committed on devV2.
Develop directly on devV2, created from dev. No V2 feature branches. dev handles stable integration and V1 maintenance. Optional emergency branches start from dev and follow hotfix/* → dev → main. Bring relevant patches into devV2 and reconcile database fixes with development and v2_release.sql. Release via devV2 → dev → main, then resume direct development on dev. Branch switches and Git changes require explicit instructions. Push tested units to personal origin only on instruction. Synchronize company manually. Its main deploys production after backend approval. Preview alone does not isolate the database.

Relative paths below start in wilbi_site_manager/. Production ciigveiceamreqrvngvm matched local env.json, MCP configuration and live URL. MCP used supabase_read_only_user with transaction_read_only on. MCP now targets development zterorjmvxodsebfmygh with write access as postgres. The developer configured the private development R2 bucket. Authenticated media operations passed developer acceptance. lib/main.dart and cloudflare-build.sh use compile-time Supabase settings. Local env.dev.json and the default VS Code development launch are configured. Environment variants are ignored. Never use the existing production configuration for development.

## V1 and A2

Flutter web uses Supabase Auth, PostgreSQL RLS, RPCs and provision-user. V1 shipped role dashboards, account activation and password recovery, site CRUD and soft deletion, manager assignment, filtering, maps, installation rounds, checklist status, feedback, responsive dialogs and themes. Earlier deployment smoke checks were user-reported. Keep the latest refresh result and validate stale manager and round dropdown options.

See lib/services/ and lib/features/sites/sites_dashboard.dart. Auth users own profiles via cascading deletion. enforce_admin_limit serializes the two-admin limit. admin_create_profile, admin_update_profile and complete_initial_password_setup support account lifecycle. Sites reference profiles and installation_rounds. Only clients edit draft selections. Confirmation locks installation_selection until approval of a selection_unlock_requests entry. Preserve transaction locks and audit_logs. Assigned managers use update_site_checklist for status. Each site needs a site_installation_checklists row because the reader calls single(). site_media references sites and uploader profiles.

The catalog baseline includes private wilbi_alerts configuration structure and wilbi_round_alerts. See docs/v1_schema_gaps.md for ACL concerns, exact scope, external administrator email configuration and missing provision-user source. The release file contains C2 and C4 SQL. A2 organization and capture accepted. Baseline frozen. A5 replayed in dependency order on development. Catalog definitions and effective grants matched except for the platform helper definition described below. Defer native dump unless a material gap emerges.
High priority before production release (C4): verify and remediate elevated grants including anon TRUNCATE. Production privilege changes require explicit approval. C2 SQL applied to development only.

## Priorities

1. Role-specific action badges. Email consent and preferences are deferred.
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

- C1 **ACCEPTED** Role-specific dashboard badges.
- C2 **COMPLETE** Implement media support.
- C3 **ACCEPTED** Private Realtime invalidation.
- C4 **FUNCTIONALLY ACCEPTED AND COMMITTED** Implement session validation and security hardening.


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

Approved order is C2 → C4 → C1 → C3. C1 is accepted and synchronized. All 17 development milestones are accepted. Feature development is frozen. Pre-release security and reliability verification is pending.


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

R2 returned HTTP 403 SignatureDoesNotMatch on direct signed requests. The developer corrected the development R2 credentials and confirmed live operations. C4 retired the temporary administrator diagnostic after remediation. media_browser.dart and media_failure.dart provide sanitized diagnostics through site_photos.dart and AppAlert. test/media_failure_test.dart covers response filtering and transport classification.

## C4 security and sessions — accepted

Only the new C4 sections of supabase/releases/v2_release.sql were applied to zterorjmvxodsebfmygh. The frozen baseline is intact.

- Development catalog review found anonymous and authenticated TRUNCATE, REFERENCES, TRIGGER and MAINTAIN on profiles and audit_logs. RLS does not cover TRUNCATE or REFERENCES. No app operation exposes arbitrary SQL or requires those grants. Removed them and their postgres public-table defaults for these two roles. Removed those four privileges from service_role on profiles, audit_logs, site_media and site_installation_checklists. Retained media_operation execution for service_role and managed role defaults. Revoked PUBLIC execution on two application trigger functions. The platform RLS helper stays intact. Application definer functions use empty search paths. Private notification configuration is owner-only with no API schema access. The token-gated notification RPC retains its existing anonymous execute grant.
- app_session_valid checks the authenticated subject and session_id against auth.sessions including not_after. app_session_state returns the caller's current profile status and manager assignment IDs. Role helpers require active setup-complete profiles. Own active profile remains readable during setup. complete_initial_password_setup now checks password presence inside PostgreSQL. This establishes presence only and cannot prove a fresh password change for an account that already had a password. Test real invitation and recovery flows before release.
- The V1 checklist manager comparison could yield NULL on unassigned sites. It now fails closed. V1 basic site and checklist visibility stays intact. Assignment controls manager edits and media. The three-photo minimum remains mandatory on completion transitions.
- Development site-media v9 and provision-user v8 are ACTIVE with JWT checks enabled. The media function checks current caller authorization before each privileged operation and the service RPC also checks setup status. Removed the temporary R2 probe and raw provisioning error details. Signed URLs can remain usable until expiry or deletion. Supabase sign-out can remove the server session while an issued JWT remains cryptographically valid until expiry. Actual live revocation timing awaits acceptance.
- Flutter AuthGate owns the auth subscription. Validation runs on startup, auth changes, foreground, browser online, reported access failures and once a minute in the foreground, including after C3. Requests serialize and coalesce with identity and stale-result checks. A token rejection allows a bounded refresh. Transient validation failures clear protected widgets and offer Retry while retaining Auth. Confirmed loss of access triggers local sign-out. Role or assignment changes dismiss protected dialogs and rebuild the dashboard to clear stale data. main.dart registers the route observer. Auth, dashboard, media, user management and selection dialogs use sanitized feedback and validation signals.
- Automated checks passed for configuration, media diagnostics, rejection signals and guarded route dismissal (six Flutter tests). Dart analysis returned three pre-existing informational lints. Unauthenticated empty HTTP requests to both Edge Functions returned 401.
- Development rollback tests exercised new-table automatic RLS, API privilege checks, direct write and service RPC denial, rejected anonymous alert access, simulated invalid session, setup gating, inactive access, admin self-protection and two-admin cap, administrator selection restrictions, manager assignment and checklist authorization, media role and assignment changes, site substitution, ticket expiry, limits, duplicate registration, pending deletion, audit and stale registration. Tests used synthetic data and transaction-local identities. All fixture changes rolled back. No existing tables were truncated.

### Developer acceptance

All 23 manual C4 checks passed. The developer confirmed deactivation during active use, protected screen dismissal, blocked access, reactivation and sign-in, assignment removal, role changes, permission updates and restoration, temporary network failure with retry, recovery without forced logout, sign-out and subsequent sign-in. Password recovery and initial setup passed. The assigned manager uploaded images, full-screen viewing worked and an administrator deleted media. Checklist completion succeeded with sufficient evidence and failed below the mandatory three-image minimum. Clients confirmed selection and requested an unlock. An administrator reviewed and approved it.

Checkpoint review confirmed the changed profile returned to its original role and activity. The removed assignment was restored to the same manager. Development has two valid assignments and four active profiles (one administrator, one manager and two clients). The accepted C4 SQL is in v2_release.sql and the baseline is unchanged. Both deployed development functions match local source with JWT checks enabled and the temporary probe removed.

## C1 fast-track implementation — 2026-12-30

Based on accepted C4 commit 5cf3c4ea3202b123b77fe6d1202d73ec9bbd60b7 on devV2. Verified env.dev.json targets zterorjmvxodsebfmygh. Flutter-only changes. No backend operations, SQL, Google Apps Script email contract changes, polling or Realtime.

SitesDashboard owns the data. loadSites refreshes sites and calls refreshSelectionActions. Request versions discard late results. Review and confirmation callbacks refresh selection actions and existing dialog-close reloads remain. Checklist saves update the local list and invalidate older reads. AuthGate still replaces the dashboard on role or assignment changes. C3 reuses these paths for remote changes.

Verification — 11 focused Flutter tests passed, including five new badge and filter tests. Dart analysis reported the three existing informational lints. Git diff checks passed. The developer explicitly confirmed all 19 manual C1 acceptance checks passed.

Accepted development flows on compact and desktop layouts

- Administrator — Refresh after a client unlock request. Check the count, open and dismiss review, then approve or reject and verify the count disappears at zero.
- Manager — Verify the count ignores current filters and excludes completed, unassigned and other managers' sites. Tap to filter to own pending and in-progress sites. Verify checklist completion reduces the count and Filter & sort can reset the list.
- Client — With sites and an active round, open a draft and save without confirming. Verify the dot persists. Confirm, request unlock and verify no dot during review or after rejection. Refresh after approval to see it again.
- Repeat refresh during saves and verify the latest result. Change assignment or role, deactivate and sign out to verify C4 clears restricted actions.

## C3 accepted — 2026-12-31

C1 was accepted after all 19 developer checks, committed as 603b14d07d9982403969ab3313fad06a2e4d8e63 and pushed only to origin/devV2. Local HEAD, tracking ref and live remote matched and the tree was clean before C3. The developer confirmed all 12 C3 manual checks passed, including authenticated cross-session Realtime delivery without manual browser refresh.

Verified local dev configuration and live MCP target zterorjmvxodsebfmygh. The supabase_realtime publication had no member tables. Managed realtime.messages had RLS enabled and no policies. Rehearsed the appended C3 section of supabase/releases/v2_release.sql in a rollback, then applied only that section to development. Confirmed seven triggers, three policies and no authenticated EXECUTE on public.wilbi_invalidate(). Publication membership, V1 baseline, app grants, Edge Functions and the administrator email contract are unchanged.

- Private Broadcast uses wilbi:<authenticated user UUID>. An active C4 session can join only its own topic. Client broadcast writes are denied. Triggers send a category with no application records, identifiers or URLs in the payload. Realtime adds a message ID. Site, checklist, round and selection statements signal active setup-complete profiles, including managers losing assignments. Unlock signals target admins and the requesting client. Media signals target admins, clients and the assigned manager, including removal via OLD. Profile changes signal the affected identity even after deactivation and notify active admins. Fan-out scales with eligible profiles. No delivery guarantee. Confirm private Broadcast and managed message partitions during release rehearsal.
- SitesDashboard owns one DashboardUpdates channel per C4 dashboard lifetime. It batches change categories over 300 ms. Join and rejoin invalidate all categories. The SDK handles reconnects, with retry for closed or stalled channels. Existing reads supply site details, derived badges, selection status and admin counts. Open dialogs listen only to relevant categories. Dirty checklist and selection changes defer reload until saved or reverted. Gallery operations defer remote reads while busy. No automatic conflict merge. Deleted sites and access loss can dismiss protected routes.
- AuthGate still handles foreground, browser online, auth events and 60-second foreground validation. Profile and manager site signals request validation through the C4 path. Role or assignment changes replace the dashboard. The existing C2 gallery refresh remains. No new application polling. Missed non-auth changes may require a successful rejoin or manual refresh.

Verification

- All 16 focused Flutter tests passed, including five C3 tests with simulated channel events, retries, identity changes, disposal, bursts, trailing refreshes and dirty checklist and selection edits. Dart analysis found two existing informational lints. The Flutter web debug build using env.dev.json and its Wasm dry run passed. Git whitespace checks passed.
- Development WebSocket smoke test joined a disposable public topic and received an error on an anonymous private join. Transactional SQL checks passed for all eight categories, private payloads, manager media routing across deletion and assignment removal, deactivation signals, own-topic access with simulated claims, cross-topic and inactive denial and blocked client sends. Test changes rolled back. The developer subsequently verified authenticated delivery across browser sessions.

Passed on development (12/12) — checklist synchronization, completion and manager badge, assignment changes, selection confirmation, unlock requests, approval, rejection, media updates, dirty edits, authorization changes, reconnect recovery and subscription lifecycle.

1. Keep two independent signed-in sessions visible. Check for a successful private join and incoming Broadcast frames before the corresponding authorized reads. Do not reload the page.
2. Use administrator and manager sessions. Change assignment and checklist progress, verify status, manager badge and open details. Remove assignment with a gallery open and verify dismissal.
3. Upload and delete registered media across authorized sessions. Verify gallery updates and removal of an expanded deleted image before the 60-second gallery refresh.
4. Use client and administrator sessions. Save and confirm selection, request unlock, approve or reject and check the open review, lock and badges. Only approval reopens the draft.
5. Preserve unsaved checklist and selection edits during another session's changes. Revert or save and verify the deferred read. Exercise rapid consecutive changes.
6. Change role or deactivate a test account. Verify validation and protected dismissal. Repeat with Realtime blocked to distinguish the 60-second foreground fallback. Restore test access.
7. Interrupt and restore connectivity, verify missed changes after rejoin, then sign out and in repeatedly. Check one active channel, no stale data or duplicate refresh loop and working manual refresh.

## Release engineering — 2026-12-31

C3 checkpoint 5729d4aa29b6b0c82ab7e116f5f6f64a6a24013f is synchronized with origin/devV2 at closure. All 17 development milestones were accepted. Features frozen. The owner approved reduced verification for rehearsal readiness. Production gates remain in force. No rehearsal or production work authorized.

### Database results on zterorjmvxodsebfmygh

- R4 — Database correction passed. Before correction an authenticated synthetic client with an existing password regained access through complete_initial_password_setup without changing its password. Appended only the R4 section to supabase/releases/v2_release.sql and applied it to development. No Flutter changes. A server-only RLS table stores just the profile ID after Auth changes encrypted_password to a nonempty value for an active setup-required profile. Explicitly setting the requirement again clears prior evidence. The RPC retains C4 session, ownership and activity checks and consumes the receipt under the profile lock. No application role has receipt access. Both triggers enabled. No secrets stored in receipts.
- R4 regression — A transaction savepoint isolated the synthetic client, session and credential changes. Existing, unchanged, absent and rearmed-with-old-evidence cases were rejected. Simulated initial password establishment and replacement succeeded through the authenticated RPC, consumed evidence and restored access. A normal recovery-style update left setup-complete access intact. Fixture changes rolled back before the correction committed. Subsequent manual Auth acceptance passed, including invitation and recovery.
- R1 — PASS at database level. Retained the overlapping authorization and final-slot evidence (backend pairs 138340/138342 and 138345/138347). The fifth registration succeeded and the competing one failed capacity. With four completed-site images, concurrent deletes 140749/140750 overlapped for about 17 seconds. One succeeded and one failed minimum_images. At three images completion won 140775/140776, blocking deletion. In reverse order 140783/140784 marked one image pending and completion failed minimum_images. Both pairs overlapped for over 16 seconds. These were independent database transactions using a held site lock and synthetic registrations.
- R2/R3 — Database portions passed. Retrying a successful registration with a different candidate returned the original key and one audit entry. A committed deletion marker survived interruption, retried with the same key and finalized twice with one deletion audit. Stale registration and a genuinely expired 103-byte ticket were rejected. The next authorization removed the expired ticket. No slot is reserved by a ticket. No actual R2 transfer or uncertain storage write was simulated.
- R5 — Transaction-local session claims against an active, then elapsed not_after, then removed auth.sessions row passed. The state RPC returned expired, protected role access failed and site RLS returned no rows on expiration. Rolled back. Retain C4/C3 acceptance for deactivation, roles, assignment, route clearing and reconnect. Genuine JWT expiry and refresh-token revocation remain external.
- Atomic cleanup — Confirmed identity and initial state of the isolated 7c83f8b4 fixture. Final cleanup verified registration ownership, completed metadata removal through the media RPC and removed only its checklist and site. Zero fixture sites, checklists, images, tickets or setup receipts remain. Preserved six registration, six deletion and four checklist audit events. Other sites, checklists, profiles, media and ticket snapshots matched. No R2 access or deletion.
- Regression baseline — 16 Flutter tests and development web build previously passed, with two existing analysis infos. See the readiness checks below for the subsequent focused run. Git diff checks passed and the V1 baseline remains unchanged. R4 is uncommitted. Rehearsal must later confirm Auth trigger privileges and compatibility before production.

### Owner-approved reduced verification scope

- R1 PASS for database concurrency using the evidence above.
- R2.1–R2.3 PASS, 8/8 developer checks. Reusing the original temporary PUT succeeded without changing registered evidence. Actual GET and PUT expiry and fresh authorized retrieval passed.
- R4 PASS, 34/34 developer checks covering invitation, initial setup, recovery, mandatory setup reassertion with an established password and normal authentication regression.

### Deferred until after release — residual risks accepted by owner

These live checks remain open. Use controlled development accounts and disposable media. Keep only redacted timings, status codes, counts and outcomes.

1. R2.4 — Replay duplicate and stale finalization end to end. Database regression passed. Live retries could still produce inconsistent responses or extra objects.
2. R3 — Interrupt finalization and deletion separately at confirmed storage boundaries. A lost browser response alone is inconclusive. Retry and verify one registration at most, one deletion and one freed slot. Interrupted writes can leave orphans and pending deletions can occupy slots. Pause transfers, wait 15 minutes after last ticket issuance and compare known permanent candidates twice against all database references including pending deletions. Include a registered control. Preserve ambiguous and referenced objects. No orphan removal without separate approval.
3. Lifecycle observation — Verify an abandoned temporary object expires after eligibility and a registered control survives. Temporary objects may accumulate if expiry fails.
4. R5 — Verify actual JWT expiry, valid refresh, revoked-session refresh denial, protected screen clearing and denial before old JWT expiry. Measure residual access including issued GETs. Database checks passed. Live timing and refresh behavior remain uncertain. Use isolated sessions, restore any authorized lifetime adjustment and discard credentials.

### Release readiness

Manual configuration check required. Verify one-day expiration exclusively for temporary/ in the private development R2 bucket, with no overlapping expiry affecting images/. No live lifecycle configuration access here. Verify separately during production preparation.

R3 review found no critical defect. Finalization uses unique permanent candidates and returns existing registrations on retry. Unknown commit outcomes require manual reconciliation. Administrators can retry marked deletions. No storage cleanup performed.

READY FOR REHEARSAL under the approved scope. No critical blocker identified. On devV2 at 5729d4a, the uncommitted v2_release.sql includes the full R4 correction. Development catalog checks matched all 12 final function bodies, 10 enabled triggers, five policy expressions, protected table constraints and RLS, and selected effective grants. V1 baseline matches foundation 89aff25. All 16 focused Flutter tests passed. Flutter analysis reported only the two existing infos (braces and withOpacity). Git diff whitespace check passed. Tracked-file scan found no apparent credentials, environment files or sensitive diagnostics.

Await explicit authorization to freeze the candidate and rehearse the full upgrade on a fresh synthetic V1 reconstruction. Verify Auth trigger privileges, session claims and private Broadcast compatibility. Keep notification isolation and verify mail delivery at release. Coordinate SQL, functions and frontend activation. No rehearsal or production access took place.
