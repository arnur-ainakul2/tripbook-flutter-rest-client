# Practice 14 - Ship It: notes

Everything below is from this machine, not from the lecture slides. Commands run
in `lib/week14/users_api/`.

The Practice 13 architecture is unchanged; `DEFENSE.md` in
`lib/week13/users_api/` still explains it. This file explains only what shipping
added.

---

## Level 1 - identity and version

### The two halves of `1.0.1+2`

| Half | Name | Who reads it | When it changes |
|---|---|---|---|
| `1.0.1` | versionName | people: About screen, store listing, GitHub Release title | when the user-visible release changes |
| `2` | versionCode | Google Play and Android: "is this newer?" | **every upload**, even a one-line fix |

`pubspec.yaml` is the only place either number is typed:

```yaml
version: 1.0.1+2
```

Gradle reads them through the Flutter plugin:

```kotlin
versionCode = flutter.versionCode
versionName = flutter.versionName
```

`applicationId` and `namespace` are `kz.arnur.users`. The About screen also
prints `applicationId kz.arnur.users`, so a screenshot identifies the app even
outside the store.

### The experiment: one edited file is enough

Changing only `pubspec.yaml` to `1.0.1+2` and hot restarting moves About from
`1.0.0 (1)` to `1.0.1 (2)`.

Then break it on purpose: bump `pubspec.yaml` to `1.0.1+3` **and** hard-code
`versionCode = 1` in Gradle. The build says:

```text
$ aapt dump badging build/app/outputs/flutter-apk/app-release.apk | head -1
package: name='kz.arnur.users' versionCode='1' versionName='1.0.1'
```

`versionName` followed pubspec, but `versionCode` did not. `PackageInfo` reads
the installed package's versionCode, so About would still show `(1)`. That is the
third-upload rejection: the store compares the build number, not the pretty name.
The two files were restored (`version: 1.0.1+2`, `versionCode = flutter.versionCode`)
and the final APK says `versionCode='2'`.

### About screen

`lib/features/settings/about_screen.dart` is reached from Settings and shows:

```text
Version 1.0.1 (2)
Build mode  release        (kReleaseMode / kProfileMode / debug)
Environment prod           (Env.name)
API host    jsonplaceholder.typicode.com   (Env.host)
Open-source licences       -> showLicensePage(context: ...)
```

The widget test `test/features/settings/about_screen_test.dart` mocks
`PackageInfo` and asserts all four lines, so the screen cannot silently lose one.

---

## Level 2 - the key you never commit

### Where the key lives

```text
C:\Users\ARnur\keys\upload-keystore.jks     <- outside the project folder
lib/week14/users_api/android/key.properties <- points at it, gitignored
```

Generated with (non-interactive form of the lecture command):

```powershell
keytool -genkeypair -v `
  -keystore C:\Users\ARnur\keys\upload-keystore.jks `
  -storepass <password> -keypass <password> `
  -alias upload -keyalg RSA -keysize 2048 -validity 10000 `
  -dname "CN=Arnur Ainakul, OU=Mobile, O=Arnur, L=Almaty, ST=Almaty, C=KZ"
```

`android/key.properties`:

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=C:/Users/ARnur/keys/upload-keystore.jks
```

The password is **not** written in this file or in the repository. It lives in
`android/key.properties`, which is ignored. Back up the `.jks` to an encrypted
external drive **and** a password manager today; the laptop alone is not a
backup. If the file is lost, no update with this identity can ever be signed
again (unless Play App Signing holds the app signing key).

### Proof the release is signed with this key

```text
$ keytool -printcert -jarfile build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
Owner: CN=Arnur Ainakul, OU=Mobile, O=Arnur, L=Almaty, ST=Almaty, C=KZ
Issuer: CN=Arnur Ainakul, OU=Mobile, O=Arnur, L=Almaty, ST=Almaty, C=KZ
SHA256: 04:37:8F:B2:5B:CD:44:F4:4E:B7:69:34:E6:EA:BB:81:D7:B4:B4:1C:99:1E:06:49:34:52:C4:C3:31:19:1F:E6
```

The alias is `upload`, the owner is not `Android Debug`. v1 signing is enabled
in the release signing config so this `keytool -jarfile` proof works; v2/v3 are
still on for devices.

### What a classmate could do with a committed key + applicationId

With the `.jks` and its passwords they can sign a modified APK that Android
accepts as an **update** to `kz.arnur.users`. Anyone who installed your APK from
a file would be offered it. They cannot upload to Google Play without your
account, but they can distribute it on third-party stores and phishing pages.
They could also squat the package name elsewhere, and you could never revoke a
leaked upload key without Play App Signing.

**Play App Signing** changes the blast radius: Google holds the *app signing
key*; your `.jks` becomes only the *upload key*. If it leaks, you request an
upload-key reset and keep the same app identity and the same installed users.
The app signing key never sits on your laptop. It does **not** excuse committing
the key: a leaked upload key still lets someone attempt uploads until the reset.

### Two commands that scrub a file from history

History rewriting is cleanup, not a cure: rotate the key anyway, because the
secret was already pushed.

```bash
# 1. git-filter-repo (recommended; install: pip install git-filter-repo)
git filter-repo --path android/key.properties --path '*.jks' --invert-paths

