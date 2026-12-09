# Releases

`/releases/*` is ignored because APKs and symbol files are build output, not
source. Each GitHub Release attaches the arm64 APK from the matching folder
here; the plain files never enter `git`.

| Version | Folder | Attached APK | Symbols |
|---|---|---|---|
| `v1.0.0` | `releases/v1.0.0/` | `spine-1.0.0-arm64-v8a.apk` | `releases/v1.0.0/symbols/` |

## Rebuild

```bash
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=releases/v1.0.0/symbols \
  --dart-define-from-file=env/prod.json
```

Then copy the arm64 APK to `releases/v1.0.0/` and verify it with
`apksigner verify --print-certs` (the certificate and APK hashes are recorded in
`docs/signing.txt`).
