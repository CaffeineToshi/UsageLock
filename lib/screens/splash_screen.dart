import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/app_usage_provider.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SplashScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  bool _showContinueButton = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);

    _controller.forward();

    // Show continue button after animation
    _initialize();
  }

  Future<void> _initialize() async {
    final provider = Provider.of<AppUsageProvider>(context, listen: false);
    final appUsageService = provider.appUsageService;
    
    // Request permissions
    final hasPermissions = await appUsageService.requestPermissions();
    
    if (!hasPermissions && mounted) {
      // Show dialog if permissions not granted
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Permissions Required'),
          content: const Text(
            'Usage Lock needs permission to access app usage statistics and '
            'show notifications to function properly.'
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final granted = await appUsageService.requestPermissions();
                if (!granted) {
                  await openAppSettings();  // From permission_handler package
                }
              },
              child: const Text('GRANT PERMISSIONS'),
            ),
          ],
        ),
      );
    }

    // Initialize app usage tracking
    await provider.startPeriodicUpdates();

    if (mounted) {
      setState(() {
        _showContinueButton = true;
      });
    }
  }

  void _onContinuePressed() {
    debugPrint('Continue button pressed');
    widget.onComplete();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF1A1A1A) : colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: isDark 
                        ? colorScheme.primary.withAlpha(40)
                        : colorScheme.primary.withAlpha(25),
                    shape: BoxShape.circle,
                    border: isDark ? Border.all(
                      color: colorScheme.primary.withAlpha(60),
                      width: 2,
                    ) : null,
                  ),
                  child: Icon(
                    Icons.lock_clock,
                    size: 60,
                    color: isDark 
                        ? colorScheme.primary.withAlpha(230)
                        : colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'UsageLock',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark 
                        ? colorScheme.primary.withAlpha(230)
                        : colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Take Control of Your Digital Time',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isDark
                        ? colorScheme.onSurface.withAlpha(200)
                        : colorScheme.onSurface.withAlpha(179),
                  ),
                ),
                const SizedBox(height: 48),
                if (!_showContinueButton)
                  CircularProgressIndicator(
                    color: isDark 
                        ? colorScheme.primary.withAlpha(230)
                        : colorScheme.primary,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ElevatedButton(
                      onPressed: _onContinuePressed,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark 
                            ? colorScheme.primary.withAlpha(230)
                            : colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: isDark ? 4 : 3,
                      ),
                      child: Text(
                        'Continue',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
} 