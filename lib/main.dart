import 'package:flutter/material.dart';

import 'app.dart';
import 'services/firebase_service.dart';
import 'services/app_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPreferences.instance.load();
  await FirebaseService().initialize();
  runApp(const UniMateApp());
}
