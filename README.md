# SafeGuard - Flutter Device Monitoring System

A comprehensive Flutter-based device monitoring system for educational purposes, consisting of two applications: a Parent App for monitoring and a Child App for the monitored device.

## ⚠️ Important Notice

This application is designed for **educational purposes only** and requires **explicit consent** from both parties. Always comply with local laws and regulations regarding device monitoring.

## 📁 Project Structure

```
flutter_monitoring_final/
├── parent_app/                 # Parent/Monitor Application
│   ├── android/
│   │   └── app/src/main/
│   │       └── AndroidManifest.xml
│   ├── lib/
│   │   ├── blocs/             # BLoC state management
│   │   ├── models/            # Data models
│   │   ├── screens/           # UI screens
│   │   ├── services/          # Firebase services
│   │   ├── theme/             # App theme
│   │   ├── widgets/           # Reusable widgets
│   │   └── main.dart          # Entry point
│   └── pubspec.yaml
│
├── child_app/                  # Child/Monitored Application
│   ├── android/
│   │   └── app/src/main/
│   │       └── AndroidManifest.xml
│   ├── lib/
│   │   ├── blocs/             # BLoC state management
│   │   ├── screens/           # UI screens
│   │   ├── services/          # Background services
│   │   └── main.dart          # Entry point
│   └── pubspec.yaml
│
└── SafeGuard_Complete_Implementation_Guide.pdf  # Full documentation
```

## ✨ Features Implemented

### Parent App
- Real-time GPS tracking with Google Maps
- Location history and geofencing
- SMS monitoring and call logs
- App usage tracking
- Screen time reports
- Battery monitoring
- Device status dashboard
- Modern UI with animations

### Child App
- Background location tracking
- SMS and call log collection
- App usage monitoring
- Battery status reporting
- Auto-start on device boot
- Persistent connection after restart
- Foreground service for reliability
- Pairing system with 6-digit code

## 🚀 Quick Start

### Prerequisites
- Flutter SDK 3.16.0+
- Dart SDK 3.0.0+
- Android Studio
- Firebase Account
- Google Maps API Key

### 1. Firebase Setup
1. Create a Firebase project at https://console.firebase.google.com/
2. Enable Authentication (Email/Password)
3. Enable Firestore Database
4. Enable Cloud Messaging
5. Download `google-services.json` for both apps

### 2. Build Parent App
```bash
cd parent_app
flutter pub get
# Add your Google Maps API key in AndroidManifest.xml
flutter build apk --release
```

### 3. Build Child App
```bash
cd child_app
flutter pub get
flutter build apk --release
```

### 4. Deploy
1. Install Parent APK on monitoring device
2. Install Child APK on device to be monitored
3. Sign up on Parent app
4. Generate pairing code on Child app
5. Enter pairing code in Parent app
6. Monitoring begins automatically!

## 📖 Documentation

See `SafeGuard_Complete_Implementation_Guide.pdf` for detailed:
- Architecture overview
- Step-by-step setup instructions
- Firebase configuration
- Troubleshooting guide
- Security best practices

## 🔐 Permissions Required (Child App)

The Child app requires these permissions for full functionality:
- Location (All the time)
- SMS and Call logs
- Contacts
- Storage
- Ignore battery optimizations
- Accessibility Service (for keylogger)
- Auto-start permission

## 🛠️ Technologies Used

- **Flutter** - UI framework
- **Firebase** - Backend services
  - Authentication
  - Cloud Firestore
  - Cloud Messaging
  - Cloud Storage
- **Google Maps** - Location display
- **BLoC Pattern** - State management
- **flutter_animate** - UI animations

## ⚡ Key Features

### Auto-Start on Boot
The Child app automatically starts when the device boots, ensuring continuous monitoring.

### Persistent Connection
Background services maintain connection even after app closure or device restart.

### Modern UI
Glass morphism design with smooth animations and gradient backgrounds.

### Real-time Sync
Data syncs in real-time between Child and Parent apps via Firebase.

## 🐛 Troubleshooting

### App crashes on startup
- Verify `google-services.json` is in the correct location
- Check Firebase configuration

### Location not updating
- Grant "Allow all the time" permission
- Disable battery optimization

### Pairing fails
- Ensure both devices have internet connection
- Generate a new pairing code

### App stops after closing
- Add to battery whitelist
- Enable auto-start permission

## 📋 Next Steps

1. Test on multiple Android versions (10-14)
2. Add geofencing with custom boundaries
3. Implement screen recording
4. Add social media monitoring
5. Create web dashboard
6. Add export functionality
7. Implement end-to-end encryption

## 📄 License

This project is for educational purposes only. Use responsibly and with consent.

## 🤝 Contributing

This is an educational project. Feel free to fork and modify for learning purposes.

---

**Version:** 1.0  
**Last Updated:** February 2026
