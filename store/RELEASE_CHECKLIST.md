# Google Play release checklist

Everything technical is prepared in this repo. These are the remaining manual steps in Play Console.

## 1. Get the signed AAB

- Wait for the **Build and release (Play Store ready)** workflow in GitHub Actions to finish.
- Download the `alaramma-quran-release-aab` artifact. It is signed with the release keystore; CI verifies the certificate before uploading the artifact.
- Keep `RELEASE_SECRETS.txt` and `android/app/release.jks` somewhere safe (both are git-ignored). All future updates must use the same key.

## 2. Create the app

- Play Console → **Create app**: name `Alaramma Quran - Birnin Kebbi`, default language English (UK).
- Category: **Education**. Free app with ads.

## 3. Store listing

- Copy title, short description, full description and release notes from `PLAY_STORE_LISTING.md`.
- Upload graphics from `store/images/`:
  - App icon: `play-icon-512.png` (512 x 512)
  - Feature graphic: `feature-graphic.png` (1024 x 500)
  - Phone screenshots: capture real images from an installed build. The files in `store/images/` are design placeholders only; Play listing policy requires screenshots of the actual app.
- Privacy policy URL: `https://cyberboyone.github.io/alaramma-quran/privacy-policy.html`

## 4. Declarations

- **Data safety:** no data collected by the app itself. Declare ads/advertising ID processing by Google AdMob and link the privacy policy.
- **Ads:** declare that the app contains ads (Google AdMob banner, consent via User Messaging Platform).
- **Content rating:** Everyone; complete the questionnaire.
- **Target audience:** not directed at children under 13.
- **App access:** no credentials or special access needed; all content is offline.
- **News app / health apps:** not applicable.

## 5. Test and publish

- Upload the AAB to **Internal testing** first, install it from Play and verify: playback, next/previous, seeking, completed surah auto-advance, background audio, search, favourites, ads/consent, and resume.
- Check the pre-launch report for crashes.
- Promote Internal → Closed/Open testing → Production when ready.

## Note on app size

The AAB is about 239 MB (all 114 recitations are bundled for offline use). Google Play allows base modules up to 500 MB, but users on mobile data will see a non-blocking large-app download notice above 200 MB. If you want to avoid that notice later, move the audio to install-time Play Asset Delivery packs; it is not required for the initial release.
