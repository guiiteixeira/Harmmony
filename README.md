# Harmmony

Flutter app to search songs on YouTube, add them to shared playlists and
play the queue — built in September 2020 by Guilherme Teixeira, Bruno
Jahel and Gabriel Fernandes, and revived in 2026 with minimal changes:
same screens, same Portuguese copy, same Firebase schema, modern
toolchain, plus a demo mode.

## Features

- Splash, login and register (Firebase Auth; display name in the
  Firestore `user` collection)
- Search songs on YouTube (YouTube Data API v3) and add a result to one
  of your playlists — or to a friend's playlist by typing its code
- My Playlists: create playlists, copy a playlist's code to share it
- Player: plays the playlist queue in order, advancing automatically and
  wrapping back to the first song; the current position (`nextSong`) is
  saved, so reopening a playlist resumes where it left off
- Settings: font size (Normal/Aumentada) and theme (Colorido/Dark),
  persisted locally
- **Demo mode**: seeded playlists with real YouTube videos, search over a
  seeded catalog, everything persisted locally — no account, no Firebase,
  no YouTube API key needed

## Stack

- Flutter 3.50 / Dart 3.14 (null safety)
- Firebase: Auth, Cloud Firestore (`user`), Realtime Database
  (`Playlists/<id>` with `name`, `user`, `nextId`, `nextSong`,
  `creationDate`, `queue` — field names preserved from 2020)
- `youtube_player_flutter` 11 for playback, `http` for the YouTube Data
  API search, `shared_preferences` for settings and demo data

## Running

Demo mode first — it needs no configuration at all:

```sh
flutter pub get
flutter run --dart-define=DEMO_MODE=true
```

Or just `flutter run` and tap **Entrar em modo demo** on the login
screen. In demo mode, search filters a seeded catalog (try "queen", or
search empty to list everything) and playlists you create/edit are kept
on the device.

### Firebase mode

1. Create (or reuse) a Firebase project and register an Android app with
   package name **`com.example.flutter.harmmony`** — that is the
   `applicationId` in `android/app/build.gradle.kts`, and it matches the
   client already present in the committed
   `android/app/google-services.json`. If you use a new project, download
   its `google-services.json` and replace that file (unedited) at
   `android/app/google-services.json`. For iOS, add
   `GoogleService-Info.plist` to `ios/Runner/` (bundle id
   `com.example.Harmmony`); until then iOS runs in demo mode and the
   login screen explains why.
2. In the Firebase console enable **Authentication → Email/Password**,
   **Cloud Firestore** and **Realtime Database**.
3. Firestore rules must let a signed-in user read/write their own
   `user/<uid>` document; Realtime Database rules must let signed-in
   users read/write under `Playlists` (adding a song to a friend's
   playlist by code reads and writes that playlist node). Tighten to
   taste — the 2020 app assumed permissive rules.
4. YouTube search needs your own YouTube Data API v3 key, passed at
   run/build time (never committed):

   ```sh
   flutter run --dart-define=YOUTUBE_API_KEY=<your-key>
   ```

   Without it, search shows a clear "chave não configurada" message and
   everything else (including playback) still works.

> ⚠️ The 2020 code hardcoded a YouTube API key in
> `lib/services/youtube_service.dart`. It was removed from the code, but
> it remains in git history, and the same value is the Firebase API key
> in the committed `google-services.json` — **restrict that key in
> Google Cloud** (API restrictions) and use a separate, restricted key
> for YouTube search before relying on it.

## Tests

```sh
flutter analyze
flutter test
```

35 tests: Playlist/Video models (including the queue-overflow
regression from the last 2020 commit), demo repository persistence and
search, YouTube service parsing with a fake HTTP client, launch-mode
routing, and widget smoke tests (login/demo entry, empty-playlist
player).

## Revival notes (2026)

Minimal changes only — original stack, screens and texts preserved.
What had to change to build/run on current Flutter:

- Dart null safety; package renamed `Harmmony` → `harmmony`
- Current Firebase packages (`firebase_core` 5, `firebase_auth` 7,
  `cloud_firestore` 7, `firebase_database` 13 — the database package
  needed the 13 line to resolve against `firebase_core` 5)
- Android: Kotlin DSL Gradle files (AGP 9.3.1, Kotlin 2.4.20, Gradle
  9.5, same as the Be The Hero revival), `jcenter()` gone, namespace and
  `applicationId` unified to `com.example.flutter.harmmony` (the one the
  committed `google-services.json` covers; the manifest previously said
  `com.example.Harmmony` and `MainActivity` lived under
  `com/example/SejaUmHeroi`), `INTERNET` permission added to the main
  manifest (release builds need it for Firebase/YouTube), light/night
  launch themes from the current template
- iOS deployment target 8.0 → 15.0 (Firebase / youtube_player minimum)
- `rflutter_alert` (unmaintained) replaced with a Material dialog keeping
  the same copy; `RaisedButton`/`FlatButton`/`WillPopScope`/
  `setEnabledSystemUIOverlays` migrated to their current equivalents;
  the power button now calls `SystemNavigator.pop()` instead of
  `exit(1)`
- Registration no longer queries Firestore for a duplicate email before
  creating the account (strict rules reject that unauthenticated query);
  Firebase Auth's `email-already-in-use` is mapped to the same message
- **Queue bug fixed**: the player incremented `nextSong` before indexing
  the queue, crashing when it was already the last song (or the only
  song) — the "erro de id maior que o tamanho da fila" from the last
  2020 commit. `nextSong` is now normalized/wrapped, opening an empty
  playlist explains instead of crashing, and a regression test covers
  it
- Hardcoded YouTube API key removed (see the warning above);
  `fetchVideoById` now queries `/youtube/v3/videos` instead of the
  wrong endpoint
- `.vs/` removed from the repo and gitignored; template README replaced
  with this one; CI workflow (analyze + test) prepared — see the pull
  request for how to add it if it is not in the repo yet

Not verified during the revival: native Android/iOS builds (no Android
SDK/Xcode in the revival environment), live Firebase, and live YouTube
search/playback. `flutter analyze` is clean and the full test suite
passes.
