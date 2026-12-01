# Smart Mirsarai
Flutter offline-first prototype. Ten Bengali service categories, search, saved categories, English and dark mode. No live listings or personal donor data. Firebase integration pending.
## Run
Install Flutter stable, then run:
```sh
flutter create --platforms=android,web --org com.smartmirsarai --project-name app .
flutter pub get
flutter run
```
The Android package is com.smartmirsarai.app. The CI workflow generates the Android scaffold and builds a debug APK. This is not a production release.
