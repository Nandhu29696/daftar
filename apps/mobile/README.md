# Daftar app (Flutter: Android, iOS, Web)

Screens follow the design canvas "Daftar App Screens". The app talks to the API in
the **daftar-api** repository
(https://github.com/Nandhu29696/daftar-api) and signs in with Supabase.

## Run

```sh
flutter run -d chrome --dart-define-from-file=env/local.json
```

The environment files (`env/local.json`, `env/uat.json`) are explained in
[env/README.md](env/README.md).

Without the Supabase values the app opens on the sign-in screen and explains what is missing.
The anon key is public by design; never pass a service-role key to the app.

## Check

```sh
dart format lib test && flutter analyze && flutter test
```


## Layout

| Folder | What |
|---|---|
| `lib/app` | Config (`--dart-define`), theme from the design, routing with the sign-in redirect |
| `lib/data` | API client (`DaftarApi`), sign-in (`AuthService`), models |
| `lib/features` | One folder per screen: auth, home, documents, add, plan, family, privacy |
| `test` | Widget tests with a fake API and fake sign-in (no network) |

Not built yet: on-device reading (D-072), Arabic strings and RTL (D-058), bundled
IBM Plex Sans Arabic font (D-058), push notifications (D-051).
