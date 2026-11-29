# App Review notes draft — 1.0.0 resubmission (Guideline 2.1)

Apple asked (2026-11-27, submission `da439461`) for six items in the App Review Information notes.
Paste the final text below into `fastlane/metadata/review_information/notes.txt` (or ASC → App Review
Information → Notes) once the screen-recording link exists.

---

PurgeSwipe is an on-device photo cleaner for iPhone owners whose storage is full: finding which photos
to delete by hand is slow, and a swipe deck turns that cleanup into a two-minute review that ends in one
standard iOS deletion. Target audience: anyone with a full camera roll, no technical skill required.

No account, no login, no demo credentials. Everything runs on-device.

Screen recording on a physical device (launch → permission → deck → swipe → review → delete → paywall →
purchase/restore): <LINK>

How to set up and reach the main features:
1. Launch the app, finish onboarding, grant Photos access (full or limited; limited access is supported).
2. Home lists the decks: Screenshots, Similar, Blurry, Large videos, plus the pinned vault and the weekly
   streak card. Tap a deck.
3. Swipe left to mark a photo for deletion, right to keep. "Pick the best" groups near-duplicate shots so
   you keep one. Pinned photos are excluded from deletion.
4. Open Review, tap Delete, confirm in the iOS system dialog; items move to Recently Deleted.
5. Free tier: banner ads on Home and Review plus a daily deck cap after the first cleanup. Pro removes
   both.
6. Paywall: opens from a locked deck or when the cap is reached. Yearly and monthly auto-renewable
   subscriptions and a lifetime non-consumable. Restore Purchases is on the paywall and in Settings;
   Terms (Apple standard EULA) and the Privacy Policy are linked on the paywall.
7. The ATT prompt appears after onboarding (required by the ad SDK).

External services, tools and platforms:
- Google Mobile Ads (AdMob): banner ads; the ad SDK's data collection is disclosed in App Privacy.
- microCMS: an HTTPS GET for the optional "new version available" check; no user data is sent.
- StoreKit / App Store: purchases and restore. No analytics, no account backend, no photo upload.

Regional differences: none. Every feature and product is available in all storefronts, localized in
Vietnamese and English.

Regulated industry / protected third-party material: none. Photos never leave the device.
