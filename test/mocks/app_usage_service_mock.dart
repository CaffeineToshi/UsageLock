import 'package:device_apps/device_apps.dart';
import 'package:usage_lock/services/app_usage_service.dart';
import 'package:flutter/foundation.dart';

// Create a 1x1 transparent PNG image
final Uint8List testIcon = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, // IHDR chunk length
  0x49, 0x48, 0x44, 0x52, // "IHDR"
  0x00, 0x00, 0x00, 0x01, // width=1
  0x00, 0x00, 0x00, 0x01, // height=1
  0x08, // bit depth
  0x06, // color type (RGBA)
  0x00, // compression method
  0x00, // filter method
  0x00, // interlace method
  0x1F, 0x15, 0xC4, 0x89, // IHDR CRC
  0x00, 0x00, 0x00, 0x0A, // IDAT chunk length
  0x49, 0x44, 0x41, 0x54, // "IDAT"
  0x78, 0x9C, 0x63, 0x00, 0x00, 0x00, 0x02, 0x00, 0x01, // IDAT data
  0x48, 0x8C, 0x93, 0x51, // IDAT CRC
  0x00, 0x00, 0x00, 0x00, // IEND chunk length
  0x49, 0x45, 0x4E, 0x44, // "IEND"
  0xAE, 0x42, 0x60, 0x82  // IEND CRC
]);

class MockAppUsageService implements AppUsageService {
  @override
  Future<bool> requestPermissions() async {
    return true;
  }

  @override
  Future<List<Application>> getInstalledApps() async {
    return [
      MockApplication(
        appName: 'Chrome',
        packageName: 'com.android.chrome',
        icon: testIcon,
      ),
      MockApplication(
        appName: 'YouTube',
        packageName: 'com.google.android.youtube',
        icon: testIcon,
      ),
      MockApplication(
        appName: 'WhatsApp',
        packageName: 'com.whatsapp',
        icon: testIcon,
      ),
    ];
  }

  @override
  Future<void> startMonitoring(String packageName, Duration limit) async {
    // Mock implementation
    debugPrint('Mock: Started monitoring $packageName with limit ${limit.inMinutes} minutes');
  }

  @override
  Future<void> stopMonitoring(String packageName) async {
    // Mock implementation
    debugPrint('Mock: Stopped monitoring $packageName');
  }

  @override
  Future<void> checkLimits() async {
    // Mock implementation
    debugPrint('Mock: Checking app limits');
  }

  @override
  Future<Map<String, Duration>> getAppUsage() async {
    return {
      'com.android.chrome': const Duration(hours: 2),
      'com.google.android.youtube': const Duration(hours: 1, minutes: 30),
      'com.whatsapp': const Duration(minutes: 45),
    };
  }

  @override
  Future<Map<String, String>> getAppNames(List<Application> apps) async {
    return Map.fromEntries(
      apps.map((app) => MapEntry(app.packageName, app.appName)),
    );
  }

  @override
  Future<List<MapEntry<DateTime, Duration>>> getHourlyUsage({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    // Generate mock hourly data for testing
    return List.generate(24, (index) {
      final hour = startTime.add(Duration(hours: index));
      return MapEntry(
        hour,
        Duration(minutes: (30 + index * 5) % 120), // Mock varying usage
      );
    });
  }
}

class MockApplication implements ApplicationWithIcon {
  @override
  final String appName;
  @override
  final String packageName;
  @override
  final Uint8List icon;
  @override
  final bool enabled;
  @override
  final bool systemApp;
  @override
  final int installTimeMillis;
  @override
  final int updateTimeMillis;
  @override
  final String versionName;
  @override
  final int versionCode;
  @override
  final String apkFilePath;
  @override
  final ApplicationCategory category;
  @override
  final String dataDir;

  MockApplication({
    required this.appName,
    required this.packageName,
    required this.icon,
    this.enabled = true,
    this.systemApp = false,
    this.installTimeMillis = 0,
    this.updateTimeMillis = 0,
    this.versionName = '1.0.0',
    this.versionCode = 1,
    this.apkFilePath = '/data/app/mock.apk',
    this.category = ApplicationCategory.game,
    this.dataDir = '/data/mock',
  });

  bool get hasLaunchIntent => true;

  Future<bool> get isSystemApp => Future.value(false);

  @override
  Future<bool> openApp() async => true;

  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openSettingsScreen() async => true;

  @override
  Future<bool> uninstallApp() async => true;
}
