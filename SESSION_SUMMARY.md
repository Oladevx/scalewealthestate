# ScaleWealth Estate — Session Summary

Project root: `C:\Users\Admin\Desktop\scalewealthestate`
Last updated: 2026-08-16

## What this project is
ScaleWealth Estate (formerly "PPN"/"Nissie") — a real-estate sales & commission management system
(Flutter app + Supabase backend + Firebase hosting + GitHub Actions CI/CD).

## Completed work

### 1. Rebrand & project move
- App/package renamed `ppn` → `scalewealthestate`; all `package:ppn/` imports updated
- Folder moved to `Desktop\scalewealthestate`
- Fresh clean git history on `main`, pushed to private repo `pastrola1-cmd/scalewealthestate`
- Android IDs kept as `com.scalewealthestate.ppn`

### 2. Security & audit pass
- Hardcoded Paystack secret key + Supabase `service_role` key removed from all JS/Dart files
- `env.txt` is gitignored and untracked; `ENV_TXT` + `FIREBASE_TOKEN` secrets set on GitHub
- Companies data-leak fixed: RLS patch `supabase/fix_companies_rls.sql` (was run successfully) —
  dropped `companies_public_select`, revoked sensitive-column SELECT from anon, created `companies_public_view`
- ~20 audit fixes: mounted-state checks, `withOpacity` → `withValues`,
  `activeColor` → `activeThumbColor`, typo `scalewealthestte` → `scalewealthestate` (4 files),
  portrait lock mobile-only, `print` → `debugPrint`
- Paystack edge function written at `supabase/functions/paystack/index.ts` — **NOT yet deployed**

### 3. CI/CD pipeline (GitHub Actions)
- `deploy.yml`: analyze + tests → deploy web to Firebase Hosting → build release APK
- Fixed "env.txt missing during asset bundling" in CI (recreate step added to both build jobs)

### 4. Login bug — "login page just reloads after signup"
Symptom: after signing up, entering credentials reloads the login page instead of entering the dashboard.

Root causes (verified live against the project):
1. Old accounts (created while the DB was briefly broken — missing `companies` table)
   have **no profile row**. The DB trigger `handle_new_user` only fires on new signups,
   so old accounts never got profiles.
2. The app's fallback path (auto-create the missing profile on login) was **blocked by RLS**:
   a `profiles_insert` policy never existed on `public.profiles` (checked all ~30 SQL files).
   Inserts return `42501 new row violates row-level security policy`.
3. If `supabase/fix_profiles_rls_recursion.sql` is ever re-run, it DROPS ALL policies on
   `profiles` and recreates only select/update — silently wiping `profiles_insert`.
   A warning guard now sits at the top of that file.

Fix shipped (in repo):
- `supabase/fix_login_profiles.sql` — trigger function + `on_auth_user_created` trigger
  + the missing insert policy
- `android/app/build.gradle.kts` — enabled core library desugaring
  (`isCoreLibraryDesugaringEnabled = true` + `desugar_jdk_libs:2.1.4`)
  required by `flutter_local_notifications` v18 (was failing `checkReleaseAarMetadata`)

Verification performed (live API tests against `wzotqxrmewmgqetpahrm.supabase.co`):
- Health check OK; signup returns instant session (email confirmation OFF)
- **New signups work end-to-end**: profile row auto-created with correct role,
  `status = approved`, company attached (HTTP 200) — proven, not assumed
- The insert policy is **still absent** as of the latest probe (`42501`)
- CI fully green on latest commits (`c5e8c39`, `f2845a5`): analyze 0 issues,
  tests 70/70, web deploy OK, APK build OK
- Fresh APK artifact downloaded to `build\apk_ci\app-release.apk` (~23.9 MB)

## Current state
- Web: LIVE at https://scalewealthestate.web.app (current build)
- CI/CD: all jobs green
- New signups: working (server-verified)
- Old accounts: one DB statement away from self-healing

## ONE REMAINING ACTION (user side, ~30 seconds)
In Supabase Dashboard → SQL Editor (project `wzotqxrmewmgqetpahrm`), run:

```sql
CREATE POLICY profiles_insert ON public.profiles
  FOR INSERT TO authenticated
  WITH CHECK (id = auth.uid());
```

Effect: the app's fallback insert succeeds → old accounts self-heal on next login.
After running it, ping the assistant → it re-probes live and confirms the flip.

Optional self-check query:
```sql
SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='profiles';
```

## 2026-08-17 — NEW BUG FOUND & DIAGNOSED: signup 500 for Free/Starter plans
Symptom reported: new user registers → doesn't get in; signing in with the same
details later fails.

Root cause (verified live with curl against `wzotqxrmewmgqetpahrm.supabase.co`):
- Signing up as Agency Admin with plan **"Free Agency Starter"** (`free`) or
  **"Starter Agency Plan"** (`starter`) → HTTP 500
  `23514 violates check constraint "companies_subscription_tier_check"`
- Live CHECK only allows `('basic','growth','enterprise')`; the app offers
  `free` and `starter` too (signup_screen.dart `_selectedSubscriptionTier`)
- The trigger `handle_new_user` inserts the company with the raw tier →
  constraint violation → transaction rolls back → **user is never created** →
  login with the same credentials fails ("Invalid login credentials")
