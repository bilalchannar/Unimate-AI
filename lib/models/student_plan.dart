/// Thrown when the student's plan does not allow something. Screens then offer
/// the plans, see showProblem().
class PlanLimitError extends StateError {
  PlanLimitError(super.message);
}

/// One plan, with what it allows in a month.
class PlanOffer {
  const PlanOffer({
    required this.id,
    required this.rank,
    required this.monthPrice,
    required this.semesterPrice,
    required this.limits,
    required this.pdfPages,
    required this.quizQuestions,
    required this.storageMb,
    required this.savesPdf,
  });

  final String id;
  final int rank;

  /// In rupees. A semester is five months.
  final int monthPrice;
  final int semesterPrice;

  /// How often each kind of AI answer can be made: tutor, materials,
  /// study_plans and reports.
  final Map<String, int> limits;
  final int pdfPages;
  final int quizQuestions;
  final int storageMb;
  final bool savesPdf;

  String get name => '${id[0].toUpperCase()}${id.substring(1)}';
  int get storageBytes => storageMb * 1024 * 1024;

  /// What a semester saves compared with five single months, in percent.
  int get saving => monthPrice == 0
      ? 0
      : (100 - semesterPrice / (monthPrice * 5) * 100).round();

  factory PlanOffer.fromMap(Map<String, dynamic> map) => PlanOffer(
    id: map['id'] as String,
    rank: map['rank'] as int,
    monthPrice: map['month_price'] as int,
    semesterPrice: map['semester_price'] as int,
    limits: {
      for (final kind in ['tutor', 'materials', 'study_plans', 'reports'])
        kind: map[kind] as int,
    },
    pdfPages: map['pdf_pages'] as int,
    quizQuestions: map['quiz_questions'] as int,
    storageMb: map['storage_mb'] as int,
    savesPdf: map['pdf_export'] as bool,
  );
}

/// The plan the student is on, and what is used of it.
class StudentPlan {
  const StudentPlan({
    required this.offer,
    required this.offers,
    required this.usage,
    required this.storageUsed,
    required this.periodEnds,
    this.endsAt,
  });

  final PlanOffer offer;
  final List<PlanOffer> offers;
  final Map<String, int> usage;
  final int storageUsed;

  /// When the monthly limits start again.
  final DateTime periodEnds;

  /// When a paid plan ends. Null on the free plan.
  final DateTime? endsAt;

  int used(String kind) => usage[kind] ?? 0;
  bool hasSpaceFor(int bytes) => storageUsed + bytes <= offer.storageBytes;

  factory StudentPlan.fromMap(Map<String, dynamic> map) {
    final offers = [
      for (final item in map['plans'] as List)
        PlanOffer.fromMap(item as Map<String, dynamic>),
    ];
    final endsAt = map['endsAt'] as String?;
    return StudentPlan(
      offer: offers.firstWhere((offer) => offer.id == map['plan']),
      offers: offers,
      usage: Map<String, int>.from(map['usage'] as Map),
      storageUsed: map['storageUsed'] as int,
      periodEnds: DateTime.parse(map['periodEnds'] as String).toLocal(),
      endsAt: endsAt == null ? null : DateTime.parse(endsAt).toLocal(),
    );
  }
}
