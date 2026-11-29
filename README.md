# MultiApp

A multi-module Flutter app backed by Firebase. It brings together a news reader with article publishing and live scorekeepers for card and bar games played with friends: **La Loba**, **Truco** and **Darts**.

Every game is stored in Firestore and updates in real time, so everyone at the table can follow the score from their own phone while the admin keeps it.

## Modules

| Module | What it does |
| --- | --- |
| **News** | Public news feed, article detail and articles saved locally on the device. |
| **Articles** | Authenticated users write articles with a cover image, save drafts, publish them and archive or reactivate their own notes. Favorites per user. |
| **La Loba** | Scorekeeper for the La Loba card game: players, hands, eliminations and rejoins, dealer rotation, perfect-cut bonuses (-5 / -10), scores read aloud, game timers and a winner celebration. |
| **Truco** | Scorekeeper for Truco in 1v1, 2v2 or 3v3 to 18 or 30 points: teams and seating order, rotating dealer, matchstick board split into malas and buenas, live games list, history, ranking and per-player stats. |
| **Finanzas** | Private personal finances per user: incomes and expenses with categories, amounts in pesos with cents, date and time, payment method (cash or transfer with wallet), recipient and receipt photo. Summary by month, week, day range or all time with balance, pie/bar charts, comparison against any other period and Excel export. |
| **Darts** | 501 and Cricket: throw-by-throw entry, undo, automatic turn advance, reopening finished games and player stats. |
| **Auth & Profile** | Email and Google sign-in, user profile, and admin-only writes for the game modules. |

Shared across modules: realtime boards, instant hand commits saved in the background with a single atomic write, and "correct last hand" (finished games only within 10 minutes).

## Tech stack

**Frontend**
- [Flutter](https://flutter.dev) 3.50.1, pinned with [fvm](https://fvm.app) (`frontend/.fvmrc`)
- State management: [flutter_bloc](https://bloclibrary.dev) (BLoC and Cubit), `bloc_concurrency`
- Dependency injection: `get_it`
- Media and audio: `cached_network_image`, `image_picker`, `flutter_tts`, `audioplayers`
- Charts and export: `fl_chart`, `excel`, `share_plus`
- Testing: `flutter_test`, `bloc_test`, `mockito`, `fake_cloud_firestore`

**Backend (Firebase)**
- Cloud Firestore: data and realtime streams
- Firebase Auth: email and Google sign-in
- Firebase Storage: article images and finance receipts
- Security rules and indexes in `backend/`, tested with `@firebase/rules-unit-testing` on the Firebase emulators

## Architecture

The app follows **Clean Architecture**, organized by feature (screaming architecture):

```
frontend/lib/
├── config/        # routes, theme
├── core/          # shared widgets, errors, navigation, celebration
└── features/
    └── <feature>/
        ├── domain/        # entities, repository contracts, use cases, pure rules
        ├── data/          # models, Firestore / local data sources, repository implementations
        └── presentation/  # BLoCs / Cubits, pages, widgets
```

- The domain layer has no Flutter or Firebase dependencies. Game rules (scoring, dealer rotation, timing) are pure services covered by unit tests.
- Pages are thin. State and side effects live in BLoCs / Cubits.

More detail in [`DocsV2/`](./DocsV2/) and [`docs/APP_ARCHITECTURE.md`](./docs/APP_ARCHITECTURE.md).

## Getting started

Requirements: fvm, the Android SDK and a Firebase project (see [`backend/README.md`](./backend/README.md)).

```bash
cd frontend
fvm install
fvm flutter pub get
fvm flutter run
```

> Use `fvm flutter`, not a global `flutter`. A different SDK version fails to resolve dependencies.

### Tests

```bash
# App
cd frontend && fvm flutter test

# Firestore and Storage rules (Firebase emulators)
cd backend && npm install && npm run test:rules
```

### Build an APK

```bash
frontend/build_apk.bat
```

## Versioning and releases

The app version lives in `frontend/pubspec.yaml` and follows [Semantic Versioning](https://semver.org) (`MAJOR.MINOR.PATCH+BUILD`). Every release gets an entry in [`CHANGELOG.md`](./CHANGELOG.md), a `vX.Y.Z` tag on `main` and a GitHub Release with its notes. Commits follow [Conventional Commits](https://www.conventionalcommits.org).

## Author

**Exequiel Vega** · [github.com/osobuxs](https://github.com/osobuxs)

Design, development and maintenance of the app and every module.

## License

Copyright © 2026 Exequiel Vega. All rights reserved. See [`LICENSE`](./LICENSE).
