# App environments

Pick one file when running or building; nothing in the code changes.

First time: copy the templates and fill in the keys (the copies are ignored by git).

```sh
cp env/local.example.json env/local.json   # key: PUBLISHABLE_KEY from `npx supabase status`
cp env/uat.example.json env/uat.json       # key: Supabase dashboard -> API Keys -> publishable
```

```sh
flutter run -d chrome --dart-define-from-file=env/local.json
flutter build apk --release --dart-define-from-file=env/uat.json
```

| File | API | Supabase |
|---|---|---|
| `local.json` | API on this PC (`127.0.0.1:8000`; phone over USB with `adb reverse`) | `npx supabase start` |
| `uat.json` | API on the VPS: `https://api.daftar.sugas-aitech.in` | hosted project `yczqqqyypyictlvdncgv` |

Only public values belong here: the Supabase **publishable** (anon) key is meant to ship inside
apps; row-level security protects the data. Never put a secret or service-role key in these files.
The local key is the Supabase CLI's demo key, the same on every computer.

`WEB_BASE_URL` is the address of the web app. It also serves the privacy policy and terms
(`web/privacy.html`, `web/terms.html`, D-086), which the phone app links to from Register and
Privacy. Leave it empty and the phone app hides those links; the web build always uses its own
address.

`GOOGLE_WEB_CLIENT_ID` is the Google OAuth "Web application" client ID (public). Set it to show
"Continue with Google"; see docs/GOOGLE_SIGN_IN.md.
