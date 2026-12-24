class MaterialDefinition {
  const MaterialDefinition({required this.term, required this.definition});
  final String term;
  final String definition;

  factory MaterialDefinition.fromMap(Map<String, dynamic> map) =>
      MaterialDefinition(
        term: map['term'] as String? ?? '',
        definition: map['definition'] as String? ?? '',
      );
}

class MaterialTopicNotes {
  const MaterialTopicNotes({
    required this.title,
    required this.points,
    required this.definitions,
  });
  final String title;
  final List<String> points;
  final List<MaterialDefinition> definitions;

  factory MaterialTopicNotes.fromMap(Map<String, dynamic> map) =>
      MaterialTopicNotes(
        title: map['title'] as String? ?? '',
        points: (map['points'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        definitions: (map['definitions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MaterialDefinition.fromMap)
            .toList(),
      );

  Map<String, dynamic> toMap() => {
    'title': title,
    'points': points,
    'definitions': definitions
        .map((item) => {'term': item.term, 'definition': item.definition})
        .toList(),
  };
}

class AiMaterialResult {
  const AiMaterialResult({
    required this.documentTitle,
    required this.courseId,
    required this.courseName,
    required this.resourceName,
    required this.readingMinutes,
    required this.shortSummary,
    required this.detailedSummary,
    required this.keyPoints,
    required this.definitions,
    required this.shortNotes,
    required this.detailedNotes,
    this.quizId,
  });
  final String documentTitle;
  final String courseId;
  final String courseName;
  final String resourceName;
  final int readingMinutes;
  final String shortSummary;
  final String detailedSummary;
  final List<String> keyPoints;
  final List<MaterialDefinition> definitions;
  final List<MaterialTopicNotes> shortNotes;
  final List<MaterialTopicNotes> detailedNotes;
  final String? quizId;

  factory AiMaterialResult.fromMap(Map<String, dynamic> map) =>
      AiMaterialResult(
        documentTitle: map['documentTitle'] as String? ?? '',
        courseId: map['courseId'] as String? ?? '',
        courseName: map['courseName'] as String? ?? '',
        resourceName: map['resourceName'] as String? ?? '',
        readingMinutes: (map['readingMinutes'] as num?)?.toInt() ?? 0,
        shortSummary: map['shortSummary'] as String? ?? '',
        detailedSummary: map['detailedSummary'] as String? ?? '',
        keyPoints: (map['keyPoints'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(),
        definitions: (map['definitions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MaterialDefinition.fromMap)
            .toList(),
        shortNotes: (map['shortNotes'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MaterialTopicNotes.fromMap)
            .toList(),
        detailedNotes: (map['detailedNotes'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(MaterialTopicNotes.fromMap)
            .toList(),
      );
}

class MaterialSession {
  const MaterialSession({
    required this.result,
    required this.filePath,
    this.savedType,
  });
  final AiMaterialResult result;
  final String filePath;

  /// Set when reopening saved material, which holds only this version of it.
  final String? savedType;
}

/// Notes or a summary that the student saved earlier.
class SavedMaterial {
  const SavedMaterial({
    required this.id,
    required this.isSummary,
    required this.type,
    required this.result,
    this.savedAt,
  });
  final String id;
  final bool isSummary;
  final String type;
  final AiMaterialResult result;
  final DateTime? savedAt;

  factory SavedMaterial.fromMap(
    String id,
    Map<String, dynamic> map, {
    required bool isSummary,
  }) {
    final type =
        map[isSummary ? 'summaryType' : 'notesType'] as String? ?? 'Detailed';
    return SavedMaterial(
      id: id,
      isSummary: isSummary,
      type: type,
      savedAt: map['updatedAt'] as DateTime?,
      result: AiMaterialResult.fromMap({
        ...map,
        type == 'Short' ? 'shortSummary' : 'detailedSummary': map['summary'],
        type == 'Short' ? 'shortNotes' : 'detailedNotes': map['topics'],
      }),
    );
  }
}
