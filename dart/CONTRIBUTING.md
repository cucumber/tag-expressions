# Contributing to Cucumber Tag Expressions for Dart

## Setup

Install [Dart 3.8 or later](https://dart.dev/get-dart), then run from `dart/`:

```sh
dart pub get
dart pub global activate coverage 1.15.0
```

## Verification

```sh
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart pub global run coverage:test_with_coverage --fail-under 100
dart doc --validate-links
dart pub publish --dry-run
```

Unit tests mirror `lib/`. Conformance tests read the shared `../testdata` fixtures.
