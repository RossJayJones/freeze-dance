# Publishing on the Play Store

Notes on putting these games on Google Play as Android TV apps. Written in
December 2026: Play's rules change often, so check the links before acting
on them.

The short answer is yes. The wrappers already meet the basic Android TV
requirements: the Leanback launcher entry, a 320×180 banner, no touchscreen
needed, and play with the remote alone. The work left is the developer
account, the rules for children's apps, and a proper release build.

## Account and process

- You need a Google Play Console developer account. It costs a one-time $25
  and needs identity verification.
- **New personal accounts must test first.** Personal accounts created after
  13 November 2023 need at least 12 testers opted in to a closed test for 14
  days in a row before they can apply for production (public) access. If a
  tester drops out, the 14 days may start again. Accounts registered as an
  organisation don't have to do this, so publishing under an existing
  company account avoids the wait.
- **Family devices only:** the internal testing track sends a build to up to
  about 100 invited people with no public release. That's enough to get the
  games onto family devices without going through all of the above.
- Each game is its own store listing. Each needs a 512×512 icon, a
  1024×500 feature graphic, TV screenshots (1920×1080), a description, and a
  link to a privacy policy. TV apps also get a separate review for TV
  quality, and you turn on the Android TV form factor in Play Console.

## Changes needed in the code

1. **A signed release build.** The APKs built now are debug builds. Play
   wants an Android App Bundle (`.aab`) signed with your upload key. Add a
   release `signingConfig` to `app/build.gradle.kts` that reads the keystore
   from outside the repo, use Play App Signing, then run
   `./gradlew bundleRelease`. Increase `versionCode` for every upload.
2. **A newer target Android version.** New apps must target Android 16 (API
   level 36). Both wrappers set `targetSdk = 35` and `compileSdk = 35`.
   Android TV has its own minimum, but moving to 36 is small: raise both
   numbers and install platform 36 in the SDK.
3. **Final app IDs.** A Play app ID can never change after the first
   upload. `com.freezedance.tv` and `com.roadbuilder.tv` work, but it's usual
   to base them on a domain you own. Choose before the first upload.
4. **Bundle the font.** Both pages load the Lilita One font from Google
   Fonts, which sends each device's address to Google. The font is under the
   SIL Open Font License, so it can ship inside the app. Doing that makes
   the games fully offline and makes "collects no data" true. Put the font
   file in `web/` and use `@font-face` instead of the Google Fonts link.
5. Optionally, remove the WebView debugging line. It's only on in debug
   builds already, so this is just tidying.

## Children's rules (the Families policy)

Because the players are children, Play's Families policy applies. You
declare the target age groups, fill in the Data safety form, and publish a
privacy policy, even if the app collects nothing.

- **Road builder** should pass easily. It has no ads, accounts or links out,
  and no outside services apart from the font (item 4 above). The only data
  is the gem count and settings, stored on the device in `localStorage`.
  With the font bundled, the honest Data safety answer is "no data
  collected".
- **Freeze dance** is the risk because of its YouTube videos.
  - Apps aimed only at children may not contain outside services
    (APIs/SDKs) that aren't approved for child-directed use.
  - The embedded player may show its own ads.
  - It shows a YouTube logo that links out of the app.
  - The music picker reads the family's own files. These stay on the
    device, but the privacy policy should say so.

  As of December 2026 I found no Play policy text about YouTube embeds
  specifically. Check the Families policy and YouTube's API terms for
  child-directed use before submitting. If they rule the embed out, one way
  to publish is a version without the YouTube row that keeps the built-in
  music and the family's songs.

## Checklist

- [ ] Play Console account: personal (12 testers for 14 days) or organisation
- [ ] Choose final app IDs
- [ ] Release signing and `bundleRelease`
- [ ] Target and compile SDK 36
- [ ] Bundle the Lilita One font
- [ ] Privacy policy page (a static page is enough)
- [ ] Store art: icon, feature graphic, TV banner, TV screenshots
- [ ] Families: target ages, Data safety form, content rating questionnaire
- [ ] Freeze dance: decide what to do about YouTube

## Sources

- [Target API level requirements (Play Console Help)](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en)
- [Meet Google Play's target API level requirement](https://developer.android.com/google/play/requirements/target-sdk)
- [App testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)
- [Families policy requirements](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en)
- [Families Self-Certified Ads SDK Policy](https://support.google.com/googleplay/android-developer/answer/12918983)
