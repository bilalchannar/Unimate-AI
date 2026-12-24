import '../models/ai_material_model.dart';
import '../services/ai_material_service.dart';

class AiMaterialController {
  AiMaterialController({AiMaterialService? service})
    : _service = service ?? AiMaterialService();
  final AiMaterialService _service;

  Future<AiMaterialResult?> generate({
    required String filePath,
    required String fileName,
    required String courseId,
    required String courseName,
    required String mode,
    String? resourceId,
    String? topic,
    String summaryType = 'Short',
    int questionCount = 10,
    String difficulty = 'Medium',
  }) async => _service.generateContent(
    filePath: filePath,
    fileName: fileName,
    courseId: courseId,
    courseName: courseName,
    mode: mode,
    resourceId: resourceId,
    topic: topic,
    summaryType: summaryType,
    questionCount: questionCount,
    difficulty: difficulty,
  );

  Future<List<SavedMaterial>> loadSaved() => _service.loadSaved();
  Future<void> deleteSaved(SavedMaterial item) => _service.deleteSaved(item);
  Future<void> saveSummary(AiMaterialResult result, String type) =>
      _service.saveSummary(result, type);
  Future<void> saveNotes(AiMaterialResult result, String type) =>
      _service.saveNotes(result, type);
}
