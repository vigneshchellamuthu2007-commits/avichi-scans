# Smart Scan Document App

A clean, user-friendly Flutter application for scanning documents, converting to PDF, sharing, and uploading directly to Google Drive.

## Features

1. **Quick Document Scan**: Uses Google ML Kit Document Scanner for lightning-fast native edge detection, auto-crop, and scanning.
2. **Image and PDF Support**: Convert scanned pages into a single PDF or save them as JPGs.
3. **Auto Save**: Automatically saves PDFs to local device storage.
4. **Share**: 1-tap sharing to other apps (WhatsApp, Email, etc.).
5. **Google Drive Integration**: Upload your scanned PDFs to a "Scan Documents" folder in Google Drive and get a shareable link instantly.
6. **Clean UI**: Beautiful, modern UI with large buttons and minimalistic design.

---

## 🚀 Setup Instructions for Google Drive API and Google Sign-In

To make the Google Drive Upload feature work, you need to configure a Firebase / Google Cloud Project. **If you skip this, the "Upload to Drive" button will fail to authenticate.**

### Step 1: Create a Firebase Project
1. Go to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add project** and follow the prompts. (You do not need Google Analytics).

### Step 2: Register your Android App
1. On the Firebase Project Overview page, click the **Android** icon.
2. Enter your app's package name. You can find this in your `android/app/build.gradle` file under `applicationId` (e.g., `com.example.smart_scan_app`).
3. **Crucial Step**: You must enter the `SHA-1` debug certificate fingerprint.
   - Open a terminal and run the following command to get your SHA-1 key:
     ```bash
     cd android
     ./gradlew signingReport
     ```
   - Copy the SHA-1 from the `debug` variant and paste it into Firebase.
4. Click **Register App**.
5. Download the `google-services.json` file and place it in your Flutter project under `android/app/`.
6. Follow the instructions to add the Firebase SDK to your `build.gradle` files if required by your specific setup (though the `google_sign_in` package handles much of this automatically).

### Step 3: Enable the Google Drive API
1. Go to the [Google Cloud Console](https://console.cloud.google.com/).
2. Select the project you just created in Firebase.
3. In the sidebar, go to **APIs & Services > Library**.
4. Search for **Google Drive API** and click **Enable**.

### Step 4: Configure OAuth Consent Screen
1. In the Google Cloud Console, go to **APIs & Services > OAuth consent screen**.
2. Select **External** (or Internal if you have a Google Workspace) and click **Create**.
3. Fill in the required fields (App name, support email, developer contact).
4. **Important**: Under **Scopes**, click "Add or Remove Scopes" and manually add `https://www.googleapis.com/auth/drive.file`. This is required for the app to create and manage the "Scan Documents" folder.
5. Add test users if your app is in "Testing" mode.

### Step 5: Android minimum SDK requirements
1. In `android/app/build.gradle`, ensure `minSdkVersion` is set to **21** or higher.
   ```gradle
   defaultConfig {
       ...
       minSdkVersion 21
       ...
   }
   ```

## Running the App

After completing the setup, you can run the app:

```bash
flutter run
```

*Note: Since the app relies on the device camera and local storage, it must be run on a physical device or a fully featured emulator.*
