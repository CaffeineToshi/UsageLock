import 'package:flutter/foundation.dart';
import 'package:usage_lock/services/notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class MockNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<void> showLimitWarning(String appName, Duration remaining) async {
    // Mock implementation
    debugPrint('Mock: Warning for $appName, $remaining remaining');
  }

  @override
  Future<void> showLimitReached(String appName) async {
    // Mock implementation
    debugPrint('Mock: Limit reached for $appName');
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    Importance importance = Importance.defaultImportance,
  }) async {
    // Mock implementation
    debugPrint('Mock: Notification - $title: $body');
  }
} 