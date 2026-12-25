/// Generated Firebase & Firestore configuration for the free Starter Tier
/// project backing SettleFlow. Keep in sync with `firebase-applet-config.json`.
abstract final class FirebaseConfig {
  static const String projectId = 'distinguished-palace-83zd3';
  static const String projectNumber = '932512492455';
  static const String appId = '1:932512492455:web:d6c3defded376043eda482';
  static const String apiKey = 'AIzaSyAW2ZOTyA-m3LgbTFzoKEh0Ydo_T8ITGsE';
  static const String authDomain = 'distinguished-palace-83zd3.firebaseapp.com';
  static const String storageBucket = 'distinguished-palace-83zd3.firebasestorage.app';
  static const String messagingSenderId = '932512492455';
  static const String firestoreDatabaseId = 'settleflow-db';
  static const String region = 'asia-east1';

  static Uri firestoreDocumentUri(String documentPath) {
    return Uri.parse(
      'https://firestore.googleapis.com/v1/projects/$projectId/'
      'databases/$firestoreDatabaseId/documents/$documentPath',
    );
  }
}
