import '../models/student_plan.dart';
import '../models/study_plan_model.dart';
import '../services/study_plan_service.dart';

class StudyPlanController {
  StudyPlanController({StudyPlanService? service})
    : _service = service ?? StudyPlanService();
  final StudyPlanService _service;
  StudyPlanModel? plan;
  String? errorMessage;
  bool isLoading = true;

  /// Set when the student's plan allows no more study plans this month.
  PlanLimitError? limit;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    try {
      plan = await _service.getLatestPlan();
    } catch (_) {
      errorMessage = 'Your saved study plan could not be loaded.';
    }
    isLoading = false;
  }

  Future<bool> generate(int hours) async {
    isLoading = true;
    limit = null;
    errorMessage = null;
    try {
      plan = await _service.generate(hours);
      return true;
    } on ArgumentError catch (error) {
      errorMessage = error.message.toString();
      return false;
    } on StateError catch (error) {
      if (error is PlanLimitError) limit = error;
      errorMessage = error.message;
      return false;
    } catch (_) {
      errorMessage = 'The study plan could not be saved. Please try again.';
      return false;
    } finally {
      isLoading = false;
    }
  }
}
