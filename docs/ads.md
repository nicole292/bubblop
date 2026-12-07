# Ads (Google AdMob)

Bubblop is free and earns from ads on Android and iOS. The code is in
`app/lib/services/ads.dart`; the rules for when ads show are in docs/rules.md (section "Ads").

Right now every build uses **Google's test ads**. They always load and show a "Test Ad" label, but
they never pay. Before a release that should earn money, the studio needs its own AdMob IDs.

## 1. Create the AdMob account (studio owner)
1. Go to https://admob.google.com and sign in with the studio Google account
   (elishakov.studio@gmail.com).
2. Fill in the payment profile (name, address, tax info). Payments go to this profile.
3. **Apps → Add app** twice:
   - Android: "Yes, it's listed" → search Bubblop (or add it unlisted first and link later).
   - iOS: same.
4. Each app gets an **App ID** like `ca-app-pub-1234567890123456~1234567890` (note the `~`).
5. In each app, **Ad units → Add ad unit**, three times:
   | Ad unit | Format | Name it |
   |---|---|---|
   | Banner | Banner | `bubblop-banner` |
   | Interstitial | Interstitial | `bubblop-between-rounds` |
   | Rewarded | Rewarded | `bubblop-reward` (reward: 1 × "reward"; the game decides what it gives) |
   Each unit ID looks like `ca-app-pub-1234567890123456/1234567890` (note the `/`).
6. In each app's **Settings → Blocking controls → Sensitive categories** you can block more, but
   the game already asks only for **G-rated** ads.

## 2. Consent message (needed for EU/UK players)
**Privacy & messaging → GDPR → Create message**:
- Pick both apps, language English, add the privacy policy URL.
- Publish it. The game shows it automatically on first launch where needed, and Settings gets a
  **Privacy choices** button so players can change their answer.

**Privacy & messaging → IDFA explainer (iOS) → Create message** and publish it. This shows a short
explanation and then Apple's "Allow tracking?" question. Without it the game never asks, and iOS ads
are simply less personal (that is allowed).

## 3. Put the real IDs into the app
App IDs (one-time edit, then commit):
- Android: `app/android/app/src/main/AndroidManifest.xml`, the
  `com.google.android.gms.ads.APPLICATION_ID` value.
- iOS: `app/ios/Runner/Info.plist`, the `GADApplicationIdentifier` value.

Ad unit IDs are passed when building, so test builds keep test ads:
```
flutter build appbundle --release ^
  --dart-define=ADMOB_ANDROID_BANNER=ca-app-pub-XXXX/BBBB ^
  --dart-define=ADMOB_ANDROID_INTERSTITIAL=ca-app-pub-XXXX/IIII ^
  --dart-define=ADMOB_ANDROID_REWARDED=ca-app-pub-XXXX/RRRR

flutter build ipa --release \
  --dart-define=ADMOB_IOS_BANNER=ca-app-pub-XXXX/BBBB \
  --dart-define=ADMOB_IOS_INTERSTITIAL=ca-app-pub-XXXX/IIII \
  --dart-define=ADMOB_IOS_REWARDED=ca-app-pub-XXXX/RRRR
```
(If you build in Codemagic, add the same `--dart-define`s to the build arguments.)

**Never tap your own real ads.** AdMob can close the account for that. To test on your own phone
with real IDs, add the phone under **Settings → Test devices** in AdMob first.

## 4. app-ads.txt
AdMob asks for an `app-ads.txt` file at the **root** of the developer website listed in the stores
(e.g. `https://example.com/app-ads.txt`). The current site, `nicole292.github.io/bubblop/`, is a
sub-folder, so it does not count. Either list a site you control the root of, or create a
`nicole292.github.io` repository and put the line AdMob shows (**Apps → app-ads.txt → How to set
up**) in its `app-ads.txt`. Without it ads still show, but fewer of them and for less money.

## 5. Store forms
The store questionnaires must say the app has ads before a build with ads is sent for review.
docs/store/listing.md has the answers (Ads: Yes; Data safety; Advertising ID; App Privacy). The
privacy policy (docs/privacy.html) already describes the ads.

## What the player sees
- A small banner at the bottom of the home screen and level map (never during a round).
- A full-screen ad when leaving a finished round, once every 3–5 rounds, never in the first 10
  levels, never twice within 90 seconds.
- Optional videos: **+5 drops** when a level runs out of drops, **double coins** after a win, and
  **+40 free coins** in the shop (5 a day).
- No ads on Windows or the web version.
