# TestFlight & App Store runbook (PurgeSwipe)

The `appstore-release` agent follows this file. Every outward step (TestFlight upload, metadata push,
submit for review) needs an explicit OK first.

## Environments

| Env | Scheme | Bundle id | ASC record (verified) | Channel |
|---|---|---|---|---|
| dev | `PurgeSwipe-Dev` | `com.iletai.purgeswipe.dev` | PurgeSwipe Dev — `6839606286` | TestFlight on every push to `develop` |
| staging | `PurgeSwipe-Staging` | `com.iletai.purgeswipe.staging` | PurgeSwipe Staging — `6839606371` | TestFlight on push to `release/**`, `hotfix/**` |
| prod | `PurgeSwipe` | `com.iletai.purgeswipe` | PurgeSwipe: Photo Cleaner — `6839605952` | Tag `x.y.z` on `main` → `deploy-prod.yml` |

Team `AP58YLHQ2S`. Lanes come from `iletai/ios-shared` (`fastlane/Fastfile` is a one-line
`import_from_git`), so never edit lane code here.

## Prerequisites

- Repo-root `.env` (gitignored): `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT_BASE64`, `MATCH_*`,
  `APPLE_TEAM_ID`, `APP_REVIEW_*`, `MICROCMS_API_KEY`. Locally the lane reads the key from
  `ASC_KEY_CONTENT_BASE64`; `ASC_KEY_PATH` (a `.p8` path) is the fallback when the base64 is absent.
- `~/.appstoreconnect/private_keys/AuthKey_<ASC_KEY_ID>.p8` (one shared key for every app).
- `fastlane/.env.dev|staging|prod`: `APP_IDENTIFIER`, `EXTRA_APP_IDENTIFIERS`, `SCHEME`, `BUILD_CONFIGURATION`.
- GitHub secrets already set (`gh secret list`): `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT_BASE64`,
  `MATCH_GIT_URL`, `MATCH_PASSWORD`, `MATCH_SSH_KEY`, `APPLE_TEAM_ID`, `FASTLANE_KEYCHAIN_PASSWORD`,
  `APP_REVIEW_*`, `MICROCMS_API_KEY`.
- `MARKETING_VERSION` lives in `Config/Shared.xcconfig`. The build number is passed to `xcodebuild` as
  `CURRENT_PROJECT_VERSION = max(latest TestFlight build + 1, GITHUB_RUN_NUMBER)` — never edit
  `CURRENT_PROJECT_VERSION` by hand, and never reuse a build number for the same version.

## 1. Verify before any upload (local, no outward effect)

```bash
set -a && . ./.env && set +a
bundle exec fastlane bootstrap --env dev     # repeat with staging / prod
```

Expected: bundle id + capabilities registered, `App Store Connect record exists: <name> (<id>)`,
match installs the `appstore` profile. The `pathspec 'fastlane/actions' did not match` line from
`import_from_git` is noise, not a failure.

## 2. TestFlight

Preferred (CI, matches the release matrix):

```bash
git push origin develop                      # triggers deploy-dev.yml
gh run list --workflow deploy-dev.yml --limit 1
gh run watch <run-id> --exit-status
```

Manual re-run of the same job (no new commit):

```bash
gh workflow run deploy-dev.yml --ref develop
```

Staging: push the `release/x.y.z` (or `hotfix/x.y.z`) branch → `deploy-staging.yml`.

Local fallback (only when CI is unavailable; builds from the working tree, so commit first):

```bash
set -a && . ./.env && set +a
bundle exec fastlane beta --env dev          # staging / prod for the other records
```

Release notes: the lane uses `changelog:` when passed, else `RELEASE_NOTES_FILE` when that env var
points at a repo-relative file, else the commits since the previous tag.

## 3. Verify the upload (API, not by eye)

- `gh run view <run-id>` shows the `beta` job succeeded (archive → upload → "Successfully uploaded")
  and the IPA artifact exists.
- App Store Connect → TestFlight shows the build on the right record, processing → `VALID`.
- The internal group has the build and its testers.
- The build's version/build number equals `MARKETING_VERSION` in `Config/Shared.xcconfig` and the
  number reported in the upload log.

## 4. App Store release (prod)

1. `release/x.y.z` from `develop`; bump `MARKETING_VERSION`, update `CHANGELOG.md` and
   `fastlane/metadata/*/release_notes.txt` (`app-store-changelog` skill).
2. PR into `main` (merge commit), tag `x.y.z` on the merge commit → `deploy-prod.yml`
   (guard: tag must be on `main` and equal `MARKETING_VERSION`; job runs in the `production`
   environment, so it waits for approval). It builds, uploads the binary, captures + uploads
   screenshots, and uploads metadata; `submit` stays false unless the dispatch sets it.
3. Manual metadata/screenshot push (prod env only): `bundle exec fastlane metadata --env prod`,
   `bundle exec fastlane screenshots capture:false upload:true --env prod`.
4. Submit for review only with an explicit OK: `bundle exec fastlane release --env prod
   skip_build:true submit:true` (or the `submit` input on `deploy-prod.yml`). Auto-renewable
   subscriptions and IAPs must be added to the same submission draft in ASC.

## PurgeSwipe-specific checks before submitting

- AdMob (`GADApplicationIdentifier` in `App/Info.plist`) → age rating `advertising: true`
  (`fastlane/app_rating_config.json`).
- Subscriptions → every `fastlane/metadata/*/description.txt` ends with the EULA link + privacy URL;
  the paywall shows both.
- `PrivacyInfo.xcprivacy` covers UserDefaults and photo-library use; `ITSAppUsesNonExemptEncryption`
  is set in `App/Info.plist`.
- Photos permission strings exist for all three environments; the app must still work with
  limited access and with no access (denied state).

## Known failures

| Symptom | Fix |
|---|---|
| `pathspec 'fastlane/actions' did not match` during `import_from_git` | harmless, the lanes still load |
| `Could not find 'fastlane' in .env` / missing key | run the command from the repo root and source `.env` first |
| Upload fails `No suitable application records were found` | `APP_IDENTIFIER` in `fastlane/.env.<env>` does not match the ASC record |
| `metadata` / `screenshots` / `release` refuses to run | those lanes are prod-only; pass `--env prod` |
| Build shows "Missing Compliance" | `ITSAppUsesNonExemptEncryption` missing in `App/Info.plist` |
| CI build number does not move | never edit `CURRENT_PROJECT_VERSION` by hand; the lane computes it |
| Tests pass locally but CI `test` job fails | UI snapshot tests are skipped in CI (`SCAN_SKIP_TESTING`); only unit tests run |
