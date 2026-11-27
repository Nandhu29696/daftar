# Google sign-in setup (D-047)

The app code is ready. "Continue with Google" appears once `GOOGLE_WEB_CLIENT_ID` is set in
`apps/mobile/env/*.json`. These steps create the Google side and connect it to Supabase.

How it works: on a phone, Google's account sheet returns an ID token, which the app hands to
Supabase (`signInWithIdToken`, with a nonce). On the web, Supabase sends the browser to
Google and back. Either way Supabase creates the account, and the sign-up trigger names the
"self" person from the Google profile.

## Use one Google Cloud project: `daftar-ai-agent`

That is the Firebase project. It already has a **Web application** client that Firebase created
(`986624025901-13tk…apps.googleusercontent.com`). The Android client must be in the same
project as that Web client.

The file `client_secret_466328087347-….json` (now in `api\secrets\`) belongs to a different
project (`daftar-ai-agent-project`). It is an "installed" client with no secret, so it isn't
used. Delete that client, or the whole project, if nothing else needs it.

## 1. OAuth consent screen

Google Cloud Console → project **daftar-ai-agent** → Google Auth Platform (APIs & Services →
OAuth consent screen):

| Field | Value |
|---|---|
| App name | Daftar |
| User support email | your email |
| App logo | `apps/mobile/assets/brand/icon.png` (optional; a logo needs Google's review) |
| Audience | External; while in Testing, add your test Google accounts as test users |
| Scopes | `openid`, `email`, `profile` only (no review needed) |
| App home page | the web app address (D-046) |
| Privacy policy | `<web app address>/privacy.html` (D-086) |
| Terms of service | `<web app address>/terms.html` |
| Authorized domains | `supabase.co`, plus the web app's domain |

To publish (leave Testing), the home page and privacy policy must be live on HTTPS.

## 2. Android client (package + SHA-1)

Credentials → Create credentials → OAuth client ID → **Android**:

| Field | Value |
|---|---|
| Package name | `ae.daftar.daftar` |
| SHA-1 (debug key on the dev PC) | `29:98:31:CD:CC:54:E9:6B:AF:6A:90:E4:A9:0E:75:12:38:07:D1:AA` |

Release builds are currently signed with the debug key (`android/app/build.gradle.kts`), so this
SHA-1 also covers the APK we hand out for testing. Before the Play Store, create an upload key
and add **two more Android clients**: one with the upload key's SHA-1, and one with the
**App signing** SHA-1 from Play Console → Setup → App integrity.

To read a SHA-1 again:

```
keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

Also add the SHA-1 in Firebase console → Project settings → Your apps → Android app. That keeps
`google-services.json` in step; download it again afterwards.

## 3. Web client: redirect URI and secret

Credentials → the **Web client** (auto created by Google Service):

- Authorized JavaScript origins: `http://localhost:5000` (local web build) and the web app address.
- Authorized redirect URIs: `https://yczqqqyypyictlvdncgv.supabase.co/auth/v1/callback`
- Copy its **Client ID** and **Client secret** for step 4. The secret goes only into Supabase,
  never into the app or git.

## 4. Supabase

Dashboard → Authentication → Sign In / Providers → **Google** → Enable:

| Field | Value |
|---|---|
| Client IDs | `<web client id>,<android client id>` (web first, comma-separated) |
| Client Secret | the Web client's secret |
| Skip nonce checks | **off** (the app sends a nonce) |

Then Authentication → URL Configuration → Redirect URLs must include
`ae.daftar.daftar://auth-callback` and the web app address (already listed in runapp.txt step 5).

## 5. App settings

In `apps/mobile/env/local.json` and `uat.json`:

```json
"GOOGLE_WEB_CLIENT_ID": "986624025901-13tk….apps.googleusercontent.com"
```

The client ID is public; the secret is not needed in the app. For iOS later, also add
`GOOGLE_IOS_CLIENT_ID` and the reversed client ID as a URL scheme in `Info.plist`.

## 6. Check

1. `flutter run --dart-define-from-file=env/local.json` on the phone → Sign in → **Continue with Google**.
2. Pick a test account. You land on Home, greeted by your Google first name.
3. Supabase → Authentication → Users shows the user with provider `google`.

If it fails with `DEVELOPER_ERROR` / code 10, the package name or SHA-1 doesn't match an Android
client in the **same** project as the Web client ID.
