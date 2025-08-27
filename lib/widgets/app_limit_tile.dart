import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:device_apps/device_apps.dart';
import 'package:flutter/foundation.dart';
import '../providers/app_usage_provider.dart';

class AppLimitTile extends StatelessWidget {
  final Application app;

  const AppLimitTile({
    super.key,
    required this.app,
  });

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppUsageProvider>(context);
    final usage = provider.appUsage[app.packageName] ?? Duration.zero;
    final limit = provider.getAppLimit(app.packageName);
    final usageHours = usage.inMinutes / 60;
    final limitHours = limit / 60;

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      child: ListTile(
        leading: SizedBox(
          width: 40,
          height: 40,
          child: kIsWeb
              ? Icon(
                  Icons.android,
                  size: 40,
                  color: Theme.of(context).primaryColor,
                )
              : app is ApplicationWithIcon
                  ? Image.memory(
                      (app as ApplicationWithIcon).icon,
                      width: 40,
                      height: 40,
                      fit: BoxFit.contain,
                    )
                  : const Icon(Icons.android),
        ),
        title: Text(app.appName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${usageHours.toStringAsFixed(1)} hours',
            ),
            Text(
              'Limit: ${limitHours.toStringAsFixed(1)} hours',
            ),
            LinearProgressIndicator(
              value: usageHours / limitHours,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(
                usageHours >= limitHours ? Colors.red : Colors.green,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.timer),
          onPressed: () => _showLimitDialog(context),
        ),
      ),
    );
  }

  void _showLimitDialog(BuildContext context) {
    final provider = Provider.of<AppUsageProvider>(context, listen: false);
    final currentLimit = provider.getAppLimit(app.packageName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Set limit for ${app.appName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Set daily limit (1-5 hours)'),
            StatefulBuilder(
              builder: (context, setState) => Slider(
                min: 60,
                max: 300,
                divisions: 48,
                label: '${(currentLimit / 60).toStringAsFixed(1)} hours',
                value: currentLimit.toDouble(),
                onChanged: (value) {
                  provider.setAppLimit(
                    app.packageName,
                    Duration(minutes: value.round()),
                  );
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
