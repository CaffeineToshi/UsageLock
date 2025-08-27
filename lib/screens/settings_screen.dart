import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../providers/app_usage_provider.dart';
import '../services/audio_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedRingtone = 'Among Us Role Reveal';
  double _alertTime = 1;
  bool _notificationsEnabled = true;
  bool _vibrationEnabled = true;
  bool _showSystemApps = false;
  int _dailyLimitHours = 4;
  
  final List<String> _ringtones = [
    'Among Us Role Reveal',  // was 'Default'
    'Anime Wow',             // was 'Alert'
    'Sad Violin',           // was 'Bell'
    'VINE BOOM SOUND',      // was 'Digital'
  ];

  final AudioService _audioService = AudioService();
  String? _customRingtonePath;
  String? _customRingtoneName;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final (customPath, customName) = await _audioService.getCustomRingtone();
    
    setState(() {
      _selectedRingtone = prefs.getString('ringtone') ?? 'Among Us Role Reveal';
      _alertTime = prefs.getDouble('alert_time') ?? 1.0;
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      _vibrationEnabled = prefs.getBool('vibration_enabled') ?? true;
      _showSystemApps = prefs.getBool('show_system_apps') ?? false;
      _dailyLimitHours = prefs.getInt('daily_limit_hours') ?? 4;
      _customRingtonePath = customPath;
      _customRingtoneName = customName;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ringtone', _selectedRingtone);
    await prefs.setDouble('alert_time', _alertTime);
    await prefs.setBool('notifications_enabled', _notificationsEnabled);
    await prefs.setBool('vibration_enabled', _vibrationEnabled);
    await prefs.setBool('show_system_apps', _showSystemApps);
    await prefs.setInt('daily_limit_hours', _dailyLimitHours);

    if (mounted) {
      // Update app usage provider
      final provider = Provider.of<AppUsageProvider>(context, listen: false);
      provider.setDailyLimit(Duration(hours: _dailyLimitHours));
    }
  }

  Future<void> _pickAndSetCustomRingtone() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = File(result.files.first.path!);
        final fileName = file.uri.pathSegments.last;

        // Verify file exists and is readable
        if (!await file.exists()) {
          throw Exception('Selected file does not exist');
        }

        // Save the path and name
        await _audioService.saveCustomRingtone(file.path, fileName);

        setState(() {
          _customRingtonePath = file.path;
          _customRingtoneName = fileName;
          _selectedRingtone = 'Custom';
        });

        // Preview the sound after saving
        await _playRingtonePreview();
        await _saveSettings();
      }
    } catch (e) {
      debugPrint('Error setting custom ringtone: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to set custom ringtone: ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _playRingtonePreview() async {
    if (_vibrationEnabled) {
      await HapticFeedback.mediumImpact();
    }

    try {
      debugPrint('Playing ringtone: $_selectedRingtone, custom path: $_customRingtonePath');
      if (_selectedRingtone == 'Custom' && _customRingtonePath != null) {
        await _audioService.playSound(_customRingtonePath);
      } else {
        await _audioService.playSound(null, _selectedRingtone);
      }
    } catch (e) {
      debugPrint('Error playing preview: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to play ringtone: ${e.toString()}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _resetSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text('Are you sure you want to reset all settings to default?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('RESET'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      // Remove custom ringtone
      await _audioService.removeCustomRingtone();
      
      setState(() {
        _selectedRingtone = 'Among Us Role Reveal';
        _alertTime = 1.0;
        _notificationsEnabled = true;
        _vibrationEnabled = true;
        _showSystemApps = false;
        _dailyLimitHours = 4;
        _customRingtonePath = null;
        _customRingtoneName = null;
      });
      await _saveSettings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings reset to default'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: isDark ? 0 : 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            onPressed: _resetSettings,
            tooltip: 'Reset to defaults',
          ),
        ],
      ),
      body: ListView(
        children: [
          _buildSection(
            title: 'Notifications',
        children: [
          SwitchListTile(
            title: const Text('Enable Notifications'),
                subtitle: const Text('Get alerts when usage limits are reached'),
                value: _notificationsEnabled,
                onChanged: (bool value) {
              setState(() {
                    _notificationsEnabled = value;
                _saveSettings();
              });
            },
          ),
              SwitchListTile(
                title: const Text('Vibration'),
                subtitle: const Text('Enable haptic feedback'),
                value: _vibrationEnabled,
                onChanged: (bool value) {
                          setState(() {
                    _vibrationEnabled = value;
                            _saveSettings();
                          });
                },
              ),
            ],
          ),
          _buildSection(
            title: 'Usage Limits',
            children: [
              ListTile(
                title: const Text('Daily Usage Limit'),
                subtitle: Text('$_dailyLimitHours hours'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: _dailyLimitHours > 1 ? () {
                        setState(() {
                          _dailyLimitHours--;
                          _saveSettings();
                        });
                      } : null,
                    ),
                    Text('$_dailyLimitHours h'),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: _dailyLimitHours < 24 ? () {
                        setState(() {
                          _dailyLimitHours++;
                          _saveSettings();
                        });
                      } : null,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Alert Timing'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Slider(
                            min: 0.5,
                            max: 5,
                            divisions: 9,
                            label: '${_alertTime.toStringAsFixed(1)} hours before limit',
                            value: _alertTime,
                          onChanged: (value) {
                            setState(() {
                                _alertTime = value;
                                _saveSettings();
                            });
                          },
                          ),
                        ),
                        SizedBox(
                          width: 50,
                          child: Text(
                            '${_alertTime.toStringAsFixed(1)}h',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          _buildSection(
            title: 'App Settings',
            children: [
              SwitchListTile(
                title: const Text('Show System Apps'),
                subtitle: const Text('Include system applications in usage tracking'),
                value: _showSystemApps,
                onChanged: (bool value) {
                  setState(() {
                    _showSystemApps = value;
                    _saveSettings();
                  });
                },
              ),
              ExpansionTile(
                title: const Text('Notification Sound'),
                subtitle: Text(_selectedRingtone == 'Custom' && _customRingtoneName != null
                    ? _customRingtoneName!
                    : _selectedRingtone),
                children: [
                  ..._ringtones.map((ringtone) {
                    return RadioListTile<String>(
                      title: Text(ringtone),
                      value: ringtone,
                      groupValue: _selectedRingtone,
                      onChanged: (String? value) {
                        if (value != null) {
                          setState(() {
                            _selectedRingtone = value;
                            _saveSettings();
                            _playRingtonePreview();
                          });
                        }
                      },
                      secondary: IconButton(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () => _audioService.playSound(null, ringtone),
                      ),
                    );
                  }),
                  ListTile(
                    leading: const Icon(Icons.add_circle_outline),
                    title: const Text('Add Custom Ringtone'),
                    subtitle: _customRingtoneName != null
                        ? Text(_customRingtoneName!)
                        : const Text('Select an audio file'),
                    onTap: _pickAndSetCustomRingtone,
                    trailing: _customRingtonePath != null
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () {
                              setState(() {
                                _customRingtonePath = null;
                                _customRingtoneName = null;
                                if (_selectedRingtone == 'Custom') {
                                  _selectedRingtone = 'Among Us Role Reveal';
                                }
                                _saveSettings();
                              });
                            },
                          )
                        : null,
                  ),
                  if (_customRingtonePath != null)
                    RadioListTile<String>(
                      title: const Text('Custom'),
                      subtitle: Text(_customRingtoneName!),
                      value: 'Custom',
                      groupValue: _selectedRingtone,
                      onChanged: (String? value) {
                        if (value != null) {
                          setState(() {
                            _selectedRingtone = value;
                            _saveSettings();
                            _playRingtonePreview();
                          });
                        }
                      },
                      secondary: IconButton(
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () => _playRingtonePreview(),
                      ),
                    ),
                ],
              ),
            ],
          ),
          _buildSection(
            title: 'About',
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('How to Use'),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('How to Use'),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text('1. Select apps to monitor from the app selection screen'),
                            SizedBox(height: 8),
                            Text('2. Set your daily usage limits in settings'),
                            SizedBox(height: 8),
                            Text('3. The app will notify you when you\'re approaching your limit'),
                            SizedBox(height: 8),
                            Text('4. View your usage statistics and trends in the home screen'),
                            SizedBox(height: 8),
                            Text('5. Customize notification sounds and other settings here'),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('CLOSE'),
                        ),
                      ],
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Terms & Conditions'),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Terms & Conditions'),
                      content: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Text('1. Usage Data Collection',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('We collect app usage data solely for the purpose of providing usage statistics and limits. This data never leaves your device.'),
                            SizedBox(height: 12),
                            Text('2. Permissions',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('The app requires usage access and notification permissions to function properly.'),
                            SizedBox(height: 12),
                            Text('3. Privacy',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('All data is stored locally on your device. We do not collect or transmit any personal information.'),
                            SizedBox(height: 12),
                            Text('4. Limitations',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            Text('The app is provided "as is" without any warranties. Usage tracking may not be 100% accurate due to system limitations.'),
                          ],
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('CLOSE'),
                        ),
                      ],
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('App Version'),
                subtitle: const Text('1.0.0'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Changes are saved automatically',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withAlpha(179),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}
