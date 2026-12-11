# flutter_boilerplate

A Flutter **web** boilerplate with a strictly layered, DDD-inspired
architecture, wired for state management, theming, i18n, responsiveness, and
testing out of the box.

## Getting started

```bash
make install   # flutter pub get
make run       # flutter run -d chrome
```

Generated code is committed, so no codegen step is needed on a fresh clone.
Run `make` on its own to list every target.

## What's included

| Concern | Choice |
|---|---|
| State management | Riverpod with code generation (`@riverpod`) |
| Value classes | freezed |
| Routing | go_router, one file per route |
| i18n | ARB files + `gen-l10n`, accessed via `context.l10n` |
| Theming | Material 3 `ThemeData` built from design tokens |
| Responsiveness | `AppBreakpoint` + `ResponsiveLayout` |
| Linting | `flutter_lints`, strict analyzer flags, `riverpod_lint` |
| Architecture | enforced by `tool/check_architecture.dart` |
| Testing | unit, provider, widget, golden, integration |
| CI | GitHub Actions |

## Architecture

Dependencies flow in one direction only:

```
main -> routes -> views -> state -> orchestrators -> services -> adapters -> models
```

with `theme/`, `responsive/`, and `l10n/` as cross-cutting folders any layer
may import.

| Layer | Responsibility |
|---|---|
| `models/` | Immutable value objects |
| `adapters/` | The boundary to storage, a database, or a network service |
| `services/` | Business logic; calls adapters, never another service |
| `orchestrators/` | One per route; composes view-ready state from services |
| `state/` | Riverpod providers; thin, delegate to orchestrators |
| `views/` | Screens and their components |
| `routes/` | go_router route definitions |

This is not a convention you are trusted to remember —
`make arch` (`tool/check_architecture.dart`) parses every import and fails
the build on a violation. It runs in CI.

**`AGENTS.md` is the working contract.** The root file documents every rule
and command; each layer folder has its own with that layer's specifics. Read
them before changing code, whether you are a person or an agent.

## Example feature

A Todo list demonstrates every layer end to end — model, adapter, service,
orchestrator, provider, view with components, and route — with a test at each
level. Storage is in-memory, so todos reset on reload; swapping in
`shared_preferences` or a backend is a one-file change behind
`TodoStorageAdapter`.

## Commands

The project is driven through a `Makefile`. Run `make` (or `make help`) to
list every target with a one-line description.

| Area | Target | What it does |
|---|---|---|
| Dependencies | `make install` | `flutter pub get` |
| | `make upgrade` | Upgrades all packages to their latest versions (major versions included), shows what's still outdated, then regenerates code |
| | `make clean` | `flutter clean`, then `flutter pub get` |
| Running | `make run` | Runs the app in Chrome |
| | `make build` | `flutter build web` |
| Code generation | `make gen` | freezed + riverpod (`build_runner build`) |
| | `make gen-watch` | `build_runner watch`, for development |
| | `make l10n` | `flutter gen-l10n`, after editing ARB files |
| | `make codegen` | `l10n` and `gen` together |
| Quality | `make analyze` | `dart analyze`, includes riverpod_lint |
| | `make lint-probe` | Confirms riverpod_lint is actually loaded |
| | `make arch` | Checks layer boundaries |
| | `make format` | Formats source files, skipping generated ones |
| | `make format-check` | Fails if any source file is unformatted |
| Tests | `make test` | All tests except goldens |
| | `make golden` | Golden tests |
| | `make golden-update` | Updates goldens after an intended visual change |
| | `make integration` | Web integration tests (needs chromedriver, see below) |
| All checks | `make check` | `arch`, `analyze`, `test`, `format-check`: run before every commit |

### Upgrading packages

`make upgrade` runs `flutter pub upgrade --major-versions`, so it raises the
version constraints in `pubspec.yaml` and can pull in breaking changes. It
then prints `flutter pub outdated` and runs `make codegen`. Afterwards, run
`make check`, fix anything that broke, and commit `pubspec.yaml`,
`pubspec.lock`, and the regenerated files together.

### Golden tests

Golden tests are excluded from CI because golden images do not reproduce
byte-for-byte across operating systems. They are a local visual check.

### Integration tests

Web integration tests need `chromedriver` running first:

```bash
npx --yes @puppeteer/browsers install chromedriver@stable
chromedriver --port=4444 &
make integration
```

`make integration` stops with these instructions if chromedriver isn't
reachable. To use another port or test file:

```bash
make integration CHROMEDRIVER_PORT=9515 INTEGRATION_TARGET=integration_test/other_test.dart
```

`FLUTTER` and `DART` can be overridden the same way, for example
`make test FLUTTER="fvm flutter"`.

## Adding a platform

Only web is enabled. All layout code is platform-agnostic, so adding a target
is enabling the platform, not rewriting UI:

```bash
flutter create --platforms=ios,android .
```

## Design documents

- Spec: `docs/superpowers/specs/2026-08-13-flutter-boilerplate-ddd-design.md`
- Implementation plan: `docs/superpowers/plans/2026-08-13-flutter-ddd-boilerplate.md`
