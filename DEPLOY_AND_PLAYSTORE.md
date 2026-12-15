# Deploying Online & Publishing Moroccan Ronda to Google Play Store

This project is ready for **global internet matchmaking** and **Android APK / Play Store `.aab`** packaging via Capacitor.

---

## Step 1: Deploy the Online Multiplayer Server (Free on Render)

To let players worldwide match with random opponents (Quick Match) and climb the global leaderboard:

1. Push this repo to GitHub.
2. Go to [render.com](https://render.com) → **New** → **Blueprint** (it auto-reads `render.yaml`) or **Web Service** pointing to your repo.
3. Render builds and gives you a live HTTPS URL such as:
   ```text
   https://moroccan-ronda-server.onrender.com
   ```
4. Set that URL as the default for your Android APK by editing `DEFAULT_CLOUD_SERVER_URL` in `js/onlineConfig.js`, then run:
   ```bash
   npm run android:sync
   ```
   *(Players can also enter or change the server URL anytime inside the app via the topbar Online Status button.)*

---

## Step 2: Build the `.apk` (for Testing) & `.aab` (for Google Play Store)

### Option A — Automatic Cloud Build (No Android Studio needed!)
1. Push your code to GitHub.
2. Open the **Actions** tab → **Build Android APK & Play Store AAB**.
3. Download **`moroccan-ronda-apk`** (`app-debug.apk` to install directly on your phone) and **`moroccan-ronda-playstore-aab`** (`app-release.aab` for Google Play Console).

For a **signed Play Store release**, generate an upload keystore once:
```bash
keytool -genkey -v -keystore release.keystore -alias ronda -keyalg RSA -keysize 2048 -validity 10000
base64 -i release.keystore | pbcopy
```
Then add 4 GitHub Repository Secrets:
- `RONDA_KEYSTORE_BASE64`
- `RONDA_KEYSTORE_PASSWORD`
- `RONDA_KEY_ALIAS` (e.g. `ronda`)
- `RONDA_KEY_PASSWORD`

### Option B — Build Locally with Android Studio
1. Install [Android Studio](https://developer.android.com/studio) (includes JDK & Android SDK).
2. Run:
   ```bash
   npm run android:open
   ```
3. In Android Studio:
   - **Test APK:** `Build` → `Build Bundle(s) / APK(s)` → `Build APK(s)`
   - **Play Store Bundle:** `Build` → `Generate Signed Bundle / APK` → select **Android App Bundle (.aab)**

---

## Step 3: Upload to Google Play Console

1. Create a developer account at [play.google.com/console](https://play.google.com/console).
2. Create a new app (`com.moroccanronda.app`), upload your `images/icon-512.png` (512×512 app icon), screenshots, and a simple privacy policy URL.
3. Upload the signed `app-release.aab` to **Internal testing** → **Closed testing** → **Production**.
