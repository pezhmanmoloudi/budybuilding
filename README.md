# budybuling

Offline-first Android app for managing bodybuilding athletes.

- SQLite database (`budybuling.db`). Photos, videos and documents are copied into the app's private storage.
- Persian (FA, RTL) by default. English (EN, LTR) is available from the globe icon.
- Light, Dark and Auto themes.
- Search works in Persian and English, with sorting and long-press multi-delete.
- Athlete profiles hold identity only (first name, last name, phone, optional email) and a list of dated check-ins, newest first.
- Each check-in holds weight (kg), height, chest, shoulders, waist, hips, arm, forearm, thigh, calf (cm), body fat (%), notes, BMI, and its own photos, videos and documents. The date defaults to today and can be backdated. No field is required, but an empty check-in is not saved, and filled numbers must be plain positive values within sensible bounds (body fat up to 100%).
- Each check-in has a required title. The check-in list can be searched by title, notes or date, and sorted by newest, oldest, title or weight.
- Check-ins work like the Home list: tap to open and edit, long-press to select, then delete with confirmation. Deleting a check-in also deletes its files.
- Upgrades keep all data: names are split into first/last name, old height/weight become the first check-in, and older athlete-level files move to the athlete's oldest check-in, and existing check-ins get their date as title.

The APK is built on GitHub Actions, so this Mac needs no Flutter, Android SDK or JDK.

## 1. Push to GitHub

Create an **empty** repository on https://github.com/new (no README or .gitignore), for example `budybuling`. Then run:

```bash
cd /Users/pejman/Projects/MyApp/Budybuilding
git init -b main
git add .
git commit -m "Initial budybuling app"
git remote add origin https://github.com/<your-github-user>/budybuling.git
git push -u origin main
```

## 2. Build the APK

The push starts the **Build APK** workflow automatically. To run it again by hand, open GitHub → **Actions** → **Build APK** → **Run workflow**.

The workflow takes about 8–12 minutes. In order, it:

1. Generates the Android template.
2. Runs `flutter analyze`.
3. Runs `flutter test`.
4. Builds `app-release.apk`.

## 3. Download

1. Open the finished run.
2. Under **Artifacts**, download **budybuling-apk**.
3. Unzip it to get `app-release.apk`.

You must be signed in to GitHub. Artifacts are kept for 90 days.

## 4. Install on your Android phone

1. Move `app-release.apk` to the phone. You can use Google Drive, Telegram "Saved Messages", email, or a USB cable. You can also open the run page in the phone's browser and download the artifact directly.
2. On the phone, open the file with the **Files** app.
3. When Android asks, allow **Install unknown apps** for that app, then tap **Install**.
4. Open **budybuling**.

The release APK is signed with Flutter's default debug key, so it is meant for sideloading only, not for the Play Store. To update the app, install a newer APK over the old one. Your data stays.

## Project layout

```
lib/
  main.dart, app.dart          entry point, MaterialApp, locale and theme
  data/                        SQLite schema, models, repository
  services/                    file storage, persisted settings
  l10n/strings.dart            FA / EN strings
  utils/                       Persian/English normalization, search, sort
  screens/                     splash, home, form, detail, media viewer
  widgets/                     shared UI pieces
test/                          unit, repository (sqflite ffi) and widget tests
android/app/src/main/          manifest and adaptive launcher icon overrides
.github/workflows/build-apk.yml
```
