# Release checkpoint — PurgeSwipe 1.0.0 (resubmission after Guideline 2.1)

Read-only findings first (no outward action taken):

- ASC app `6839605952`, version **1.0.0 = REJECTED** (build 1 attached, VALID). Submission
  `da439461-918e-4fbf-a576-dd4a664d2c84`, state `UNRESOLVED_ISSUES`, submitted 2026-11-27 08:54.
- Reviewer message (Resolution Center, 2026-11-27 11:48): **Guideline 2.1 – Information Needed**. Apple
  wants, in App Review Information → Notes, plus a resubmission:
  1. a screen recording made on a physical device (launch + typical flow, incl. paid content),
  2. app purpose / target audience,
  3. setup + access instructions (credentials or sample files),
  4. external services / platforms used,
  5. regional differences,
  6. regulatory or protected-material documentation.
- No TestFlight feedback exists: the prod record has **0 beta groups**, and the API forbids listing
  `betaFeedbackScreenshotSubmissions` / `betaFeedbackCrashSubmissions` (403 GET_COLLECTION). The only
  App Store Connect comment on previous builds is the message above.
- Blockers found while preparing:
  - `https://iletai.dev/apps/purgeswipe/{,privacy,support}` → **404** (HEAD `595d44b` points the app and
    the metadata at these URLs). The old `apps-site-six.vercel.app/apps/purgeswipe/*` is **404** too.
    Privacy Policy URL must load (Guideline 5.1.1) before resubmitting.
  - Store screenshots are from 2026-11-26 and show the pre-redesign UI; the current build has the new
    Home/Similar/Pin screens (Guideline 2.3.3 risk).
  - Version 1.0.0 has build 1 only; the new screens are not in any prod build.
- IAPs (monthly, yearly, lifetime, subscription group) are `READY_TO_SUBMIT` and already in the
  rejected submission; they resubmit with the version.

Planned actions, in order (each needs an OK):

**Gate 1 — landing pages (ready, waiting)**
`~/orca/apps-site-iletai`, branch `feature/purgeswipe-landing` (2 commits, based on `origin/main` 8c9ae91):
- `apps/purgeswipe/index.html` — hero + 5 feature sections (decks, swipe, review/delete, privacy, free vs Pro), icon and 3 screenshots from today's capture.
- `apps/purgeswipe/privacy.html` — matches the published App Privacy answers (AdMob: coarse location, device ID, product interaction, advertising data linked + tracking; crash/performance/diagnostics not linked), photos-on-device, microCMS version check.
- `apps/purgeswipe/support.html` — 8 bilingual FAQ entries + contact.
- `sitemap.xml` — PurgeSwipe (and restored PauseFlow) entries.
Actions to approve: `git push -u origin feature/purgeswipe-landing`, open the PR, merge it (Vercel deploys `main`), then verify
`https://iletai.dev/apps/purgeswipe{,/privacy,/support}` return 200.

2. **Prod build 2**: merge `develop` → `main` (PR, merge commit), then
   `gh workflow run deploy-prod.yml --ref main -f submit=false` → archives from `main`, uploads build 2
   to version 1.0.0 (build number auto). Gate: upload.
3. **Screenshots** (captured, waiting): 5 fresh frames per locale in `fastlane/screenshots/{vi,en-US}`
   (iPhone 18 Pro Max, 1320×2868) → `fastlane screenshots capture:false upload:true --env prod`. Gate: push.
4. **Review notes**: paste `docs/release/review-notes-2.1.md` into
   `fastlane/metadata/review_information/notes.txt` (no recording link — user accepted that risk), then
   `fastlane metadata --env prod`. Gate: push.
5. **Resubmit**: attach build 2 to 1.0.0 and resubmit the existing submission items (app version + 4 IAPs).
   Gate: submit.

Still missing and only the user can provide: the **physical-device screen recording** (iPhone 14 Pro Max
is paired, but a TestFlight install + iOS Screen Recording is a manual step). Apple explicitly asked for
it; resubmitting without it will most likely be rejected again.

## Gate 1 — DONE (2026-11-29)
PR https://github.com/iletai/apps-site/pull/4 merged (Vercel production). Verified 200:
`/apps/purgeswipe`, `/privacy`, `/support`, `/assets/shot-1.png`.

## Gate 2 — ready (prod build 2 + screenshots + metadata)
Local commits: `82cfc3c` on `develop` (screenshots refreshed, review notes), PR #2 `develop` → `main`.
Exact outward actions:
1. `gh pr merge 2 --merge --delete-branch` (main gets the release commit).
2. `bundle exec fastlane screenshots capture:false upload:true --env prod` — uploads the 5 frames × 2
   locales (1320×2868) to version 1.0.0, overwriting the old-UI set.
3. `gh workflow run deploy-prod.yml --ref main -f submit=false` — builds `main` with `MARKETING_VERSION
   1.0.0`, uploads build 2, pushes `fastlane/metadata` (description, URLs → iletai.dev, review notes).
   No submission, no auto-release.
Verification after: poll the prod app for build 2 `VALID`, check the version page shows the new
screenshots and the notes text.

## Gate 3 — DONE (2026-11-29 10:59 UTC)

Old submission `da439461` was **stale**: its version item stayed `REJECTED` with build 1, the UI
"Resubmit to App Review" and the version page "Add for Review" were both disabled, and the API answered
`STATE_ERROR "Version is not ready to be submitted yet"`. `DELETE reviewSubmissionItems/{id}` → 409
"Item was already submitted", so the only way out was cancelling the submission
(UI "Cancel Submission" → confirm). Control test on OffRecord (also `0 of 1 Header Asset` + China
compliance banners, "Add for Review" enabled) proved the header asset and the China notices are not
submission blockers.

New submission **`f487c2ff-9f61-46b6-adb9-9efebe7e33f5`** — `WAITING_FOR_REVIEW`, submitted
2026-11-29T10:59:54Z, 5 items (all `READY_FOR_REVIEW`):
- iOS App 1.0.0, **build 2** (`6a1c88f9-8571-43cd-a74d-bd42c940e17d`)
- Pro Monthly (subscriptionVersion `ae195ecd-…`), Pro Yearly (`6ed1f5ff-…`), Pro group (`baae9840-…`)
- Pro Lifetime (inAppPurchaseVersion `fa2f7d4e-…`)

Review notes stored (2000 chars): purpose/audience, setup steps, external services (AdMob, microCMS,
StoreKit), regional differences, regulated material. **No physical-device screen recording** — the user
accepted that risk; Apple asked for it in the 2.1 rejection.
