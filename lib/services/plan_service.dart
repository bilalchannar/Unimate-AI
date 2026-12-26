import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/student_plan.dart';
import '../utils/app_constants.dart';
import 'api_service.dart';

/// The student's plan. Supabase holds it and the AI server enforces it, so
/// this only decides what the app shows.
class PlanService {
  const PlanService();

  /// Null while the database has no plans. Everything is allowed then.
  Future<StudentPlan?> load() async {
    try {
      final data = await Supabase.instance.client
          .rpc<Map<String, dynamic>>('my_plan')
          .timeout(SupabaseConfig.wait);
      return StudentPlan.fromMap(data);
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202') return null;
      rethrow;
    }
  }

  /// Whether plans can be bought here, and whether that is only a test.
  Future<({bool available, bool isTest})> payments() async {
    final data = await ApiService().postAi('/payments/info', data: const {});
    return (available: data['available'] == true, isTest: data['test'] == true);
  }

  /// The page on which the student pays for [offer].
  Future<Uri> checkout(
    PlanOffer offer, {
    required int months,
    required bool isWeb,
  }) async {
    final data = await ApiService().postAi(
      '/payments/checkout',
      data: {
        'plan': offer.id,
        'months': months,
        'target': isWeb ? 'web' : 'app',
      },
    );
    final page = Uri.tryParse(data['url'] as String? ?? '');
    // While developing, a stand-in for the payment page may run on this computer.
    final isSafe =
        page?.scheme == 'https' ||
        (!AppConstants.isProduction && page?.host == '127.0.0.1');
    if (page == null || !isSafe) {
      throw StateError(
        'The payment page could not be opened. Try again shortly.',
      );
    }
    return page;
  }

  /// Asks whether a payment has arrived. The plan it started, or null.
  Future<String?> confirm() async {
    final data = await ApiService().postAi('/payments/confirm', data: const {});
    return data['plan'] as String?;
  }
}
