import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:usage_lock/main.dart';
import 'package:usage_lock/services/app_usage_service.dart';
import 'package:usage_lock/providers/app_usage_provider.dart';
import 'mocks/app_usage_service_mock.dart';
import 'mocks/notification_service_mock.dart';

void main() {
  late AppUsageService mockService;
  late MockNotificationService mockNotificationService;

  setUp(() async {
    // Initialize SharedPreferences
    SharedPreferences.setMockInitialValues({});
    mockService = MockAppUsageService();
    mockNotificationService = MockNotificationService();
  });

  Widget buildTestApp({required bool isDarkMode}) {
    return ChangeNotifierProvider(
      create: (_) => AppUsageProvider(
        mockService,
        mockNotificationService,
      ),
      child: UsageLockApp(isDarkMode: isDarkMode),
    );
  }

  group('UsageLock App Tests', () {
    testWidgets('Basic UI elements are displayed', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(isDarkMode: false));

      // Verify that the app title is displayed
      expect(find.text('UsageLock'), findsOneWidget);

      // Verify that loading indicator is shown initially
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Verify that theme toggle and settings icons exist
      expect(find.byIcon(Icons.light_mode), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);
    });

    testWidgets('Theme toggle works', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(isDarkMode: false));

      // Initially in light mode
      expect(find.byIcon(Icons.light_mode), findsOneWidget);
      expect(find.byIcon(Icons.dark_mode), findsNothing);

      // Tap theme toggle
      await tester.tap(find.byIcon(Icons.light_mode));
      await tester.pump();

      // Should switch to dark mode
      expect(find.byIcon(Icons.dark_mode), findsOneWidget);
      expect(find.byIcon(Icons.light_mode), findsNothing);
    });

    testWidgets('App usage data is displayed', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(isDarkMode: false));
      await tester.pump(); // First frame
      await tester.pump(const Duration(seconds: 1)); // Wait for data to load

      // Verify app names are displayed
      expect(find.text('Chrome'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);

      // Verify usage times are displayed
      expect(find.text('2.0 hours'), findsOneWidget);
      expect(find.text('1.5 hours'), findsOneWidget);
      expect(find.text('0.8 hours'), findsOneWidget);
    });

    testWidgets('App limit can be set', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(isDarkMode: false));
      await tester.pump(); // First frame
      await tester.pump(const Duration(seconds: 1)); // Wait for data to load

      // Find and ensure timer icon is visible
      final timerIcon = find.widgetWithIcon(IconButton, Icons.timer).first;
      await tester.ensureVisible(timerIcon);
      await tester.pump();

      // Open limit dialog for Chrome
      await tester.tap(timerIcon);
      await tester.pump(); // Dialog animation
      await tester.pump(const Duration(seconds: 1)); // Wait for dialog

      // Verify dialog title
      expect(find.text('Set limit for Chrome'), findsOneWidget);

      // Verify slider exists
      expect(find.byType(Slider), findsOneWidget);

      // Close dialog
      await tester.tap(find.text('Cancel'));
      await tester.pump(); // Dialog animation
      await tester.pump(const Duration(seconds: 1)); // Wait for dialog to close
    });

    testWidgets('Settings screen can be opened', (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp(isDarkMode: false));

      // Tap settings icon
      await tester.tap(find.byIcon(Icons.settings));
      await tester.pump(); // Navigation animation
      await tester.pump(const Duration(seconds: 1)); // Wait for navigation

      // Verify we're on settings screen
      expect(find.text('Settings'), findsOneWidget);
    });

    testWidgets('App monitoring functionality', (WidgetTester tester) async {
      final provider = AppUsageProvider(
        mockService, 
        mockNotificationService,
      );

      // Add actual test assertions
      expect(provider.isLoading, isTrue);
      await provider.refresh();
      expect(provider.isLoading, isFalse);
      expect(provider.installedApps.length, equals(3));  // From mock data
    });
  });
}
