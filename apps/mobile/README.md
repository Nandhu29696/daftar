# Daftar app (Flutter: Android, iOS, Web)

Screens follow the design canvas "Daftar App Screens". The app talks to the API in
the **daftar-api** repository
(https://github.com/Nandhu29696/daftar-api) and signs in with Supabase.

## Run

```sh
flutter run -d chrome \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000 \
  --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_ANON_KEY=ANON_KEY_FROM_SUPABASE_STATUS
```

Without the Supabase values the app opens on the sign-in screen and explains what is missing.
The anon key is public by design; never pass a service-role key to the app.

## Check

```sh
dart format lib test && flutter analyze && flutter test
```

**Windows:** the project folder name contains an em dash (—), which crashes the Dart analysis
server. Map the repo to a plain drive letter first and run the commands from there:

```powershell
subst X: "D:\project\AI Modules\Dubai AI Agent competition\Daftar — Personal AI Agent for UAE Life Admin"
cd X:\apps\mobile
```
(`subst X: /D` removes the mapping.)

## Layout

| Folder | What |
|---|---|
| `lib/app` | Config (`--dart-define`), theme from the design, routing with the sign-in redirect |
| `lib/data` | API client (`DaftarApi`), sign-in (`AuthService`), models |
| `lib/features` | One folder per screen: auth, home, documents, add, plan, family, privacy |
| `test` | Widget tests with a fake API and fake sign-in (no network) |

Not built yet: on-device reading (D-072), Arabic strings and RTL (D-058), bundled
IBM Plex Sans Arabic font (D-058), push notifications (D-051).
