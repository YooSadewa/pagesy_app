enum ReadingGoalMetric {
  books('BOOKS', 'Buku'),
  pages('PAGES', 'Halaman'),
  minutes('MINUTES', 'Menit');

  final String apiValue;
  final String label;
  const ReadingGoalMetric(this.apiValue, this.label);

  static ReadingGoalMetric fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'PAGES':
        return ReadingGoalMetric.pages;
      case 'MINUTES':
        return ReadingGoalMetric.minutes;
      case 'BOOKS':
      default:
        return ReadingGoalMetric.books;
    }
  }
}

enum ReadingGoalPeriod {
  yearly('YEARLY', 'Tahunan'),
  monthly('MONTHLY', 'Bulanan'),
  custom('CUSTOM', 'Kustom');

  final String apiValue;
  final String label;
  const ReadingGoalPeriod(this.apiValue, this.label);

  static ReadingGoalPeriod fromApi(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'MONTHLY':
        return ReadingGoalPeriod.monthly;
      case 'CUSTOM':
        return ReadingGoalPeriod.custom;
      case 'YEARLY':
      default:
        return ReadingGoalPeriod.yearly;
    }
  }
}

class ReadingGoalModel {
  final String id;
  final String title;
  final ReadingGoalMetric metricType;
  final ReadingGoalPeriod periodType;
  final int targetValue;
  final int currentValue;
  final double progressPercent;
  final bool onTrack;
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;

  const ReadingGoalModel({
    required this.id,
    required this.title,
    required this.metricType,
    required this.periodType,
    required this.targetValue,
    required this.currentValue,
    required this.progressPercent,
    required this.onTrack,
    required this.startDate,
    required this.endDate,
    required this.isActive,
  });

  factory ReadingGoalModel.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v, [int fb = 0]) =>
        v is num ? v.toInt() : (int.tryParse('$v') ?? fb);
    double toDouble(dynamic v, [double fb = 0]) =>
        v is num ? v.toDouble() : (double.tryParse('$v') ?? fb);

    return ReadingGoalModel(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? 'Target Baca'}',
      metricType: ReadingGoalMetric.fromApi(json['metric_type'] as String?),
      periodType: ReadingGoalPeriod.fromApi(json['period_type'] as String?),
      targetValue: toInt(json['target_value'], 1),
      currentValue: toInt(json['current_value']),
      progressPercent: toDouble(json['progress_percent']),
      onTrack: json['on_track'] == true,
      startDate:
          DateTime.tryParse('${json['start_date'] ?? ''}') ?? DateTime.now(),
      endDate: DateTime.tryParse('${json['end_date'] ?? ''}') ?? DateTime.now(),
      isActive: json['is_active'] == true,
    );
  }
}
