# Phase 4 setup — Google login

Google sign-in uses the **native ID-token flow**: the app shows
Google's own account chooser (`google_sign_in` package), receives an
ID token, and hands it to Supabase (`signInWithIdToken`). No browser
redirect is involved on Android/iOS.

Everything here is free. The only secret is the Google **client
secret**, which goes **only** into the Supabase dashboard — never
into the app, GitHub, or chat. Client IDs are identifiers, not
secrets, and are passed to the app locally via `--dart-define`.

You need three OAuth clients in one Google Cloud project:

| Client | Used for |
| --- | --- |
| **Web application** | Supabase provider config + the app's `serverClientId` (ID-token audience) |
| **Android** | Lets Android verify the app (package name + SHA-1) |
| **iOS** | Lets iOS verify the app (bundle ID) |

---

## A. Google Cloud Console

1. Go to <https://console.cloud.google.com>, create a project
   (e.g. `ai-money-management`). No billing account is needed for
   OAuth sign-in.
2. **APIs & Services → OAuth consent screen** (Google Auth Platform):
   - User type: **External**
   - App name: `AI Money Management`, support email: yours
   - Scopes: only `openid`, `email`, `profile` (the defaults).
     Do not add sensitive/restricted scopes — they trigger a long
     Google verification review.
   - While the app is in **Testing** publishing status, only
     accounts you add under **Test users** can sign in. Add your
     own Google account(s). Before public launch, publish the app
     (Publishing status → **Publish app**); with only basic scopes
     this does not need verification.
3. **APIs & Services → Credentials → Create credentials → OAuth
   client ID**, three times:
   - **Web application** — name it e.g. `Supabase Web`. Under
     *Authorized redirect URIs* add your Supabase callback:
     `https://YOUR-PROJECT-REF.supabase.co/auth/v1/callback`
     Save the **Client ID** and **Client secret**.
   - **Android** — package name `com.ahmed.ai_money_management`,
     SHA-1 fingerprint of your signing key (see step B).
   - **iOS** — bundle ID `com.ahmed.aiMoneyManagement`. Save the
     iOS **Client ID** and its **reversed** form
     (`com.googleusercontent.apps.…`) shown in the console / plist
     download.

## B. Android SHA-1 fingerprint (Windows)

Debug key (what `flutter run` uses on your phone now):

```powershell
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

Copy the **SHA1** line into the Android OAuth client. (If `keytool`
is not found, it ships with the JDK/Android Studio — or run
`cd android; .\gradlew signingReport` in the project and read the
`SHA1:` line under the debug variant.)

Later, before release: add a second Android OAuth client (or extra
SHA-1) for your **release** keystore, and if you use Play App
Signing, also the SHA-1 shown in Play Console → App integrity.
A wrong/missing SHA-1 is the classic cause of Android error 10
(`DEVELOPER_ERROR`) — the app now reports it as a configuration
error instead of blaming your connection.

## C. Supabase dashboard

1. **Authentication → Providers → Google**: enable it.
2. **Client ID**: paste the **Web** client ID.
   **Client secret**: paste the Web client secret (dashboard only).
3. **Authorized Client IDs**: add all three client IDs, comma
   separated (Web, Android, iOS). This lets Supabase accept ID
   tokens issued for any of them.
4. Turn ON **Skip nonce check** (required for native iOS Google
   sign-in with `google_sign_in`).
5. **Authentication → Settings** (or Configuration): enable
   **Allow manual linking** — required for Profile → Connected
   sign-in methods → Connect Google while signed in with email.
   Automatic linking needs no setting: signing in with Google using
   the **same verified email** as an existing email account lands
   in the same Supabase user automatically. Keep email confirmation
   ON — verified emails are what make automatic linking safe.
6. Redirect URLs stay as in Phase 3
   (`com.ahmed.aimoneymanagement://login-callback`); native Google
   sign-in does not use them, email links still do.

## D. iOS values (only needed to test on iPhone)

In `ios/Flutter/Debug.xcconfig` **and** `Release.xcconfig`, replace
the two placeholders with your iOS client values:

```
GOOGLE_IOS_CLIENT_ID = 1234567890-xxxx.apps.googleusercontent.com
GOOGLE_IOS_REVERSED_CLIENT_ID = com.googleusercontent.apps.1234567890-xxxx
```

`Info.plist` already references these variables (`GIDClientID` +
URL scheme) alongside the existing auth deep-link scheme. Android
needs no manifest changes for `google_sign_in` 7.x (Credential
Manager).

## E. Run locally

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-WEB-CLIENT-ID.apps.googleusercontent.com --dart-define=GOOGLE_IOS_CLIENT_ID=YOUR-IOS-CLIENT-ID.apps.googleusercontent.com
```

Real values only on your machine; full restart after changing
defines (hot reload cannot pick them up). Without
`GOOGLE_WEB_CLIENT_ID` the Google buttons show the honest
"not connected yet" state and guest mode is unaffected.

## F. How account linking behaves

- **Same email**: you already have an email account
  `you@gmail.com` (verified). Continue with Google using the same
  Google account → Supabase automatically links the Google identity
  to the **same user**. One account, two sign-in methods, no
  duplicate profile.
- **Different email**: sign in with email first, then Profile →
  Connected sign-in methods → **Connect** next to Google. This uses
  manual linking (step C5 must be on).
- **Disconnect** appears when Google is connected *and* another
  method remains. The last sign-in method can never be removed.
- **Age gate**: Google does not share date of birth, so after a
  first Google sign-in with no date of birth on file, the app asks
  once (18+). Under-18 answers sign the account out (the account is
  not deleted automatically). Email accounts that already declared
  a date of birth never see this. If the profile check cannot run
  (offline, migration 08 not applied yet), the app does not lock
  you out — it asks on a later launch instead.

## G. Test checklist

1. Fresh Google sign-in (new Google account, added as test user):
   account chooser → signed in → date-of-birth screen → enter adult
   DOB → app opens. Profile shows Google connected.
2. Sign out → Continue with Google again → account chooser appears
   (not silent reuse) → signed in, **no** DOB screen this time.
3. Same-email linking: sign out, Continue with Google using the
   same email as your Phase 3 email account → lands in the same
   account. Verify in Dashboard → Authentication → Users: still
   **one** user, with email + Google identities.
4. Manual linking: sign in with email → Profile → Connected
   sign-in methods → Connect Google (different Google email) →
   shows Connected. Disconnect → Google removed, email still works.
5. Cancel: open the Google chooser, back out → returns silently,
   no error dialog.
6. Under-18 DOB on a fresh Google account → signed out with the
   18+ message.

## H. Troubleshooting

- **Error 10 / DEVELOPER_ERROR / "not configured correctly"**
  (Android): SHA-1 or package name in the Android OAuth client
  does not match the build you are running (debug vs release key),
  or `GOOGLE_WEB_CLIENT_ID` is not the **Web** client ID. Re-check
  step B and the run command.
- **403 access_denied / "app is in testing"**: your Google account
  is not in OAuth consent screen → Test users, or publish the app.
- **"Manual linking is not enabled"**: step C5.
- **Google button says "not connected yet"**: the run command is
  missing `--dart-define=GOOGLE_WEB_CLIENT_ID=…` (or still has the
  placeholder), or you hot-reloaded instead of restarting.
- **iOS sign-in fails immediately**: `GIDClientID`/reversed URL
  scheme placeholders not replaced (step D), or Skip nonce check
  off (step C4).
- Debug builds print `[auth] signInWithGoogle failed: googleCode=…`
  / `code=…` in the terminal — copy that line when reporting a
  problem. Never send the client secret or anon key.
