import 'package:supabase_flutter/supabase_flutter.dart';

abstract final class SupabaseConfig {
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '561376071543-7i0f82u8lsghc1u4l1dfeplee5b9s5o4.apps.googleusercontent.com',
  );
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://sgclwxpjxkymsyxexqyu.supabase.co',
  );

  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable__xj_Nii9sm9DLW68a7RgCg_Adapa6Oi',
  );

  static Future<void> initialize() =>
      Supabase.initialize(url: url, publishableKey: publishableKey);
}