# 2. BFG Repo-Cleaner, then drop the old objects
java -jar bfg.jar --delete-files '*.jks' --delete-files key.properties
git reflog expire --expire=now --all && git gc --prune=now --aggressive
```

Equivalent old-school command:

```bash
git filter-branch --force --index-filter \
  "git rm --cached --ignore-unmatch android/key.properties '*.jks'" \
  --prune-empty --tag-name-filter cat -- --all
```

After rewriting, every clone must re-clone or reset; force-push is required.
Then check `git log --all --diff-filter=A --name-only | grep -e jks -e key.properties`
prints nothing.

### Gradle wiring

`android/app/build.gradle.kts` loads `key.properties` if it exists, creates
`signingConfigs.create("release")`, and `buildTypes.release` uses it with
`isMinifyEnabled = true` and `isShrinkResources = true`. The debug config is
never referenced in the release block.

---

## Level 3 - one codebase, three environments

`lib/core/env.dart` is the only file with `fromEnvironment`:

```dart
abstract final class Env {
  static const host = String.fromEnvironment('API_HOST',
      defaultValue: 'jsonplaceholder.typicode.com');
  static const useFakes = bool.fromEnvironment('USE_FAKES');
  static const name = String.fromEnvironment('ENV', defaultValue: 'local');
}
```

```text
$ grep -rn fromEnvironment lib/
lib/core/env.dart:9:  static const host = String.fromEnvironment(
lib/core/env.dart:14:  static const useFakes = bool.fromEnvironment('USE_FAKES');
lib/core/env.dart:16:  static const name = String.fromEnvironment('ENV', ...);
```

`main.dart` is the only place that turns the constants into objects:

```dart
final api = ApiClient(host: devApiHost ?? Env.host);
final UserRepository repo = Env.useFakes
    ? FakeUserRepository()
    : HttpUserRepository(api, UsersCache());
```

There is no `if (isProd)` anywhere. `Env.name` is display metadata, not a branch.

### Four ways to run

```bash
flutter run                                            # local defaults
flutter run --dart-define=USE_FAKES=true               # no network
flutter run --dart-define-from-file=env/local.json     # named environment
flutter build apk --release --dart-define-from-file=env/prod.json
```

`env/local.json`, `env/staging.json`, `env/prod.json` hold no secrets and are
committed. `env/*.local.json` is the gitignored name for a file that ever holds
a key.

### Why `fromEnvironment` cannot be the runtime switch

`String.fromEnvironment` is a **const** evaluated by the compiler. It is baked
into the snapshot; a running app cannot read a new value, and a release binary
cannot be repointed without a rebuild. It is also tree-shaken: `USE_FAKES=false`
removes the fake branch from release. A runtime switch must therefore use
`SharedPreferences` plus a mutable field (`ApiClient.host`), which is exactly
what the debug-only tile does.

### Why the developer switch must be debug-only

A release user must not be able to point the app at an arbitrary host: that is a
data-exfiltration and support nightmare. `kDebugMode` is a compile-time `false`
in release, so the tile and its dialog are unreachable (and tree-shaken). The
release screenshot of Settings confirms there is no "Developer: API host" row,
while About still shows the baked `prod` host.

---

## Level 4 - icon, splash, name

All images are ours, generated by `tool/make_brand_assets.ps1` with
`System.Drawing` (no downloads, no licences):

- `icon.png` - 1024x1024, indigo gradient, white "people list" glyph.
- `icon_foreground.png` - transparent, glyph inside the adaptive safe zone.
- `splash.png` - 768x768 transparent logo.
- `splash_android12.png` - 1152x1152, glyph inside the central 768 circle.

`flutter_launcher_icons` produced `mipmap-*/ic_launcher.png`, the
`mipmap-anydpi-v26/ic_launcher.xml` adaptive icon, the iOS icon set and the web
icons. `flutter_native_splash` produced `drawable-*/splash.png`,
`drawable-*/android12splash.png`, `values-v31/styles.xml` and
`values-night-v31/styles.xml`. Generated files are committed.

Display name: `android:label="Users"`, iOS `CFBundleDisplayName = Users`.
`INTERNET` is in the **main** manifest; the debug manifest only declares it for
hot reload, which is why a release without the main line shows Offline forever.

---

## Level 5 - the release

### Build and sizes

```bash
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols --dart-define-from-file=env/prod.json
flutter build appbundle --release --dart-define-from-file=env/prod.json
```

| File | Size |
|---|---|
| `app-arm64-v8a-release.apk` | 17.18 MB |
| `app-armeabi-v7a-release.apk` | 14.51 MB |
| `app-x86_64-release.apk` | 18.54 MB |
| `app-debug.apk` (all ABIs) | 155.55 MB |
| `app-release.aab` | 49.77 MB |

The debug build is ~9x larger because it carries every ABI and no tree shaking.
The arm64 APK is the one for a modern phone.

`versionCode` in split APKs normally gets an ABI offset (`1000 * abi`). That
would make About say `(2002)` while pubspec says `+2`. The project sets
`force-version-code-ignoring-abi=true` in `android/gradle.properties`, so all
APKs say `versionCode='2'` and About, the store and pubspec agree. Play still
gets its per-ABI handling from the `.aab`.

### Symbols

`build/symbols/` contains one file per ABI:

```text
app.android-arm.symbols
app.android-arm64.symbols
app.android-x64.symbols
```

Archived with the APKs in `releases/1.0.1+2/` plus `SHA256SUMS.txt`. The folder is
gitignored; the APK is attached to the GitHub Release.

Without symbols an obfuscated crash log is a list of letters with no file names
or line numbers (illustrative, names depend on the build):

```text
#0      a (package:users_api/main.dart)
#1      b (package:users_api/main.dart)
#2      c (package:users_api/main.dart)
```

To turn it back into names:

```bash
flutter symbolize -i crash.txt -d releases/1.0.1+2/symbols/app.android-arm64.symbols
```

The symbols must be from the **same build** as the crashing APK; that is why they
are per-build and not committed.

### Install on a phone (owner action)

1. Copy `releases/1.0.1+2/app-arm64-v8a-release.apk` to the phone, not from the
   IDE.
2. Disconnect Wi-Fi, keep mobile data on, install from the file.
3. Open: icon, splash, login, users list over mobile data.
4. Airplane mode: the offline list/Offline view appears.
5. Settings -> About: `1.0.1 (2)`, `release`, `prod`, the host.
6. Take `docs/screenshot_about_release.png` from the phone.

The release build was also installed from the file on a Pixel 7 emulator
(Android 15) and About was captured there:

![About on the release build](docs/screenshot_about_release.png)

That screenshot proves the values and the release-only Settings screen. The real
phone is still the box that cannot be ticked from this machine.

### GitHub Release

Published at
<https://github.com/arnur-ainakul2/tripbook-flutter-rest-client/releases/tag/v1.0.1>
with `app-arm64-v8a-release.apk` (17.2 MB, `sha256:12f10629...`) attached:

```bash
gh release create v1.0.1 \
  "releases/1.0.1+2/app-arm64-v8a-release.apk" \
  --title "v1.0.1 (2) - Users" \
  --notes "Try it on your phone: install app-arm64-v8a-release.apk and open Users."
```

`docs/screenshot_release_page.png` is the page itself.

---

## Quality commands

```text
$ flutter analyze
No issues found!

$ dart format .
Formatted 34 files (0 changed)

$ flutter test
+12: All tests passed!

$ bash tool/check_layers.sh
(no output, exit 0)
```

The layer script still prints nothing: `ApiClient` remains the only transport,
models still do not import Flutter material, and `env.dart` has no Flutter
imports at all.

---

## Owner checklist (things a build cannot do)

- [ ] Copy `C:\Users\ARnur\keys\upload-keystore.jks` to an off-laptop backup.
- [ ] Install the arm64 APK from `releases/1.0.1+2/` on a real phone over mobile
      data and replace `docs/screenshot_about_release.png` with the phone capture.
- [x] Create GitHub Release `v1.0.1` with the arm64 APK attached; capture
      `docs/screenshot_release_page.png`.
- [x] `git push` the week14 commits.
