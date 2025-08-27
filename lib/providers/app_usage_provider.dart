import 'package:flutter/foundation.dart';
import 'package:device_apps/device_apps.dart';
import '../services/app_usage_service.dart';
import '../services/notification_service.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:flutter/services.dart';

class AppUsageProvider extends ChangeNotifier {
  final AppUsageService appUsageService;
  final NotificationService _notificationService;
  bool isLoading = true;
  List<Application> installedApps = [];
  Map<String, Duration> appUsage = {};
  Map<String, String> appNames = {};
  
  Duration totalDailyUsage = Duration.zero;
  Duration dailyLimit = const Duration(hours: 4); // Default limit
  List<MapEntry<DateTime, Duration>> hourlyUsage = [];

  Timer? _updateTimer;
  Timer? _checkLimitTimer;

  Map<String, Duration> appLimits = {};
  Map<String, DateTime> lastNotifications = {};

  // Track when notifications were last shown for each app
  final Map<String, DateTime> _lastNotifications = {};

  AppUsageProvider(this.appUsageService, this._notificationService) {
    _initializeData();
  }

  Future<void> _initializeData() async {
    await _loadAppLimits();
    if (kIsWeb) {
      // Faster initialization for web
      await Future.wait([
        _loadMockData(),
        Future.delayed(const Duration(milliseconds: 500)), // Minimum loading time
      ]);
    } else {
      await refresh();
    }
    startPeriodicUpdates();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _loadMockData() async {
    installedApps = await appUsageService.getInstalledApps();
    appUsage = await appUsageService.getAppUsage();
    appNames = await appUsageService.getAppNames(installedApps);
    
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    
    hourlyUsage = await appUsageService.getHourlyUsage(
      startTime: startOfDay,
      endTime: now,
    );

    totalDailyUsage = _calculateTotalUsage();
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _checkLimitTimer?.cancel();
    super.dispose();
  }

  Future<void> startPeriodicUpdates() async {
    _updateTimer?.cancel();
    _checkLimitTimer?.cancel();

    // Update usage data every 5 minutes
    _updateTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => refresh(),
    );

    // Check limits every minute
    _checkLimitTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _checkLimits(),
    );
  }

  Future<void> refresh() async {
    if (isLoading) return;
    
    isLoading = true;
    notifyListeners();

    try {
      installedApps = await appUsageService.getInstalledApps();
      appUsage = await appUsageService.getAppUsage();
      appNames = await appUsageService.getAppNames(installedApps);
      
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      
      hourlyUsage = await appUsageService.getHourlyUsage(
        startTime: startOfDay,
        endTime: now,
      );

      totalDailyUsage = _calculateTotalUsage();
      await _checkLimits();
    } catch (e) {
      debugPrint('Error refreshing data: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _checkLimits() async {
    if (kIsWeb) return;

    for (final entry in appLimits.entries) {
      final packageName = entry.key;
      final limit = entry.value;
      final usage = appUsage[packageName] ?? Duration.zero;
      final appName = appNames[packageName] ?? packageName;

      if (usage >= limit) {
        // Only show notification once per hour
        final lastNotification = _lastNotifications[packageName];
        final now = DateTime.now();
        if (lastNotification == null ||
            now.difference(lastNotification) > const Duration(hours: 1)) {
          await _notificationService.showLimitReached(appName);
          _lastNotifications[packageName] = now;
        }
      } else {
        final remaining = limit - usage;
        if (remaining <= const Duration(minutes: 5)) {
          // Show warning notification once per limit approach
          final lastNotification = _lastNotifications[packageName];
          final now = DateTime.now();
          if (lastNotification == null ||
              now.difference(lastNotification) > const Duration(minutes: 5)) {
            await _notificationService.showLimitWarning(appName, remaining);
            _lastNotifications[packageName] = now;
          }
        }
      }
    }
  }

  Duration _calculateTotalUsage() {
    return appUsage.values.fold(
      Duration.zero,
      (total, duration) => total + duration,
    );
  }

  double get usageProgress {
    return totalDailyUsage.inMinutes / dailyLimit.inMinutes;
  }

  String get formattedTotalUsage {
    final hours = totalDailyUsage.inHours;
    final minutes = totalDailyUsage.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }

  String get formattedDailyLimit {
    return '${dailyLimit.inHours}h limit';
  }

  void setAppLimit(String packageName, Duration limit) {
    appLimits[packageName] = limit;
    appUsageService.startMonitoring(packageName, limit);
    _saveAppLimits();
    notifyListeners();
  }

  void removeAppLimit(String packageName) {
    appLimits.remove(packageName);
    appUsageService.stopMonitoring(packageName);
    _saveAppLimits();
    notifyListeners();
  }

  int getAppLimit(String packageName) => 120; // Default limit

  // Add method to get formatted time for specific duration
  String formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  // Add method to get usage for specific hour
  Duration getUsageForHour(DateTime hour) {
    return hourlyUsage
        .firstWhere(
          (entry) => entry.key.hour == hour.hour,
          orElse: () => MapEntry(hour, Duration.zero),
        )
        .value;
  }

  void setDailyLimit(Duration limit) {
    dailyLimit = limit;
    notifyListeners();
  }

  void monitorApp(String packageName, Duration limit) {
    appLimits[packageName] = limit;
    _saveAppLimits();
    notifyListeners();
  }

  Future<void> _saveAppLimits() async {
    final prefs = await SharedPreferences.getInstance();
    final limitsMap = appLimits.map(
      (key, value) => MapEntry(key, value.inMinutes),
    );
    await prefs.setString('app_limits', jsonEncode(limitsMap));
  }

  Future<void> _loadAppLimits() async {
    final prefs = await SharedPreferences.getInstance();
    final limitsString = prefs.getString('app_limits');
    if (limitsString != null) {
      final limitsMap = jsonDecode(limitsString) as Map<String, dynamic>;
      appLimits = limitsMap.map(
        (key, value) => MapEntry(key, Duration(minutes: value as int)),
      );
    }
  }

  void checkAppLimits() {
    for (final entry in appUsage.entries) {
      final limit = appLimits[entry.key];
      if (limit == null) continue;

      if (entry.value >= limit) {
        // App has reached its limit
        _lockApp(entry.key);
      } else if (entry.value >= limit - const Duration(minutes: 5)) {
        // App is within 5 minutes of its limit
        _showRemainingTimeNotification(entry.key);
      }
    }
  }

  void _lockApp(String packageName) async {
    if (kIsWeb) return;
    
    try {
      // Show overlay warning
      await _notificationService.showLimitReached(
        appNames[packageName] ?? packageName
      );
      
      // Close the app if possible
      if (Platform.isAndroid) {
        const platform = MethodChannel('usage_lock/app_control');
        await platform.invokeMethod('closeApp', {'package': packageName});
      }
    } catch (e) {
      debugPrint('Error locking app: $e');
    }
  }

  void _showRemainingTimeNotification(String packageName) {
    final now = DateTime.now();
    final lastNotification = lastNotifications[packageName];
    
    // Only show notification once every minute
    if (lastNotification != null &&
        now.difference(lastNotification) < const Duration(minutes: 1)) {
      return;
    }

    lastNotifications[packageName] = now;
    // Show notification (implement using local_notifications plugin)
    debugPrint('5 minutes remaining for: $packageName');
  }

  void stopMonitoring(String packageName) {
    appLimits.remove(packageName);
    _saveAppLimits();
    notifyListeners();
  }
}
