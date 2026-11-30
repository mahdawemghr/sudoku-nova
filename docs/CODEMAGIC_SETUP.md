# Sudoku Nova — Codemagic setup & release guide

Version in this release: **1.0.4 (build 5)**
iOS bundle ID: `com.mahdawe.sudokunova` · App Store name: **Sudoku Nova: Neon Puzzle**

---

## 0. Before Codemagic: push the code

Commit and push the changes yourself (`codemagic.yaml`, iOS config, icons, version bump) to the
private GitHub repo. Codemagic reads `codemagic.yaml` from the branch you build.

---

## 1. Apple side (one time, ~15 min)

1. **Register the bundle ID**
   developer.apple.com → Certificates, IDs & Profiles → Identifiers → **+** → App IDs → App
   - Description: `Sudoku Nova`
   - Bundle ID (Explicit): `com.mahdawe.sudokunova`
   - No extra capabilities needed.
2. **Create the app record**
   appstoreconnect.apple.com → Apps → **+** → New App
   - Platform: iOS · Name: `Sudoku Nova: Neon Puzzle` · Primary language: English
   - Bundle ID: `com.mahdawe.sudokunova` · SKU: `sudokunova-ios`
3. **Copy the Apple ID** (App Information → General → *Apple ID*, a number like `6751234567`)
   and paste it into `codemagic.yaml` → `APP_STORE_APPLE_ID`, then push.
4. **App Store Connect API key** — if you already made one for Vault, reuse it (skip to step 2.1).
   Otherwise: Users and Access → Integrations → App Store Connect API → **+**
   - Name: `Codemagic` · Access: **App Manager** → download the `.p8` (only downloadable once!)
   - Note the **Issuer ID** and **Key ID**.

---

## 2. Codemagic side (one time)

1. **API key integration**: Team settings → Integrations → Developer Portal → *Manage keys* → add key
   - Name it **`sudoku_asc_key`** (or edit the name under `integrations:` in `codemagic.yaml`
     to match the key you already use for Vault).
2. **iOS signing**: Team settings → Code signing identities
   - *iOS certificates*: reuse your Vault **Apple Distribution** certificate (same Apple team).
   - *iOS provisioning profiles* → **Fetch profiles** → pick the *App Store* profile for
     `com.mahdawe.sudokunova` (create it in the Apple portal or let Codemagic create it).
3. **Android keystore**: Team settings → Code signing identities → Android keystores → Upload
   - File: `android/upload-keystore.jks` (the same key used for the live Play app)
   - Reference name: **`sudoku_upload_keystore`**
   - Enter keystore password, key alias, key password (from your local `android/key.properties`).
4. **Add the app**: Applications → Add application → GitHub → pick the sudoku repo →
   project type *Flutter* → choose **codemagic.yaml** configuration.

---

## 3. Build

In Codemagic → Sudoku Nova → **Start new build** → pick branch → choose workflow:

| Workflow | Result |
|---|---|
| `ios-app-store` | Builds the IPA and uploads it to **TestFlight** (not submitted to review) |
| `android-play-bundle` | Builds a signed `.aab` — download it from the build artifacts |

You get an email when each build finishes.

---

## 4. Finish the iOS listing (App Store Connect)

- **Screenshots (iPhone 6.9")**: upload `store/ios/iphone_6.9in/01`–`06` (1290×2796).
  Skip `07_promo_daily` and `08_promo_ranks` — they repeat 03/04 and are artwork, not real app
  screens (Apple guideline 2.3.3 risk). Don't upload the iPad set: the app is iPhone-only now.
- Optional: capture the **board theme picker** (Settings → Board theme) and add it as a 7th shot.
- **Privacy policy URL**: your page on mahdi-haji.dev
- **App Privacy**: ads via AdMob, non-personalized, no tracking (no ATT prompt).
- **Age rating**: fill the questionnaire (no objectionable content).
- **Category**: Games → Puzzle (secondary: Board).
- **Build**: pick the TestFlight build → *Add for Review* → Submit.

## 5. Finish the Android update (Play Console)

Production → Create new release → upload the `.aab` from Codemagic → paste the release notes
below → Review → roll out. Upload the new `store/android/phone` and `tablet_10in` screenshots
in Store listing.

---

## Release notes (both stores)

**What's New in 1.0.4**

- Daily Challenge — a new puzzle every day; build your streak
- Ranks & 40 badges — climb from Rookie to Legend
- New modes: Time Attack (10 minutes) and Zen (no timer, no lives)
- Board themes and refreshed light/dark design
- Redesigned home, difficulty and trophy screens
- Smarter hints and many polish fixes

---

## Still to confirm before release

- [ ] AdMob app IDs: `AndroidManifest.xml` has `~9861903838`, `ios/Runner/Info.plist` has
      `~3185135643`. Check in AdMob which one belongs to the iOS app and fix if swapped.
- [ ] iOS rewarded ad unit `ca-app-pub-5397163982779650/2147065345` belongs to the iOS app.
- [ ] Non-personalized ad requests on iOS (to match "no tracking" in App Privacy).
