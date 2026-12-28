# Contributing to Cucumber Tag Expressions for Dart

## Setup

Install [Dart 3.9 or later](https://dart.dev/get-dart), then run from `dart/`:

```sh
dart pub get
```

## Verification

```sh
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run coverage:test_with_coverage --fail-under 100
dart doc --validate-links
dart pub publish --dry-run
```

Unit tests mirror `lib/`. Conformance tests read the shared `../testdata` fixtures.