- Plan `growth` (the default) works: HTTP 200, profile + company created (proven)
- Buyer signup works: HTTP 200, profile created with role/status (proven)

Fix shipped (in repo):
- `supabase/fix_subscription_tier_check.sql` — DROP + recreate the CHECK to
  allow `('free','basic','starter','growth','enterprise')`
- `add_subscriptions_migration.sql` + `consolidated_db_catchup.sql` updated
  with the same expanded CHECK (so fresh setups don't reintroduce it)

## ONE NEW ACTION NEEDED (user side, ~10 seconds)
In Supabase Dashboard → SQL Editor, run the contents of
`supabase/fix_subscription_tier_check.sql` (or just the two ALTER statements).
After that, Free/Starter agency signups succeed. Ping the assistant to re-verify.

## Housekeeping
Delete 9 test accounts created during verification (Dashboard → Authentication → Users):
`swetest-*` (5), `sweprobe-*` (2), `pathA-probe-*` (1), `probe-*` (1) — all `@example.com`.

## Still open / not yet done (no urgency)
- Deploy the Paystack edge function: `supabase functions deploy paystack` and set
  `PAYSTACK_SECRET_KEY` as a Supabase Edge Functions secret
- Rotate the historically-exposed Supabase `service_role` key and the old
  Paystack live secret (assume compromised — they were once committed)
- SmartSMS token (`SMARTSMS_TOKEN` in env.txt) is empty

## 2026-08-17 — NEW: Meta (Facebook/Instagram) Lead Ads integration
Webhook-based lead sourcing (commit `2fffa93`). Includes:
- `supabase/functions/meta-lead-webhook/index.ts` — Deno edge function:
  GET verification (per-company verify token), HMAC signature check, Graph
  API fetch of leadgen details, insert via `create_meta_lead` (dedup by phone)
- `supabase/add_meta_lead_ads.sql` — companies columns (`meta_*`), unique index
  on `meta_page_id`, anon column revokes, `create_meta_lead()` SECURITY DEFINER
  function (guards company ownership; allows server context)
- App: `MetaLeadsSettingsScreen` at `/admin/meta-leads` (sidebar → MARKETING),
  Company model/provider support, `SupabaseService.rpc<T>()` passthrough,
  "Test Pipeline" button inserting a sample lead

TO DEPLOY (user side):
1. Supabase SQL Editor: run `supabase/add_meta_lead_ads.sql`
2. `supabase functions deploy meta-lead-webhook`
3. (Optional global fallback) `supabase secrets set META_VERIFY_TOKEN=...` —
   else per-company verify tokens (set in app UI) are used
4. App → Marketing → Meta Lead Ads: set Page ID, App secret, Page access
   token (leads_retrieval), verify token; Save; copy Webhook URL
5. Meta (developers.facebook.com): App → Webhooks → Leadgen → Subscribe with
   the URL + verify token; create Instant Form ads (Name/Phone/Email fields)
6. Test: "Test Pipeline" button in the screen OR run a lead ad

NOTE: The working tree also contains uncommitted parallel-session work
(lead_import_screen, withdrawals, paystack_service, web PWA files, etc.) that
was NOT committed here and must be committed separately, plus a new widget
`digital_offer_modal.dart` / `pwa_install_prompt.dart`.

## 2026-08-17 — NEW: Lead Sourcing (public web + Google Places), commit `95f8540`
- `supabase/add_lead_sourcing.sql` — `prospects` staging table (pending/approved/
  rejected, company-scoped), RLS (sync-agent insert, approved/owner read,
  admin delete), `create_prospect()` (dedup by phone, company guard allowing
  server context), `approve_prospect()` (moves into `leads` with
  `source_channel='web_scrape'`, dedup by phone, returns lead id)
- `supabase/functions/lead-scraper/index.ts` — POST-only edge function,
  authenticated user resolves own company; `action:"google"` via Google Places
  Text Search + Details (`GOOGLE_PLACES_API_KEY` secret); `action:"urls"` fetches
  up to 10 pages and regex-extracts phone/email (12s timeout, max 2MB);
  inserts via `create_prospect` RPC
- App UI: `LeadSourcingScreen` at `/admin/lead-sourcing` (sidebar → MARKETING →
  Lead Sourcing) — Google search tab (query/location/max slider), URL mode tab
  (up to 10 URLs), review queue tab with Approve to Leads / Discard
- NOTE: Lead Sourcing only grabs public business contact info (no personal data).

TO DEPLOY (user side):
1. Supabase SQL Editor: run `supabase/add_lead_sourcing.sql`
2. `supabase functions deploy lead-scraper`
3. `supabase secrets set GOOGLE_PLACES_API_KEY=...`
4. (If not done) also deploy `meta-lead-webhook` + run `add_meta_lead_ads.sql`

## STILL OPEN / UNCONFIRMED (ask user)
- Blank screen after login on web: `2336e6d` ships an on-screen error view —
  user must hard-refresh and report the red error text
- Whether user has run `add_meta_lead_ads.sql` / meta function deploy (unconfirmed)
- Paystack function deploy; service_role key rotation (from housekeeping above)

## Useful commands
```bash
flutter analyze          # 0 issues
flutter test             # 70/70 pass
flutter build apk --release
gh run list --repo pastrola1-cmd/scalewealthestate
```