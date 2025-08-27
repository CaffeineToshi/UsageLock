class AppUsageInfo {
  final String packageName;
  final Duration usage;
  final DateTime startDate;
  final DateTime endDate;

  AppUsageInfo({
    required this.packageName,
    required this.usage,
    required this.startDate,
    required this.endDate,
  });
} 