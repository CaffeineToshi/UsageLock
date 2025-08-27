import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'screens/settings_screen.dart';
import 'services/app_usage_service.dart';
import 'providers/app_usage_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'screens/splash_screen.dart';
import 'screens/app_selection_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notificationService = NotificationService();
  await notificationService.initialize();

  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('is_dark_mode') ?? true;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create:
              (_) => AppUsageProvider(AppUsageService(), notificationService),
        ),
        Provider.value(value: notificationService),
      ],
      child: UsageLockApp(isDarkMode: isDarkMode),
    ),
  );
}

class UsageLockApp extends StatefulWidget {
  final bool isDarkMode;

  const UsageLockApp({super.key, required this.isDarkMode});

  @override
  State<UsageLockApp> createState() => _UsageLockAppState();
}

class _UsageLockAppState extends State<UsageLockApp> {
  late bool _isDarkMode;
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.isDarkMode;
  }

  Future<void> _toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
    await prefs.setBool('is_dark_mode', _isDarkMode);
  }

  void _navigateToHome(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder:
            (context) => HomeScreen(
              isDarkMode: _isDarkMode,
              onThemeToggle: _toggleTheme,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Usage Lock',
      theme: ThemeData(
        brightness: _isDarkMode ? Brightness.dark : Brightness.light,
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: Builder(
        builder:
            (context) =>
                SplashScreen(onComplete: () => _navigateToHome(context)),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final Function() onThemeToggle;

  const HomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeToggle,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize provider immediately
    final provider = Provider.of<AppUsageProvider>(context, listen: false);
    provider.startPeriodicUpdates();
  }

  // Add pull-to-refresh functionality
  Future<void> _handleRefresh() async {
    final provider = Provider.of<AppUsageProvider>(context, listen: false);
    await provider.refresh();
  }

  @override
  void dispose() {
    final provider = Provider.of<AppUsageProvider>(context, listen: false);
    provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<AppUsageProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return Scaffold(
            backgroundColor: colorScheme.surface,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    'Loading app data...',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: Text(
              'UsageLock',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : colorScheme.primary,
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  widget.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                  color: isDark ? Colors.white70 : colorScheme.primary,
                ),
                onPressed: widget.onThemeToggle,
                tooltip: '${widget.isDarkMode ? "Light" : "Dark"} Mode',
              ),
              IconButton(
                icon: Icon(
                  Icons.settings,
                  color: isDark ? Colors.white70 : colorScheme.primary,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
                tooltip: 'Settings',
              ),
            ],
            backgroundColor: isDark ? Colors.transparent : colorScheme.surface,
            elevation: isDark ? 0 : 2,
          ),
          body: RefreshIndicator(
            onRefresh: _handleRefresh,
            color: colorScheme.primary,
            backgroundColor: colorScheme.surface,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Card(
                      elevation: isDark ? 8 : 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side:
                            isDark
                                ? BorderSide(
                                  color: colorScheme.primary.withAlpha(51),
                                  width: 1,
                                )
                                : BorderSide.none,
                      ),
                      child: InkWell(
                        onTap: () {
                          // Add interaction feedback
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Detailed usage statistics'),
                              backgroundColor: colorScheme.primary,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Today's Usage",
                                    style: TextStyle(
                                      color:
                                          isDark ? Colors.white70 : Colors.grey,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    size: 16,
                                    color:
                                        isDark ? Colors.white30 : Colors.grey,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        provider.formattedTotalUsage,
                                        style: TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.bold,
                                          color:
                                              isDark
                                                  ? Colors.white
                                                  : Colors.black,
                                        ),
                                      ),
                                      Text(
                                        provider.formattedDailyLimit,
                                        style: TextStyle(
                                          color:
                                              isDark
                                                  ? Colors.white60
                                                  : colorScheme.onSurface
                                                      .withAlpha(179),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(
                                    width: 100,
                                    height: 100,
                                    child: Stack(
                                      children: [
                                        CircularProgressIndicator(
                                          value: provider.usageProgress,
                                          strokeWidth: 10,
                                          backgroundColor:
                                              isDark
                                                  ? Colors.white10
                                                  : Colors.grey.withAlpha(30),
                                          color:
                                              provider.usageProgress > 1
                                                  ? Colors.red
                                                  : colorScheme.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Daily Usage Timeline Card
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Daily Usage Timeline',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  provider.formattedTotalUsage,
                                  style: TextStyle(
                                    color: colorScheme.onSurface.withAlpha(179),
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.3,
                              child: LineChart(
                                LineChartData(
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: true,
                                    horizontalInterval: 1,
                                    verticalInterval: 2,
                                    getDrawingHorizontalLine: (value) {
                                      return FlLine(
                                        color: Colors.grey.withAlpha(30),
                                        strokeWidth: 1,
                                      );
                                    },
                                    getDrawingVerticalLine: (value) {
                                      return FlLine(
                                        color: Colors.grey.withAlpha(30),
                                        strokeWidth: 1,
                                      );
                                    },
                                  ),
                                  titlesData: FlTitlesData(
                                    show: true,
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 30,
                                        interval: 4,
                                        getTitlesWidget: (value, meta) {
                                          final hour = value.toInt();
                                          if (hour % 4 == 0) {
                                            return Text(
                                              '${hour == 0 ? '12' : (hour > 12 ? hour - 12 : hour)}${hour >= 12 ? 'pm' : 'am'}',
                                              style: TextStyle(
                                                color: colorScheme.onSurface
                                                    .withAlpha(179),
                                                fontSize: 12,
                                              ),
                                            );
                                          }
                                          return const Text('');
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        interval: 1,
                                        getTitlesWidget: (value, meta) {
                                          return Text(
                                            '${value.toInt()}h',
                                            style: TextStyle(
                                              color: colorScheme.onSurface
                                                  .withAlpha(179),
                                              fontSize: 12,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                    topTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                    rightTitles: const AxisTitles(
                                      sideTitles: SideTitles(showTitles: false),
                                    ),
                                  ),
                                  borderData: FlBorderData(show: false),
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots:
                                          provider.hourlyUsage.map((entry) {
                                            return FlSpot(
                                              entry.key.hour.toDouble(),
                                              entry.value.inMinutes / 60,
                                            );
                                          }).toList(),
                                      isCurved: true,
                                      color: Colors.purple,
                                      barWidth: 2,
                                      dotData: FlDotData(
                                        show: true,
                                        getDotPainter: (
                                          spot,
                                          percent,
                                          barData,
                                          index,
                                        ) {
                                          return FlDotCirclePainter(
                                            radius: 4,
                                            color: Colors.purple,
                                            strokeWidth: 0,
                                          );
                                        },
                                      ),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: Colors.purple.withAlpha(50),
                                      ),
                                    ),
                                  ],
                                  lineTouchData: LineTouchData(
                                    touchTooltipData: LineTouchTooltipData(
                                      tooltipBgColor: colorScheme.surface,
                                      getTooltipItems: (touchedSpots) {
                                        return touchedSpots.map((spot) {
                                          final hour = spot.x.toInt();
                                          final usage = provider.formatDuration(
                                            Duration(
                                              minutes: (spot.y * 60).toInt(),
                                            ),
                                          );
                                          return LineTooltipItem(
                                            '${hour == 0 ? '12' : (hour > 12 ? hour - 12 : hour)}${hour >= 12 ? 'pm' : 'am'}\n$usage',
                                            TextStyle(
                                              color: colorScheme.onSurface,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          );
                                        }).toList();
                                      },
                                    ),
                                  ),
                                  minX: 0,
                                  maxX: 23,
                                  minY: 0,
                                  maxY: 6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _buildLegendItem(
                                    'Mobile App',
                                    Colors.purple,
                                    '10h 14m 29s',
                                  ),
                                  const SizedBox(width: 16),
                                  _buildLegendItem(
                                    'Mobile Web',
                                    Colors.orange,
                                    '0s',
                                  ),
                                  const SizedBox(width: 16),
                                  _buildLegendItem(
                                    'Desktop App',
                                    Colors.green,
                                    '0s',
                                  ),
                                  const SizedBox(width: 16),
                                  _buildLegendItem(
                                    'Desktop Web',
                                    Colors.blue,
                                    '0s',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Total Usage:',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '10h 14m 29s',
                                  style: TextStyle(
                                    color: Colors.purple,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.add_circle_outline),
                        title: const Text('Select App to Monitor'),
                        subtitle: const Text(
                          'Set usage limits for specific apps',
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const AppSelectionScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLegendItem(String label, Color color, String time) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
