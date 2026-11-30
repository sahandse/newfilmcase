#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Flutter generates wrapper/tooling; committed UI and manifest remain authoritative.
cp pubspec.yaml /tmp/filmcase-pubspec-backup.yaml
flutter create --platforms=android,web --org ir.filmcase --project-name filmcase --no-pub .
cp /tmp/filmcase-pubspec-backup.yaml pubspec.yaml
rm -f test/widget_test.dart
flutter pub get
