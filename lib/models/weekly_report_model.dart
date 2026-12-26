/// What the AI wrote about one week of studying.
class WeeklyReportModel {
  const WeeklyReportModel({
    required this.weekStart,
    required this.headline,
    required this.summary,
    required this.wentWell,
    required this.needsWork,
    required this.nextSteps,
    required this.createdAt,
  });

  /// The Monday of the week in which the report was made.
  final DateTime weekStart;
  final String headline;
  final String summary;
  final List<String> wentWell;
  final List<String> needsWork;
  final List<String> nextSteps;
  final DateTime createdAt;

  factory WeeklyReportModel.fromMap(Map<String, dynamic> map) {
    List<String> texts(String key) => [
      for (final item in map[key] as List? ?? const []) item.toString(),
    ];
    DateTime date(String key) =>
        map[key] is DateTime ? map[key] as DateTime : DateTime.now();
    return WeeklyReportModel(
      weekStart: date('weekStart'),
      headline: map['headline'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
      wentWell: texts('wentWell'),
      needsWork: texts('needsWork'),
      nextSteps: texts('nextSteps'),
      createdAt: date('createdAt'),
    );
  }

  Map<String, dynamic> toMap() => {
    'weekStart': weekStart,
    'headline': headline,
    'summary': summary,
    'wentWell': wentWell,
    'needsWork': needsWork,
    'nextSteps': nextSteps,
    'createdAt': createdAt,
  };
}
