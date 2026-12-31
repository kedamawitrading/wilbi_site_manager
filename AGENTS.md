# WILBI project instructions

Read this file and HANDOFF.md first. The Git root contains the Flutter project in `wilbi_site_manager/`. SQL paths below are relative to that project.
Verify devV2 before development work. Stop and report a branch mismatch instead of switching automatically.
For production capture verify the live project reference and read-only configuration. Use only catalog metadata. Avoid counts, samples, stored secrets and application records.
Preserve dashboard state ownership, the dashboard and dialog context pattern, responsive layouts and role-specific visibility. Confirm new interactions or displayed fields with the developer. Keep the accepted baseline frozen except for documented extraction corrections.
Get explicit instructions before committing, pushing, merging or changing history.

### A. Project architecture

- WILBI is a Flutter-based Site Management System.
- Supabase provides PostgreSQL, Authentication, RPCs, RLS and Edge Functions.
- Cloudflare Pages hosts the production frontend.
- Cloudflare R2 will provide private media storage.
- V1 is already operational.
- V2 extends V1; it does not replace or redesign it unnecessarily.

### B. Official solo-developer Git workflow

- `devV2` is the active development branch.
- `main` is the stable production branch.
- Develop directly on `devV2`.
- Do not create V2 feature branches. devV2 was created from dev, the stable integration and V1 maintenance branch.
- For emergency V1 fixes use optional hotfix/* branches from dev, following hotfix/* → dev → main. Incorporate relevant patches into devV2 afterward. Reconcile database fixes with development and v2_release.sql to prevent conflicts or duplicate execution.
- Release via devV2 → dev → main. Resume direct development on dev after release.
- Obtain explicit instructions before switching branches or rebasing.
- No mandatory pull requests or peer approval procedures.
- Commit completed, tested units of functionality.
- `origin` is the personal development repository.
- `company` is the company repository and production deployment source.
- Routine development pushes go to `origin/devV2`.
- Synchronize the company repository when appropriate for release.
- Never push to `company/main` before the production backend is ready.
- Never force-push, rewrite history or perform destructive Git operations without explicit approval.
- Never autonomously merge or deploy to production.

### C. Environment isolation

Development and production must remain separate.

Development:

- Git branch: `devV2`.
- Separate Supabase development project.
- Synthetic records and controlled test accounts only.
- Separate private R2 development bucket.
- Flutter configuration: `env.dev.json`.
- Default VS Code launch environment.
- Visible development environment indicator.

Production:

- Git branch: `main`.
- Existing production Supabase project.
- Real operational records.
- Separate private R2 production bucket.
- Flutter production configuration and existing Cloudflare build configuration.
- Read-only Codex access when production inspection is necessary.

A Git branch does not determine the connected backend. Always verify the actual environment configuration before executing database operations.

Never fall back to production configuration when development configuration is missing or invalid.

### D. Database change management

We are deliberately avoiding formal migration tooling for V2.

Maintain three SQL files:

- `supabase/baseline/v1_schema.sql`
- `supabase/dev_seed.sql`
- `supabase/releases/v2_release.sql`

Every V2 database structural change must be recorded in `v2_release.sql` before execution.

During development, execute only the newly introduced SQL sections against the development database.

Before release, verify that the complete V2 release script can upgrade a fresh V1 reconstruction containing synthetic records.

Never replace the production database with the development database.

Never execute the V1 baseline or development seed against production.

Production upgrades must be manually approved and backward-compatible with V1 wherever possible.

### E. Security and privacy

- Preserve RLS, grants, RPC restrictions and existing business rules.
- Never weaken authorization to make development or testing easier.
- Enforce authorization on the backend, not merely through frontend visibility.
- Validate account activity, role and relevant site access for protected operations.
- Never retrieve production application records for development.
- Never copy production users or operational data into development.
- Never expose database passwords, service-role keys, R2 credentials, notification tokens or other secrets.
- Never commit secrets or environment configuration files.
- Store backend credentials in appropriate backend secret management facilities.
- Keep media storage private.
- Use short-lived authorized media access URLs.
- Verify media uploads before registering them in the database.

### F. Engineering principles

- Functionality and reliability take priority over visual refinement during deadline-driven releases.
- Preserve existing working functionality.
- Reuse existing components, services and architectural patterns.
- Preserve the existing latest-wins asynchronous refresh behavior.
- Avoid unnecessary abstractions, dependencies and refactoring.
- Do not introduce unrelated architectural changes.
- Do not invent database definitions, business rules or project requirements.
- Report material blockers and uncertainties immediately.
- Make reasonable implementation decisions within approved scope.
- Seek explicit approval for consequential architectural, security or production changes.
- Do not repeatedly inspect already verified objects without a concrete reason.

### G. Production release policy

The required production release sequence is:

1. Complete and test development.
2. Freeze the tested release candidate.
3. Rehearse the complete V2 SQL upgrade against a fresh V1 development reconstruction.
4. Confirm production recovery options.
5. Prepare production infrastructure and backend secrets.
6. Apply the reviewed V2 release SQL to production with explicit approval.
7. Deploy compatible production Edge Functions.
8. Verify that V1 remains operational.
9. Merge the tested devV2 revision into dev, then dev into main with explicit approval.
10. Push the approved release to the personal repository and then the company repository.
11. Verify the live Cloudflare deployment.

Frontend rollback does not automatically roll back database or Edge Function changes.

Never sacrifice production stability to meet a deadline.

### H. Context continuity

At the beginning of a new conversation, read AGENTS.md and HANDOFF.md before performing project work.

AGENTS.md contains permanent project rules.

HANDOFF.md contains the current implementation state, completed work, outstanding tasks, blockers and next actions.

Update HANDOFF.md after completing a significant task, changing an architectural decision or reaching a development checkpoint.

Do not allow HANDOFF.md to become an unstructured conversation transcript.

Never include credentials or secret values in either file.
