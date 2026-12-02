# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the app version in `frontend/pubspec.yaml` follows [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH+BUILD`).

## Release process

1. Bump `version:` in `frontend/pubspec.yaml` (increase `+BUILD` on every release).
2. Add a section to this file.
3. Commit, then tag `vMAJOR.MINOR.PATCH` on `main` and push the tag.
4. Build the APK with `frontend/build_apk.bat` (Flutter pinned in `frontend/.fvmrc`).

## [1.7.0] - 2026-12-02

### Added

- Finanzas: cashback on expenses. Check "Me devolvieron plata (cashback)" and list who paid you back and how much (add as many people as needed). The expense keeps what you paid, and the balance, categories, payment methods and wallets count only what you really spent. The detail screen shows what you paid and each reimbursement, and the Excel export adds "Reintegrado" and "Neto" columns.

### Security

- Firestore rules accept the optional `reimbursements` list on expenses (up to 20 entries).

## [1.6.0] - 2026-12-01

### Added

- Swipe sideways to change tabs in La Loba, Dardos, Truco and Finanzas (the bottom bar follows); each tab keeps its state.
- Finanzas: "Débito" payment method for expenses. Like transfers, it requires a wallet; the summary and the Excel export show cash, transfer and debit, plus transfers and debit per wallet.
- Finanzas: receipts are saved on the phone and flagged as pending upload, so they can be seen right away without Firebase Storage. "Subir comprobantes" in the settings screen (with a pending counter) uploads them later and frees the local copy.

### Changed

- Finanzas: the receipt is no longer uploaded automatically when saving an expense.

### Security

- Firestore rules: expenses accept `debit` as payment method (with a required wallet) and an optional boolean `receiptPending`. Requires `firebase deploy --only firestore:rules`.

## [1.5.1] - 2026-11-29

### Fixed

- Noticias: opening the section no longer stays on "Cargando noticias..." forever. The initial state starts as loading, so the page never requested the first page (bug present since 1.1.0).

## [1.5.0] - 2026-11-29

### Added

- Finanzas: new module, only for signed-in users; each user sees only their own data.
- Finanzas: Ingresos and Egresos tabs with a period filter (month, week, day range or all time), total of the filter and a `+` button.
- Finanzas: movement form with an amount mask (thousands added automatically, always two decimals, stored as integer cents), category, description and "use current date and time" (or pick date and time; no future dates).
- Finanzas: expenses also have payment method (cash or transfer), wallet for transfers, optional recipient and optional receipt photo (camera or gallery).
- Finanzas: gear screen to create, edit and delete income categories, expense categories (name and color) and wallets.
- Finanzas: movement detail with edit and delete.
- Finanzas: Resumen tab, defaulting to the current month, with incomes, expenses and balance, comparison against the previous or any chosen period, pie/bar chart per category, per-category table, spend by payment method and wallet, and Excel export of the current view.
- Finanzas: instant saving that keeps working offline and syncs in the background.

### Security

- Firestore rules: `users/{uid}/finance_*` is readable and writable only by its owner, with schema validation. Requires `firebase deploy --only firestore:rules`.
- Storage rules: `users/{uid}/finance_receipts` is private to its owner, JPEG/PNG up to 5 MB. Requires `firebase deploy --only storage`.

## [1.4.0] - 2026-11-29

### Changed

- Flutter SDK upgraded from 3.32.8 to 3.50.1 (Dart 3.14), still pinned with fvm (`frontend/.fvmrc`).
- Android build upgraded to Android Gradle Plugin 9.3.1, Gradle 9.5.0, Kotlin 2.4.20 and Java 17.
- Dependencies refreshed to the latest versions compatible with the current constraints.
- `build_apk.bat` and `tool/build_apk.dart` now build with `fvm flutter`.

### Removed

- The unused Floor (SQLite) database inherited from the starter. Favorites were already stored in Firestore, so no feature is lost.

## [1.3.0] - 2026-11-29

### Added

- La Loba: perfect-cut bonuses (-5 / -10) per hand, both can be claimed at once.
- La Loba: knock out a player in one tap (exactly the points that take them out).
- La Loba: scores are read aloud, and the game shows elapsed and last-hand times.
- La Loba: winner celebration with fireworks and applause when a game finishes.
- Truco: realtime list of games in progress, seat slots per team, optional player email and "Volver a jugar" with the finished game's setup.
- Core: module icons on the dashboard and section navigation in the shared scaffold.

### Changed

- Truco: the history tab was removed from the module's bottom navigation.
- Dashboard: modules open on top of the dashboard instead of replacing it.

## [1.2.0] - 2026-10-28

### Added

- Truco: new module with its own player registry (admin-only writes).
- Truco: create a game with the `+` button: mode (1v1, 2v2, 3v3), target 18 (9 + 9) or 30 (15 + 15), game name, team names, players per team, first dealer and seating order.
- Truco: the play page shows the table with each player's seat, who deals and who is mano; the dealer rotates one seat per hand.
- Truco: the board draws the points as matchsticks grouped in fives, split into malas and buenas.
- Truco: points are entered with − / + buttons only (starting at 0, never negative, capped at what the team needs to win) and Confirmar.
- Truco: instant save in the background, realtime board, correct the last hand (finished games only within 10 minutes).
- Truco: history, ranking (a win counts for every member of the winning team) and per-player detail.

### Security

- Firestore rules: only the admin can write `truco_participants`, `truco_games` and their hands (deployed).

## [1.1.0] - 2026-10-28

### Added

- La Loba: realtime board — every viewer sees new scores without reloading.
- La Loba: closing a hand is instant; it is saved in the background in a single atomic write.
- La Loba: "Corregir última mano" lets the admin fix the previous hand with its scores prefilled. Finished games can be corrected only within 10 minutes.
- La Loba: the rejoin score is stored per hand and shown as `(N)` under the orange rejoin total.
- Flutter SDK pinned to 3.32.8 with fvm (`frontend/.fvmrc`).

### Fixed

- La Loba: dealer rotation no longer freezes after the mano is eliminated.
- La Loba: a missing participant document no longer makes the hand commit fail.
- La Loba: joining mid-game no longer writes the entry total into the previous hand.
- La Loba: analyzer warnings, including `BuildContext` use across async gaps.

### Security

- Firestore rules: only the admin can write La Loba participants, games and hands. Requires `firebase deploy --only firestore:rules`.

### Changed

- La Loba: removed unused repository methods and sped up history loading.

## [1.0.2] - 2026-06

Earlier releases (1.0.0 – 1.0.2) predate this changelog.
