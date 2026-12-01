# Smart Mirsarai — Release verification

## Current scope
Android app and authorized administrator dashboard. No public website.
- Approved logo; launcher/splash assets are generated in Android CI.
- Bengali/English, onboarding, ten service categories, bookmarks, light/dark mode.
- Bundled directory with source links, search and publication/expiry filtering.
- Cloud directory becomes authoritative after bootstrap, so deleted records are not resurrected by the bundled directory.
- Optional public_updates FCM topic; no private donor or patient data.
- 58 starter records, including five tourism drafts. A starter record is not a guarantee of current availability. The full local directory still requires research and local confirmation.

## Owner-side setup (not yet verified)
1. In existing Firebase project smart-mirsarai, enable Email/Password Authentication, create an authorized administrator account, and record its UID. Do not share passwords or service account keys in chat or commit them.
2. Deploy the checked-in rules with Firebase CLI using authenticated project access: firebase deploy --only firestore:rules --project smart-mirsarai
3. On a trusted machine with project-authorized Google ADC (gcloud auth application-default login), run:
   - cd scripts
   - npm install
   - npm run validate
   - npm run bootstrap -- --admin-uid YOUR_EXISTING_AUTH_USER_UID
   The script creates only missing stable-ID records, sets the admin claim for the specified existing account, and marks the directory initialized in a transaction. Re-running does not overwrite live records. Alternatively, once an authorized admin account exists, use Initialize starter directory inside the app.
4. Confirm GitHub Actions secret FIREBASE_API_KEY exists for the Android app; no private credentials in source.
5. Check the Android workflow in GitHub Actions: analyze, Flutter tests, debug APK artifact. A debug APK is a test build, not a production-signed release.
6. Install on a test device; verify offline/online directories, deleted/draft visibility, source links, expiry, language, dark theme, logo, admin authentication and unauthorized writes denied.
7. With an authorized Firebase messaging sender, send a test notification to an opted-in test device; verify opt-out. Do not treat notifications as emergency alerts.
8. Complete directory source and local verification, privacy review, release signing and store submission only after all tests pass.

## Web admin
Separate entry point exists but is not deployed. It needs a Firebase web app registration and FIREBASE_WEB_API_KEY / FIREBASE_WEB_APP_ID build-time values if a web admin is wanted. Public website is excluded.

## Release gate
Do not label the app production-ready until build, rules deployment, data import, live read/write, device tests and notifications are verified.
