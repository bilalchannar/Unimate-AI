class PlannerTaskModel {
  const PlannerTaskModel({
    required this.taskId,
    required this.title,
    required this.description,
    required this.taskType,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.dueDate,
    required this.dueTime,
    required this.priority,
    this.isCompleted = false,
    this.repeatsWeekly = false,
    this.skippedDays = const [],
  });

  final String taskId;
  final String title;
  final String description;
  final String taskType;
  final String courseId;
  final String courseName;
  final String courseCode;
  final DateTime dueDate;
  final String dueTime;
  final String priority;
  final bool isCompleted;

  /// A class that is held again every week from [dueDate] on.
  final bool repeatsWeekly;

  /// Days, written yyyy-MM-dd, on which a weekly class is not held.
  final List<String> skippedDays;

  static String dayKey(DateTime day) =>
      '${day.year}-${'${day.month}'.padLeft(2, '0')}-${'${day.day}'.padLeft(2, '0')}';

  /// When this item starts on [day], or null if it does not take place then.
  DateTime? startOn(DateTime day) {
    final first = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final date = DateTime(day.year, day.month, day.day);
    if (date == first) return skips(date) ? null : dueDate;
    if (!repeatsWeekly ||
        date.isBefore(first) ||
        date.weekday != first.weekday ||
        skips(date)) {
      return null;
    }
    return DateTime(day.year, day.month, day.day, dueDate.hour, dueDate.minute);
  }

  bool skips(DateTime day) =>
      repeatsWeekly && skippedDays.contains(dayKey(day));

  /// Whether two one-hour classes ever run at the same time.
  bool overlaps(PlannerTaskModel other) {
    if (repeatsWeekly && !other.repeatsWeekly) return other.overlaps(this);
    if (repeatsWeekly &&
        (skippedDays.isNotEmpty || other.skippedDays.isNotEmpty)) {
      return copyWith(skippedDays: [])
          .overlaps(other.copyWith(skippedDays: []));
    }
    // Two weekly classes meet, if at all, in the first week both are running.
    final from = !repeatsWeekly || dueDate.isAfter(other.dueDate)
        ? dueDate
        : other.dueDate;
    for (var i = 0; i < (repeatsWeekly ? 7 : 1); i++) {
      final start = startOn(DateTime(from.year, from.month, from.day + i));
      if (start == null) continue;
      for (var near = -1; near <= 1; near++) {
        final theirs = other.startOn(
          DateTime(start.year, start.month, start.day + near),
        );
        if (theirs != null && theirs.difference(start).inMinutes.abs() < 60) {
          return true;
        }
      }
    }
    return false;
  }

  /// The classes held on [day], each with that day's start in [dueDate].
  static List<PlannerTaskModel> classesOn(
    DateTime day,
    Iterable<PlannerTaskModel> tasks,
  ) => [
    for (final task in tasks)
      if (task.taskType == 'Class')
        if (task.startOn(day) case final start?) task.copyWith(dueDate: start),
  ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));

  PlannerTaskModel copyWith({
    DateTime? dueDate,
    bool? repeatsWeekly,
    List<String>? skippedDays,
  }) => PlannerTaskModel(
    taskId: taskId,
    title: title,
    description: description,
    taskType: taskType,
    courseId: courseId,
    courseName: courseName,
    courseCode: courseCode,
    dueDate: dueDate ?? this.dueDate,
    dueTime: dueTime,
    priority: priority,
    isCompleted: isCompleted,
    repeatsWeekly: repeatsWeekly ?? this.repeatsWeekly,
    skippedDays: skippedDays ?? this.skippedDays,
  );

  factory PlannerTaskModel.fromMap(String id, Map<String, dynamic> map) {
    final date = map['dueDate'];
    return PlannerTaskModel(
      taskId: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      taskType: map['taskType'] as String? ?? 'Assignment',
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      courseCode: map['courseCode'] as String? ?? '',
      dueDate: date is DateTime ? date : DateTime.now(),
      dueTime: map['dueTime'] as String? ?? '',
      priority: map['priority'] as String? ?? 'Medium',
      isCompleted: map['isCompleted'] as bool? ?? false,
      repeatsWeekly: map['repeatsWeekly'] as bool? ?? false,
      skippedDays: (map['skippedDays'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
    );
  }

  Map<String, dynamic> toMap({bool includeCreatedAt = false}) {
    final data = <String, dynamic>{
      'taskId': taskId,
      'title': title.trim(),
      'description': description.trim(),
      'taskType': taskType,
      'courseId': courseId,
      'courseName': courseName,
      'courseCode': courseCode,
      'dueDate': dueDate,
      'dueTime': dueTime,
      'priority': priority,
      'isCompleted': isCompleted,
      if (taskType == 'Class') 'repeatsWeekly': repeatsWeekly,
      if (taskType == 'Class') 'skippedDays': skippedDays,
      'updatedAt': DateTime.now(),
    };
    if (includeCreatedAt) data['createdAt'] = DateTime.now();
    return data;
  }
}
