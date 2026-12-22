# Release guide: Google Play

Do the parts in order. Commands run from the project folder on a Mac.

## 1. Before you build

- [ ] Every file in `supabase/migrations` has been run, oldest first
- [ ] Both functions are deployed: `supabase functions deploy start-ride` and `supabase functions deploy delete-account`
- [ ] Privacy, Terms and Community rules pages are online, with every blank in `docs/release/site-details.json` filled in (see `website/README.md`)
- [ ] `lib/core/config/links.dart` has your real pages and a mailbox you read
- [ ] `in.kemchometro.app` is the app ID you want. It can never change after the first upload
- [ ] Flutter and Android Studio are installed, and `flutter doctor` shows no Android problems
- [ ] `env.json` exists with your project's **anon or publishable** key, never the service role key:

```json
{
  "SUPABASE_URL": "https://YOUR-PROJECT.supabase.co",
  "SUPABASE_ANON_KEY": "YOUR-ANON-KEY"
}
```

## 2. Create the upload key (once)

```bash
mkdir -p ~/keys
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" \
  -genkeypair -v -keystore ~/keys/kem-cho-metro-upload.jks \
  -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload
cp android/key.properties.example android/key.properties
```

Fill in `android/key.properties`. Use the full path to the keystore. With PKCS12 both passwords are the same.

**Back up the keystore and its password now**, in a password manager and one other safe place. Neither belongs in Git.

**Play App Signing:** accept it when you create the first release. Google then holds the key that signs what people install, and yours only proves the upload is from you. If you lose the upload key, you can ask Google to reset it.

## 3. Build

```bash
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build appbundle --release --dart-define-from-file=env.json
```

The same build with separate values:

```bash
flutter build appbundle --release \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

The file is `build/app/outputs/bundle/release/app-release.aab`.

**Check the size**

```bash
ls -lh build/app/outputs/bundle/release/app-release.aab
flutter build appbundle --release --analyze-size \
  --target-platform android-arm64 --dart-define-from-file=env.json
```

The bundle is larger than what people download. After uploading, see the real figure in the Play Console under App size. The second command is only for analysis, so run the normal build again before you upload.

**Check the signature**

```bash
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" \
  -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

The owner must be the name you entered, not "Android Debug".

**For every later upload**, raise the number after `+` in `pubspec.yaml`, for example `1.0.0+2`.

## 4. Closed test

Personal developer accounts created after 13 November 2023 need at least 12 testers who stay opted in for 14 days in a row before applying for production.

1. Create the app in the Play Console and complete App content, using `play-console-answers.md`.
2. Add the store listing, using `store-listing.md`.
3. Go to Testing > Closed testing and create a track.
4. Add testers by email list or Google Group. Invite 15 to 20, because some will leave.
5. Upload the `.aab`, add release notes and send it for review.
6. Once approved, share the opt-in link. Each tester must open it, tap **Become a tester**, and install from Google Play.
7. Check that at least 12 are opted in. The 14 days count only while 12 or more stay in.
8. Ask testers to use the app several times. Google asks how engaged they were.
9. Keep notes on feedback and fixes. Upload at least one update.
10. After 14 days, choose **Apply for production** on the Dashboard and answer from your notes.

### WhatsApp message for testers

> Kem cho! 👋 I've built Kem Cho Metro, an app to chat and play with other Ahmedabad Metro riders. Can you help me test it?
>
> You need an Android phone, a Google account, and to be 18+.
> It takes 2 minutes to join. Please keep it installed for 14 days and open it a few times.
>
> Send me your Gmail address and I'll send you the link. If you ride the East-West line, even better! 🚇

## 5. Final check on a real phone

Install from the closed test link, not from your computer. Use two phones and two accounts, A and B.

**First run**
- [ ] The icon and splash look right in light and dark mode
- [ ] The data notice shows once
- [ ] Terms, Privacy Policy and Community rules open real pages
- [ ] Sign up, confirm the email, log in

**Two accounts**
- [ ] A and B check in to the same station and see each other
- [ ] Friend request, accept and private messages work both ways
- [ ] Tic-tac-toe works to the end, and with one player leaving
- [ ] A blocks B: neither sees the other
- [ ] A reports B: the report appears in Supabase
- [ ] A turns on Ride quietly: B no longer sees A

**At a station**
- [ ] "I'm on the metro" opens the ride room on the platform and at each entrance
- [ ] Away from a station it explains that you are too far
- [ ] The room closes after 45 minutes

**Phone conditions**
- [ ] Airplane mode: each screen shows a message and Retry, then recovers
- [ ] Airplane mode while sending a message: nothing is lost silently
- [ ] Low battery with Battery Saver on: check-in and chat still work
- [ ] Rotate: a phone stays in portrait and nothing resets
- [ ] Deny location: a clear message, and the rest of the app works
- [ ] Deny location twice: the button opens phone settings
- [ ] Approximate location only: a clear message
- [ ] Expired session: delete a test user in Supabase, reopen the app, and it returns to Login
- [ ] Largest font size: text is readable and buttons are reachable
- [ ] Phone call or app switch in the middle of a chat: it resumes

**Last**
- [ ] Delete account works, and the same login no longer does
- [ ] Supabase shows no rows left for that user
