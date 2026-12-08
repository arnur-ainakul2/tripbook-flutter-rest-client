# Release artefacts

Everything in this folder is produced by a build and is **not** committed
(`.gitignore` keeps only this README). The installable APK is attached to the
GitHub Release instead.

Expected layout after the two build commands in the project README:

```text
releases/
  1.0.1+2/
    app-arm64-v8a-release.apk   # the file a phone installs
    app-armeabi-v7a-release.apk
    app-x86_64-release.apk
    app-release.aab             # Play upload, not installable
    symbols/                    # per-build, needed by flutter symbolize
    SHA256SUMS.txt
```

`v1.0.1` is published at
<https://github.com/arnur-ainakul2/tripbook-flutter-rest-client/releases/tag/v1.0.1>
with `app-arm64-v8a-release.apk` attached.
