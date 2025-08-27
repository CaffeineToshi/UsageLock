import 'package:just_audio/just_audio.dart' show AudioPlayer;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'dart:io';

class AudioService {
  late final AudioPlayer _player;
  static const _customRingtonePath = 'custom_ringtone_path';
  static const _customRingtoneName = 'custom_ringtone_name';

  // Add mapping for built-in sounds
  static const Map<String, String> _builtInSounds = {
    'Among Us Role Reveal': "assets/sounds/Among Us Role Reveal.mp3",
    'Anime Wow': "assets/sounds/Anime Wow.mp3",
    'Sad Violin': "assets/sounds/Sad Violin.mp3",
    'VINE BOOM SOUND': "assets/sounds/VINE BOOM SOUND.mp3",
  };

  AudioService() {
    try {
      _player = AudioPlayer();
    } catch (e) {
      debugPrint('Error initializing AudioPlayer: $e');
    }
  }

  Future<void> playSound(String? customPath, [String soundName = 'Among Us Role Reveal']) async {
    try {
      await _player.stop();
      
      if (customPath != null && !kIsWeb) {
        // Verify file exists and is readable
        final file = File(customPath);
        if (!await file.exists()) {
          debugPrint('Custom ringtone file not found: $customPath');
          // Fall back to default sound
          await _player.setAsset(_builtInSounds['Among Us Role Reveal']!);
        } else {
          debugPrint('Playing custom path: $customPath');
          await _player.setFilePath(customPath);
        }
      } else {
        debugPrint('Playing sound: $soundName');
        final soundPath = _builtInSounds[soundName] ?? _builtInSounds['Among Us Role Reveal']!;
        debugPrint('Using path: $soundPath');
        await _player.setAsset(soundPath);
      }
      
      await _player.play();
    } catch (e) {
      debugPrint('Error playing sound: $e');
      // Try to recover by recreating the player
      await _player.dispose();
      _player = AudioPlayer();
      // Fall back to default sound
      await _player.setAsset(_builtInSounds['Among Us Role Reveal']!);
      await _player.play();
    }
  }

  Future<void> stopSound() async {
    try {
      await _player.stop();
    } catch (e) {
      debugPrint('Error stopping sound: $e');
    }
  }

  Future<void> dispose() async {
    await _player.dispose();
  }

  Future<void> saveCustomRingtone(String path, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customRingtonePath, path);
    await prefs.setString(_customRingtoneName, name);
  }

  Future<(String?, String?)> getCustomRingtone() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_customRingtonePath);
    final name = prefs.getString(_customRingtoneName);
    return (path, name);
  }

  Future<void> removeCustomRingtone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_customRingtonePath);
    await prefs.remove(_customRingtoneName);
  }

  Future<String> getSelectedRingtonePath(String selectedRingtone) async {
    if (selectedRingtone == 'Custom') {
      final (customPath, _) = await getCustomRingtone();
      if (customPath != null) {
        final file = File(customPath);
        if (await file.exists()) {
          return customPath;
        }
      }
      return _builtInSounds['Among Us Role Reveal']!;
    }
    return _builtInSounds[selectedRingtone] ?? _builtInSounds['Among Us Role Reveal']!;
  }

  // Add method to play notification sound
  Future<void> playNotificationSound(String selectedRingtone) async {
    if (selectedRingtone == 'Custom') {
      final (customPath, _) = await getCustomRingtone();
      await playSound(customPath);
    } else {
      await playSound(null, selectedRingtone);
    }
  }
} 