# BLOCK NOVA — PRO STUDIO (Flutter Android App)

## 1. Easy AdMob Setup (Sirf 2 Jagah ID Paste Karein)
1. **`admob_app_id.txt`** file kholein aur apni **AdMob App ID** (`ca-app-pub-XXXX~YYYY`) paste karein.
2. **`lib/config/ad_config.dart`** file kholein:
   - Testing ke liye `useTestAds = true` rakhein.
   - Real earning (Play Store) ke liye `useTestAds = false` karein aur `liveBannerId`, `liveInterstitialId`, `liveRewardedId` paste karein.
3. **App ke andar se bhi control karein:** Home Screen -> Settings Gear -> **"Easy AdMob Setup"** par tap karke aap sidha app ke andar se Ads ON/OFF aur live IDs test kar sakte hain!

## 2. Bina Laptop ke Apne Phone par Real `.apk` Kaise Banayein (100% Free)
1. **GitHub.com** par free account banayein aur ek naya repository (`block-nova`) create karein.
2. Is ZIP ki saari files (`.github` folder samet) us repository mein upload kar dein.
3. GitHub par **Actions** tab kholein -> **"Build Block Nova Android APK"** par click karein -> **"Run workflow"** dabayein.
4. 3–4 minute mein green tick aa jayega -> neeche **Artifacts** mein **`BlockNova-ProStudio-APK`** par tap karke asli `.apk` download karein aur apne phone par install kar lein!
