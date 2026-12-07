import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'locale_service.dart';
import 'prayer_notification_service.dart';

class AuthSyncService {
  static bool isFirebaseReady = false;

  static Future<void> initFirebaseSafely() async {
    try {
      await Firebase.initializeApp();
      isFirebaseReady = true;
    } catch (_) {
      isFirebaseReady = false;
    }
  }

  static User? get currentUser {
    if (!isFirebaseReady) return null;
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> signInWithEmail(String email, String password) async {
    if (!isFirebaseReady) {
      return LocaleService.t(
        'Firebase সেটআপ করা হয়নি। android/app ফোল্ডারে google-services.json যোগ করুন।',
        'Firebase is not configured yet. Add google-services.json to android/app/.',
      );
    }
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await restoreFromCloud();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Login failed';
    } catch (e) {
      return e.toString();
    }
  }

  static Future<String?> registerWithEmail(String email, String password) async {
    if (!isFirebaseReady) {
      return LocaleService.t(
        'Firebase সেটআপ করা হয়নি। android/app ফোল্ডারে google-services.json যোগ করুন।',
        'Firebase is not configured yet. Add google-services.json to android/app/.',
      );
    }
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await backupToCloud();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Registration failed';
    } catch (e) {
      return e.toString();
    }
  }

  static Future<String?> signInWithGoogle() async {
    if (!isFirebaseReady) {
      return LocaleService.t(
        'Firebase সেটআপ করা হয়নি। android/app ফোল্ডারে google-services.json যোগ করুন।',
        'Firebase is not configured yet. Add google-services.json to android/app/.',
      );
    }
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return 'Cancelled';
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      await restoreFromCloud();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<void> signOut() async {
    if (!isFirebaseReady) return;
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  static Future<String?> backupToCloud() async {
    final user = currentUser;
    if (user == null) return 'Not signed in';
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, dynamic>{
        'app_language_code': prefs.getString('app_language_code') ?? 'bn',
        'selected_azan_key': prefs.getString('selected_azan_key') ?? 'makkah',
        'app_start_date': prefs.getString('app_start_date') ?? '',
        'total_reading_seconds': prefs.getInt('total_reading_seconds') ?? 0,
        'today_reading_date': prefs.getString('today_reading_date') ?? '',
        'today_reading_seconds': prefs.getInt('today_reading_seconds') ?? 0,
        'last_quran_surah_id': prefs.getInt('last_quran_surah_id'),
        'last_quran_surah_name': prefs.getString('last_quran_surah_name'),
        'last_quran_page': prefs.getInt('last_quran_page') ?? 1,
        'last_hifz_surah_id': prefs.getInt('last_hifz_surah_id'),
        'last_hifz_surah_name': prefs.getString('last_hifz_surah_name'),
        'last_hifz_page': prefs.getInt('last_hifz_page') ?? 1,
        'updated_at': FieldValue.serverTimestamp(),
      };
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(data, SetOptions(merge: true));
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  static Future<String?> restoreFromCloud() async {
    final user = currentUser;
    if (user == null) return 'Not signed in';
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = doc.data()!;
      final prefs = await SharedPreferences.getInstance();

      if (data['app_language_code'] is String) {
        await LocaleService.setLanguage(data['app_language_code'] as String);
      }
      if (data['selected_azan_key'] is String) {
        await PrayerNotificationService.setSelectedAzan(data['selected_azan_key'] as String);
      }
      if (data['app_start_date'] is String && (data['app_start_date'] as String).isNotEmpty) {
        await prefs.setString('app_start_date', data['app_start_date'] as String);
      }
      if (data['total_reading_seconds'] is int) {
        await prefs.setInt('total_reading_seconds', data['total_reading_seconds'] as int);
      }
      if (data['last_quran_surah_id'] is int) {
        await prefs.setInt('last_quran_surah_id', data['last_quran_surah_id'] as int);
      }
      if (data['last_quran_surah_name'] is String) {
        await prefs.setString('last_quran_surah_name', data['last_quran_surah_name'] as String);
      }
      if (data['last_quran_page'] is int) {
        await prefs.setInt('last_quran_page', data['last_quran_page'] as int);
      }
      if (data['last_hifz_surah_id'] is int) {
        await prefs.setInt('last_hifz_surah_id', data['last_hifz_surah_id'] as int);
      }
      if (data['last_hifz_surah_name'] is String) {
        await prefs.setString('last_hifz_surah_name', data['last_hifz_surah_name'] as String);
      }
      if (data['last_hifz_page'] is int) {
        await prefs.setInt('last_hifz_page', data['last_hifz_page'] as int);
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
