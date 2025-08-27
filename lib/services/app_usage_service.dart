import 'package:app_usage/app_usage.dart' as usage;
import 'package:device_apps/device_apps.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppUsageService {
  // Cache for installed apps
  List<Application>? _cachedApps;
  DateTime? _lastAppsFetch;
  
  // Monitor intervals
  static const monitorInterval = Duration(minutes: 5);
  
  static final Map<String, Duration> _webMockUsage = {
    'com.android.chrome': const Duration(hours: 2),
    'com.google.android.youtube': const Duration(hours: 1),
    'com.whatsapp': const Duration(minutes: 30),
  };

  static final List<Application> _webMockApps = [
    MockWebApp(appName: 'Chrome', packageName: 'com.android.chrome'),
    MockWebApp(appName: 'YouTube', packageName: 'com.google.android.youtube'),
    MockWebApp(appName: 'WhatsApp', packageName: 'com.whatsapp'),
  ];

  Future<bool> requestPermissions() async {
    if (kIsWeb) return true;

    // Request necessary permissions
    if (await Permission.systemAlertWindow.status.isDenied) {
      await Permission.systemAlertWindow.request();
    }

    if (await Permission.notification.status.isDenied) {
      await Permission.notification.request();
    }

    // Check app usage permission
    bool usagePermission = false;
    try {
      final appUsage = usage.AppUsage();
      await appUsage.getAppUsage(
        DateTime.now().subtract(const Duration(minutes: 1)),
        DateTime.now(),
      );
      usagePermission = true;
    } catch (e) {
      debugPrint('Usage permission not granted: $e');
      await openAppSettings();
    }
    
    return usagePermission;
  }

  Future<List<Application>> getInstalledApps() async {
    if (kIsWeb) return _webMockApps;
    
    // Return cached apps if less than 5 minutes old
    if (_cachedApps != null && _lastAppsFetch != null) {
      final now = DateTime.now();
      if (now.difference(_lastAppsFetch!) < monitorInterval) {
        return _cachedApps!;
      }
    }

    _cachedApps = await DeviceApps.getInstalledApplications(
      onlyAppsWithLaunchIntent: true,  // Only apps that can be launched
      includeSystemApps: true,         // Include system apps
      includeAppIcons: true,           // Include app icons
    );
    _lastAppsFetch = DateTime.now();
    return _cachedApps!;
  }

  Future<Map<String, Duration>> getAppUsage() async {
    if (kIsWeb) return _webMockUsage;

    try {
      final DateTime endDate = DateTime.now();
      final DateTime startDate = endDate.subtract(const Duration(days: 1));
      
      final appUsage = usage.AppUsage();
      final List<usage.AppUsageInfo> info = await appUsage.getAppUsage(
        startDate,
        endDate,
      );
      
      return Map.fromEntries(
        info.map((i) => MapEntry(i.packageName, i.usage)),
      );
    } catch (e) {
      debugPrint('Error getting app usage: $e');
      return {};
    }
  }

  Future<Map<String, String>> getAppNames(List<Application> apps) async {
    return Map.fromEntries(
      apps.map((app) => MapEntry(app.packageName, app.appName)),
    );
  }

  Future<List<MapEntry<DateTime, Duration>>> getHourlyUsage({
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (kIsWeb) {
      return List.generate(24, (index) {
        final hour = startTime.add(Duration(hours: index));
        return MapEntry(hour, Duration(minutes: 30 + (index % 5) * 10));
      });
    }

    try {
      final appUsage = usage.AppUsage();
      final List<usage.AppUsageInfo> info = await appUsage.getAppUsage(
        startTime,
        endTime,
      );

      // Group usage by hour more accurately
      final Map<DateTime, Duration> hourlyUsageMap = {};
      for (var i in info) {
        // Handle usage that spans multiple hours
        var currentTime = i.startDate;
        var remainingUsage = i.usage;

        while (currentTime.isBefore(i.endDate) && remainingUsage > Duration.zero) {
          final currentHour = DateTime(
            currentTime.year,
            currentTime.month,
            currentTime.day,
            currentTime.hour,
          );
          final nextHour = currentHour.add(const Duration(hours: 1));
          final endTime = i.endDate.isBefore(nextHour) ? i.endDate : nextHour;
          
          // Calculate usage for this hour
          final usageInThisHour = endTime.difference(currentTime);
          final usageToAdd = usageInThisHour > remainingUsage ? remainingUsage : usageInThisHour;
          
          // Ensure we don't exceed 60 minutes per hour
          final existingUsage = hourlyUsageMap[currentHour] ?? Duration.zero;
          final totalUsage = existingUsage + usageToAdd;
          hourlyUsageMap[currentHour] = Duration(minutes: totalUsage.inMinutes.clamp(0, 60));
          
          remainingUsage -= usageToAdd;
          currentTime = nextHour;
        }
      }

      // Fill in missing hours with zero duration
      final currentHour = DateTime.now().hour;
      for (int i = 0; i < 24; i++) {
        final hour = DateTime(
          startTime.year,
          startTime.month,
          startTime.day,
          i,
        );
        // Only include hours up to the current hour
        if (i <= currentHour) {
          hourlyUsageMap.putIfAbsent(hour, () => Duration.zero);
        }
      }

      final result = hourlyUsageMap.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));
      
      return result;
    } catch (e) {
      debugPrint('Error getting hourly usage: $e');
      return [];
    }
  }

  Future<void> startMonitoring(String packageName, Duration limit) async {
    final prefs = await SharedPreferences.getInstance();
    final limits = await _getAppLimits();
    limits[packageName] = limit.inMinutes;
    await prefs.setString('app_limits', limits.toString());
  }

  Future<void> stopMonitoring(String packageName) async {
    final prefs = await SharedPreferences.getInstance();
    final limits = await _getAppLimits();
    limits.remove(packageName);
    await prefs.setString('app_limits', limits.toString());
  }

  Future<Map<String, int>> _getAppLimits() async {
    final prefs = await SharedPreferences.getInstance();
    final limitsStr = prefs.getString('app_limits');
    if (limitsStr == null) return {};
    
    try {
      final Map<String, dynamic> decoded = Map<String, dynamic>.from(
        Map.from(limitsStr as Map)
      );
      return decoded.map((key, value) => MapEntry(key, value as int));
    } catch (e) {
      debugPrint('Error parsing app limits: $e');
      return {};
    }
  }

  Future<void> checkLimits() async {
    final limits = await _getAppLimits();
    final usage = await getAppUsage();

    for (final entry in limits.entries) {
      final packageName = entry.key;
      final limitMinutes = entry.value;
      final appUsage = usage[packageName] ?? Duration.zero;

      if (appUsage.inMinutes >= limitMinutes) {
        // Notify limit reached
        debugPrint('$packageName has reached its limit');
      } else if (appUsage.inMinutes >= limitMinutes - 5) {
        // Notify approaching limit
        debugPrint('$packageName is approaching its limit');
      }
    }
  }
}

// Mock Application class for web
class MockWebApp implements Application {
  @override
  final String appName;
  @override
  final String packageName;

  MockWebApp({
    required this.appName,
    required this.packageName,
  });

  @override
  String get apkFilePath => '';

  @override
  ApplicationCategory get category => ApplicationCategory.game;

  @override
  String get dataDir => '';

  @override
  bool get enabled => true;

  @override
  int get installTimeMillis => 0;

  @override
  bool get systemApp => false;

  @override
  int get updateTimeMillis => 0;

  @override
  String get versionName => '1.0.0';

  @override
  int get versionCode => 1;

  @override
  Future<bool> openApp() async => true;

  @override
  Future<bool> openSettingsScreen() async => true;

  @override
  Future<bool> uninstallApp() async => true;
}
