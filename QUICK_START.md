# SafeGuard - Quick Start Guide

## 🎯 What You Need

1. **Flutter SDK** installed (3.16.0+)
2. **Firebase account** (free)
3. **Google Maps API key** (free tier available)
4. **Two Android devices** for testing

---

## ⚡ 5-Minute Setup

### Step 1: Firebase Setup (2 minutes)
1. Go to https://console.firebase.google.com/
2. Click "Create Project" → Name it "safeguard-monitoring"
3. Click "Authentication" → "Get Started" → Enable "Email/Password"
4. Click "Firestore Database" → "Create Database" → Start in production mode

### Step 2: Get Config Files (1 minute)
1. In Firebase, click the Android icon to add app
2. For Parent app: Package name = `com.safeguard.parent`
3. For Child app: Package name = `com.safeguard.child`
4. Download `google-services.json` for each

### Step 3: Build Apps (2 minutes)

```bash
# Build Parent App
cd parent_app
flutter pub get
cp /path/to/parent/google-services.json android/app/
flutter build apk --release

# Build Child App
cd ../child_app
flutter pub get
cp /path/to/child/google-services.json android/app/
flutter build apk --release
```

### Step 4: Install & Pair (30 seconds)

1. **Install Parent APK** on your device
2. **Install Child APK** on target device
3. **Open Parent app** → Sign up with email
4. **Open Child app** → Enter device name → Get 6-digit code
5. **In Parent app** → Tap "Add Device" → Enter code
6. **Done!** Monitoring starts automatically

---

## 🔧 Fix Common Issues

| Problem | Solution |
|---------|----------|
| App crashes | Check `google-services.json` is in `android/app/` |
| Location not working | Grant "Allow all the time" permission |
| App stops after closing | Disable battery optimization |
| Pairing fails | Check internet, generate new code |

---

## 📁 File Locations

```
Parent APK: parent_app/build/app/outputs/flutter-apk/app-release.apk
Child APK:  child_app/build/app/outputs/flutter-apk/app-release.apk
```

---

## 🎓 Learn More

See `SafeGuard_Complete_Implementation_Guide.pdf` for:
- Complete architecture explanation
- All features documentation
- Troubleshooting guide
- Security best practices
- Next steps for enhancement

---

**Need Help?** Check the full PDF guide or README.md


i said all sms has no button no buttons to fetch or anything to view sms currently not showing anything, calls not showing the call logs and no buttons to fetch calls, contacts not showing same no buttons, media page is empty it should show the pictures, and videos in the devices, browser history not shoing those sub tab has padding issue, app showing but i cant able to see what app is that, keystoges page not working it show the key press alert set tiggers those tabs has padding issue, social shows but i cant able to click and see the messegae and new notification what they replayed also not showing, calender not working, wifi not working, screen page not button to trigger screen recording and recorded video not showing and there is not take screeshot button and no section to show the screenshot, emails not showing, camera live video not working and capture silent photo not woking andd not showing the captured photo, remote commands has only few and those few also not working, unpair device also not working these are from parent app next child app grant permission not working it didnt ask full permission of storage and accessability  