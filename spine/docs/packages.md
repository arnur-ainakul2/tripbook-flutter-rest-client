# Packages — one verdict each (R33)

Every direct dependency in `pubspec.yaml`, at the version pinned in the
committed `pubspec.lock`. "Points" is pub.dev's score at the time of writing;
"deps" is the number of packages it pulls in itself.

| Package | Version | Publisher | Platforms | Points | Deps | Verdict |
|---|---|---|---|---|---|---|
| `http` | 1.6.0 | dart.dev | pure Dart | 160/160 | 4 | The official HTTP client: one dependency for the whole wire layer, and `MockClient` makes every status code testable without a server. |
| `provider` | 6.1.5+1 | dash-overflow.net | pure Dart | 150/160 | 3 | `watch`/`read`/`select` map one-to-one onto the course rules, and it adds no state machine of its own. |
| `shared_preferences` | 2.5.6 | flutter.dev | Android, iOS, web, Linux, macOS, Windows | 160/160 | 7 | The smallest API for settings that must survive a restart; the async interface is read before `runApp`, so there is no flash of the wrong theme. |
| `flutter_secure_storage` | 11.2.0 | steenbakker.dev | Android, iOS, web, Linux, macOS, Windows | 160/160 | 7 | Keystore/Keychain-backed storage is the only place a token belongs, and it keeps the token out of every other layer. |
| `path_provider` | 2.1.6 | flutter.dev | Android, iOS, Linux, macOS, Windows | 160/160 | 6 | Gives the Documents directory for both caches and for the copied profile photo — never Temporary. |
| `image_picker` | 1.2.4 | flutter.dev | Android, iOS, web, Linux, macOS, Windows | 160/160 | 8 | The system gallery sheet, a `null` on Cancel, and no camera code of our own. |
| `permission_handler` | 12.0.3 | baseflow.com | Android, iOS, web, Windows | 160/160 | 7 | It exposes every status, including `permanentlyDenied`, which is the branch that needs `openAppSettings()`. |
| `url_launcher` | 6.3.3 | flutter.dev | Android, iOS, web, Linux, macOS, Windows | 160/160 | 8 | Opens a work on Open Library outside the app and returns the bool the screen checks. |
| `package_info_plus` | 10.2.2 | fluttercommunity.dev | Android, iOS, web, Linux, macOS, Windows | 150/160 | 10 | Reads version, build number and `applicationId` from the built APK instead of a constant that drifts from pubspec. |
| `cupertino_icons` | 1.0.9 | flutter.dev | pure Dart | 160/160 | 1 | The template's iOS icon font; kept because `flutter create` ships it and it costs one asset. |
| `flutter_lints` | 6.0.0 | flutter.dev | pure Dart | 160/160 | 1 | The lint set the course asks for; `flutter analyze` is clean with it and six extra rules on top. |
| `flutter_launcher_icons` | 0.14.4 | fluttercommunity.dev | pure Dart (dev tool) | 150/160 | 7 | One 1024 px image becomes the adaptive Android icon and every iOS size. |
| `flutter_native_splash` | 2.4.8 | jonhanson.net | dev tool (generates Android/iOS assets) | 150/160 | 11 | Generates the Android 12 splash and the legacy launch background from the same brand image. |
| `fake_async` | 1.3.3 | dart.dev | pure Dart | 150/160 | 2 | Lets the timeout test elapse 11 seconds instantly, so the 10-second rule is tested without a 10-second test. |
| `shared_preferences_platform_interface` | 2.4.2 | flutter.dev | pure Dart (dev tool) | 160/160 | 3 | Installs `InMemorySharedPreferencesAsync` in the auth-gate widget test, where no platform channel exists. Dev-only. |

Transitive packages are pinned by `pubspec.lock`, which is committed; they are
not listed here because the app never imports them.
