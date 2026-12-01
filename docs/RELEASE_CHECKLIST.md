# Smart Mirsarai — Release checklist
## Implemented in source
- Bengali/English editorial home, ten categories, bookmarks, onboarding and details.
- Firebase Android initialization, published listing reads, administrator sign-in and CRUD.
- Standalone Flutter web admin entry point.
## Required before release
- Verify Android CI build and test on device.
- Register Firebase web app and provide web app ID and API key as build-time values.
- Enable email/password sign-in and provision an authorized administrator through Firebase Admin SDK in a trusted environment. Never commit service account credentials.
- Deploy firestore.rules after reviewing existing database policies.
- Build web admin: flutter create --platforms=web --org com.smartmirsarai --project-name app . ; flutter build web -t lib/web_admin.dart --dart-define=FIREBASE_WEB_API_KEY=YOUR_WEB_KEY --dart-define=FIREBASE_WEB_APP_ID=YOUR_WEB_APP_ID
- Deploy build/web only after testing access controls.
- Add approved original logo and native launcher/splash assets.
- Verify and populate public local directory data; no personal donor contacts or private medical information.
- Configure notification infrastructure and test opt-in.
- Review privacy and accessibility before publishing.
