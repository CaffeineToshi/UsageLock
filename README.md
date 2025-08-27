# Usage Lock

A Flutter application that helps users monitor and control their app usage patterns.

## 📱 Features

- Monitor app usage statistics
- Set time limits for specific applications
- Receive notifications when usage limits are reached
- View detailed usage history and analytics
- Customizable sound alerts for different events
- Dark/Light theme support

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (latest stable version)
- Android Studio / Xcode (for emulator/simulator)
- VS Code or Android Studio (with Flutter plugins)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/CaffeineToshi/UsageLock.git
   cd UsageLock
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## 🛠️ Building

### For Android
```bash
flutter build apk --release
```

### For iOS
```bash
flutter build ios --release
```

## 📂 Project Structure

```
lib/
├── models/           # Data models
├── providers/        # State management
├── screens/          # App screens
├── services/         # Business logic and APIs
└── widgets/          # Reusable UI components
```

## 📝 Dependencies

- `provider`: For state management
- `shared_preferences`: For local storage
- `flutter_local_notifications`: For local notifications
- `audioplayers`: For playing sound effects
- `intl`: For date and time formatting

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 📚 Resources

- [Flutter Documentation](https://flutter.dev/docs)
- [Dart Documentation](https://dart.dev/guides)
- [Provider Package](https://pub.dev/packages/provider)

## 📬 Contact

For any queries or support, please contact [caparro@my.cspc.edu.ph](mailto:caparro@my.cspc.edu.ph)
