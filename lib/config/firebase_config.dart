import 'package:firebase_core/firebase_core.dart';

abstract final class FirebaseConfig {
  static const String googleWebClientId =
      '561376071543-7i0f82u8lsghc1u4l1dfeplee5b9s5o4.apps.googleusercontent.com';

  static const FirebaseOptions webOptions = FirebaseOptions(
    apiKey: 'AIzaSyBiszgIFASBNXj4A75H8wq73EODC7sPPeU',
    appId: '1:561376071543:web:3bad901a1abc3a66c49b72',
    messagingSenderId: '561376071543',
    projectId: 'unimate-ai-afa8f',
    authDomain: 'unimate-ai-afa8f.firebaseapp.com',
    storageBucket: 'unimate-ai-afa8f.firebasestorage.app',
  );
}
