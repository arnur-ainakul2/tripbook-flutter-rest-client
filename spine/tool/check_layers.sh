#!/usr/bin/env bash
# Prints nothing and exits 0 when the layers are clean.
set -u
cd "$(dirname "$0")/.."
fail=0

# 1. package:http only in core/api/ or a *_repository.dart file.
http_hits=$(grep -rl "package:http" lib/ | grep -v '^lib/core/api/' | grep -v '_repository\.dart$' || true)
if [ -n "$http_hits" ]; then
  echo "package:http leaked outside core/api or a repository:"
  echo "$http_hits"
  fail=1
fi

# 2. Models and ChangeNotifiers never import Flutter material.
ui_hits=$(grep -rl "package:flutter/material" lib/features | grep -E '/(book|reading_entry|reading_status|shelf_row|.*_model)\.dart$' || true)
if [ -n "$ui_hits" ]; then
  echo "Flutter material imported by a model:"
  echo "$ui_hits"
  fail=1
fi

# 3. No empty catch anywhere in lib/.
if grep -rnE 'catch \([a-zA-Z_]+\) \{\s*\}' lib/ >/dev/null 2>&1; then
  echo "empty catch found in lib/"
  fail=1
fi

# 4. fromEnvironment only in core/env.dart.
env_hits=$(grep -rl "fromEnvironment" lib/ | grep -v '^lib/core/env\.dart$' || true)
if [ -n "$env_hits" ]; then
  echo "fromEnvironment outside core/env.dart:"
  echo "$env_hits"
  fail=1
fi

# 5. No print() in lib/.
if grep -rnE '(^|[^a-zA-Z_])print\(' lib/ >/dev/null 2>&1; then
  echo "print() found in lib/; use log() or debugPrint()"
  fail=1
fi

# 6. Composition root: no Http... class named outside main.dart.
http_new=$(grep -rnE 'Http(Book|Shelf)Repository\(' lib/ | grep -v '^lib/main\.dart' | grep -v '_repository\.dart:' || true)
if [ -n "$http_new" ]; then
  echo "an Http... repository is named outside main.dart:"
  echo "$http_new"
  fail=1
fi

exit $fail
