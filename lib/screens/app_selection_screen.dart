import 'package:flutter/material.dart';
import 'package:device_apps/device_apps.dart';
import 'package:provider/provider.dart';
import '../providers/app_usage_provider.dart';

class AppSelectionScreen extends StatefulWidget {
  const AppSelectionScreen({super.key});

  @override
  State<AppSelectionScreen> createState() => _AppSelectionScreenState();
}

class _AppSelectionScreenState extends State<AppSelectionScreen> {
  List<Application> _apps = [];
  bool _isLoading = true;
  String _searchQuery = '';
  bool _showSystemApps = false;

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    setState(() => _isLoading = true);
    try {
      final apps = await DeviceApps.getInstalledApplications(
        onlyAppsWithLaunchIntent: true,
        includeSystemApps: _showSystemApps,
        includeAppIcons: true,
      );
      
      // Sort apps by name
      apps.sort((a, b) => a.appName.compareTo(b.appName));
      
      setState(() {
        _apps = apps;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to load apps. Please try again.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _showLimitDialog(BuildContext context, Application app) {
    int selectedHours = 1;
    bool remindBefore = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Set Limit for ${app.appName}'),
              const SizedBox(height: 8),
              Text(
                app.packageName,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daily time limit:'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Slider(
                      min: 1,
                      max: 5,
                      divisions: 4,
                      value: selectedHours.toDouble(),
                      label: '$selectedHours hours',
                      onChanged: (value) {
                        setState(() => selectedHours = value.round());
                      },
                    ),
                  ),
                  Text('$selectedHours h'),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('5-minute reminder'),
                subtitle: const Text('Notify before limit is reached'),
                value: remindBefore,
                onChanged: (value) {
                  setState(() => remindBefore = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            FilledButton(
              onPressed: () {
                final provider = Provider.of<AppUsageProvider>(context, listen: false);
                provider.monitorApp(
                  app.packageName,
                  Duration(hours: selectedHours),
                );
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Now monitoring ${app.appName}'),
                    behavior: SnackBarBehavior.floating,
                    action: SnackBarAction(
                      label: 'UNDO',
                      onPressed: () {
                        // Add undo functionality
                        provider.stopMonitoring(app.packageName);
                      },
                    ),
                  ),
                );
              },
              child: const Text('SET LIMIT'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredApps = _searchQuery.isEmpty
        ? _apps
        : _apps.where((app) =>
            app.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            app.packageName.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select App to Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadApps,
            tooltip: 'Refresh app list',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search apps...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Show system apps'),
                  value: _showSystemApps,
                  onChanged: (value) {
                    setState(() {
                      _showSystemApps = value;
                      _loadApps();
                    });
                  },
                ),
              ],
            ),
          ),
          if (_isLoading)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredApps.isEmpty)
            Expanded(
              child: Center(
                child: Text(
                  _searchQuery.isEmpty
                      ? 'No apps found'
                      : 'No apps match your search',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: filteredApps.length,
                itemBuilder: (context, index) {
                  final app = filteredApps[index] as ApplicationWithIcon;
                  return _buildAppTile(app, Provider.of<AppUsageProvider>(context));
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppTile(Application app, AppUsageProvider provider) {
    final currentLimit = provider.appLimits[app.packageName];
    final usage = provider.appUsage[app.packageName] ?? Duration.zero;
    
    return ListTile(
      leading: Image.memory(
        (app as ApplicationWithIcon).icon,
        width: 40,
        height: 40,
      ),
      title: Text(app.appName),
      subtitle: Text(
        currentLimit != null 
          ? 'Limit: ${provider.formatDuration(currentLimit)}'
          : 'No limit set',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(provider.formatDuration(usage)),
          const SizedBox(width: 8),
          const Icon(Icons.timer_outlined),
        ],
      ),
      onTap: () => _showLimitDialog(context, app),
    );
  }
} 