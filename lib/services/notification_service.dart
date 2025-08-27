import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'audio_service.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final AudioService _audioService = AudioService();
  
  // Notification IDs
  static const int limitWarningId = 1;
  static const int limitReachedId = 2;

  Future<void> initialize() async {
    if (!kIsWeb) {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      
      await _notifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );
    }
  }

  Future<void> showLimitWarning(String appName, Duration remaining) async {
    final title = 'Usage Warning';
    final body = '$appName: ${_formatDuration(remaining)} remaining';
    
    await showNotification(
      id: limitWarningId,
      title: title,
      body: body,
      importance: Importance.high,
    );
  }

  Future<void> showLimitReached(String appName) async {
    final title = 'Time Limit Reached';
    final body = 'You have reached your daily limit for $appName';
    
    await showNotification(
      id: limitReachedId,
      title: title,
      body: body,
      importance: Importance.max,
    );
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    Importance importance = Importance.defaultImportance,
  }) async {
    if (kIsWeb) {
      final selectedRingtone = await _getSelectedRingtone();
      await _audioService.playNotificationSound(selectedRingtone);
      return;
    }

    final selectedRingtone = await _getSelectedRingtone();
    
    final androidDetails = AndroidNotificationDetails(
      'usage_lock_channel',
      'Usage Lock Notifications',
      channelDescription: 'Notifications for app usage limits',
      importance: importance,
      priority: Priority.high,
      playSound: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentSound: true,
    );

    await _notifications.show(
      id,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      ),
    );

    await _audioService.playNotificationSound(selectedRingtone);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes < 60) {
      return '$minutes minutes';
    }
    final hours = duration.inHours;
    final remainingMinutes = minutes % 60;
    return '$hours hours ${remainingMinutes > 0 ? "$remainingMinutes minutes" : ""}';
  }

  Future<String> _getSelectedRingtone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('ringtone') ?? 'Among Us Role Reveal';
  }
} 