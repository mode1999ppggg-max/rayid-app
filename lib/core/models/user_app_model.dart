
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
class UserAppModel extends ChangeNotifier {
  bool isLoggedIn = FirebaseAuth.instance.currentUser != null;
  String currentLanguage = 'ar';

  String userName = 'محمد فريد';
  String userUsername = 'mohammed_rayid';
  String userBio = '';
  String userEmail = 'mohammed@rayid.pay';
  String userPhone = '+964 770 000 0000';
  File? profileImage;
  String? profileImageUrl;
  String? profileImageBase64;
  double balanceUSD = 0.0;
  double get balanceIQD => balanceUSD * 1320;
  int points = 0;
  late String referralCode;
  int referralCount = 3;
  int highestGameScore = 0;

  UserAppModel() {
    referralCode = 'RAYID-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
  }

  Future<void> loadPointsFromServer() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      final data = snapshot.data();
      final serverPoints = data?['points'];

      if (serverPoints is int && serverPoints >= 0) {
        points = serverPoints;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Points loading error: $e');
    }
  }

  var supportMessages = [
    {
      'sender': 'support',
      'text': 'مرحباً بك في دعم RAYID PAY. كيف يمكننا خدمتك اليوم؟',
      'time': 'الآن'
    }
  ];

  var chatGroups = [
    {
      'name': 'مجموعة أرباح المنصة الكبرى',
      'members': 1420,
      'lastMsg': 'تم تحديث نظام التفاعل بنجاح!',
      'messages': [
        {'sender': 'أحمد', 'text': 'شباب كيف نعمل استبدال للنقاط؟', 'time': '10:30 ص'},
        {'sender': 'المشرف', 'text': 'عند الوصول إلى 3000 نقطة يمكنك الاستبدال فوراً.', 'time': '11:00 ص'},
      ]
    },
    {
      'name': 'متداولو المحفظة الرقمية',
      'members': 850,
      'lastMsg': 'المحفظة تعمل بشكل ممتاز التجريبي.',
      'messages': [
        {'sender': 'كرار', 'text': 'هل السحب تجريبي حالياً؟', 'time': 'أمس'},
        {'sender': 'علي', 'text': 'نعم، المحفظة تعمل بمحاكاة آمنة ومستقرة.', 'time': 'أمس'},
      ]
    },
  ];

  
Future<bool> changeLanguage(String langCode) async {
  if (langCode != 'ar' && langCode != 'en') return false;

  final firebaseUser = FirebaseAuth.instance.currentUser;

  if (firebaseUser == null) {
    currentLanguage = langCode;
    notifyListeners();
    return true;
  }

  try {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .update({
      'language': langCode,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    currentLanguage = langCode;
    notifyListeners();
    return true;
  } catch (e) {
    debugPrint('Language save error: $e');
    return false;
  }
}

  void addMessageToGroup(int groupIndex, String text) {
    if (text.trim().isEmpty) return;
    var group = chatGroups[groupIndex];
    var messages = group['messages'] as dynamic;
    messages.add({'sender': userName, 'text': text, 'time': 'الآن'});
    group['lastMsg'] = text;
    notifyListeners();
  }

  void createGroup(String groupName) {
    if (groupName.trim().isEmpty) return;
    chatGroups.add({
      'name': groupName,
      'members': 1,
      'lastMsg': 'تم إنشاء المجموعة حديثاً.',
      'messages': [
        {'sender': 'النظام', 'text': 'مرحباً بك في المجموعة الجديدة!', 'time': 'الآن'}
      ]
    });
    notifyListeners();
  }

  void sendSupportMessage(String text) {
    if (text.trim().isEmpty) return;
    supportMessages.add({'sender': 'user', 'text': text, 'time': 'الآن'});
    notifyListeners();

    Future.delayed(const Duration(seconds: 1), () {
      supportMessages.add({
        'sender': 'support',
        'text': currentLanguage == 'ar'
            ? 'تم استلام رسالتك. سيقوم فريق الدعم بالرد قريباً.'
            : 'Message received. Support will reply shortly.',
        'time': 'الآن'
      });
      notifyListeners();
    });
  }

  bool redeemPoints() {
    return false;
  }

  bool joinGameTournament(int entryFeePoints, String gameTitle) {
    if (points >= entryFeePoints) {
      points -= entryFeePoints;
      addActivity('دخول بطولة $gameTitle', '-$entryFeePoints نقطة', false);
      notifyListeners();
      return true;
    }
    return false;
  }

  void verifyAndClaimGameRewards(int actualGameScore, String gameTitle) {
    if (actualGameScore <= 0) return;
    if (actualGameScore > highestGameScore) {
      highestGameScore = actualGameScore;
    }
    int earnedEntertainmentPoints = (actualGameScore / 5).floor();
    if (earnedEntertainmentPoints < 1) earnedEntertainmentPoints = 1;

    points += earnedEntertainmentPoints;
    addActivity(
      'إنجاز لعبة الأركيد: $gameTitle',
      '+$earnedEntertainmentPoints نقطة (Score: $actualGameScore)',
      true,
    );
    notifyListeners();
  }

  Future<String?> loadCurrentUserProfile() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    if (firebaseUser == null) {
      isLoggedIn = false;
      notifyListeners();
      return null;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (!snapshot.exists) {
        return 'لم يتم العثور على بيانات الحساب.';
      }

      final data = snapshot.data() ?? {};

      userName = data['name'] as String? ??
          firebaseUser.displayName ??
          '';
      userUsername = data['username'] as String? ?? '';
      userBio = data['bio'] as String? ?? '';
      userEmail = data['email'] as String? ??
          firebaseUser.email ??
          '';
      userPhone = data['phone'] as String? ?? '';
      profileImageBase64 = data['photoBase64'] as String?;
profileImageUrl = data['photoUrl'] as String?;
      final savedLanguage = data['language'] as String?;
      if (savedLanguage == 'ar' || savedLanguage == 'en') {
        currentLanguage = savedLanguage!;
      }

      await loadPointsFromServer();
      isLoggedIn = true;
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر تحميل بيانات الحساب: $e';
    }
  }

  Future<String?> signUpUser(
    String name,
    String username,
    String email,
    String phone,
    String password,
  ) async {
    try {
      UserCredential credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      if (credential.user != null) {
        userName = name;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .set({
          'uid': credential.user!.uid,
          'name': name,
          'username': username,
          'email': email.trim(),
          'phone': phone,
          'language': currentLanguage,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        userUsername = username;
        userEmail = email;
        userPhone = phone;
        isLoggedIn = true;
        notifyListeners();
        return null;
      }
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    } catch (e) {
      return e.toString();
    }
    return 'Unknown error occurred';
  }

  Future<String?> signInUser(String email, String password) async {
    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        return 'تعذر التحقق من الحساب.';
      }

      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid);

      final snapshot = await userRef.get();

      if (snapshot.exists) {
        final data = snapshot.data() ?? {};

        final savedName = data['name'] as String?;
        userName = savedName?.trim().isNotEmpty == true
            ? savedName!.trim()
            : (firebaseUser.displayName ??
                firebaseUser.email?.split('@').first ?? '');

        userUsername = data['username'] as String? ?? '';
        userBio = data['bio'] as String? ?? '';
        userEmail = data['email'] as String? ??
            firebaseUser.email ?? email.trim();
        userPhone = data['phone'] as String? ?? '';

        final savedLanguage = data['language'] as String?;
        if (savedLanguage == 'ar' || savedLanguage == 'en') {
          currentLanguage = savedLanguage!;
        }
      } else {
        final fallbackName = firebaseUser.displayName ??
            firebaseUser.email?.split('@').first ?? '';

        await userRef.set({
          'uid': firebaseUser.uid,
          'name': fallbackName,
          'username': '',
          'email': firebaseUser.email ?? email.trim(),
          'phone': '',
          'language': currentLanguage,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        userName = fallbackName;
        userUsername = '';
        userEmail = firebaseUser.email ?? email.trim();
        userPhone = '';
      }

      await loadPointsFromServer();
      isLoggedIn = true;
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    } on FirebaseException catch (e) {
      return 'تعذر تحميل بيانات الحساب: ${e.message ?? e.code}';
    } catch (e) {
      return e.toString();
    }
  }

  void signOutUser() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    isLoggedIn = false;
    notifyListeners();
  }

  void deleteAccount() async {
    try {
      await FirebaseAuth.instance.currentUser?.delete();
    } catch (_) {}
    isLoggedIn = false;
    userName = '';
    userUsername = '';
    userEmail = '';
    userPhone = '';
    balanceUSD = 0.0;
    points = 0;
    profileImage = null;
    notifyListeners();
  }

  
Future<String> uploadProfileImage(File image, String uid) async {
  final firebaseUser = FirebaseAuth.instance.currentUser;

  if (firebaseUser == null || firebaseUser.uid != uid) {
    throw Exception('يجب تسجيل الدخول أولاً');
  }

  final idToken = await firebaseUser.getIdToken();

  if (idToken == null || idToken.isEmpty) {
    throw Exception('تعذر التحقق من حسابك');
  }

  final request = http.MultipartRequest(
    'POST',
    Uri.parse(
      'https://site--rayid-pay-backend--ty622yc4dpnn.code.run/profile/image',
    ),
  );

  request.headers['Authorization'] = 'Bearer $idToken';

  request.files.add(
    await http.MultipartFile.fromPath('image', image.path),
  );

  final streamedResponse = await request.send();
  final response = await http.Response.fromStream(streamedResponse);

  final result = jsonDecode(response.body);

  if (response.statusCode != 200 ||
      result is! Map ||
      result['success'] != true ||
      result['photoUrl'] is! String) {
    throw Exception(
      result is Map
          ? result['message'] ?? 'فشل رفع الصورة'
          : 'فشل رفع الصورة',
    );
  }

  return result['photoUrl'] as String;
}


  
Future<void> updateProfile({
  String? name,
  String? username,
  String? email,
  String? phone,
  String? bio,
  File? image,
}) async {
  final firebaseUser = FirebaseAuth.instance.currentUser;

  if (firebaseUser == null) {
    throw Exception('يجب تسجيل الدخول أولاً');
  }

  final Map<String, dynamic> updates = {
    'updatedAt': FieldValue.serverTimestamp(),
  };
  if (bio != null) {
  updates['bio'] = bio.trim();
  }
  if (name != null) {
    updates['name'] = name.trim();
  }

  if (username != null) {
    updates['username'] = username.trim();
  }

  if (phone != null) {
    updates['phone'] = phone.trim();
  }
  String? uploadedPhotoUrl;

  if (image != null) {
    uploadedPhotoUrl = await uploadProfileImage(
      image,
      firebaseUser.uid,
    );

    updates['photoUrl'] = uploadedPhotoUrl;
    updates['photoBase64'] = FieldValue.delete();
  }

  await FirebaseFirestore.instance
      .collection('users')
      .doc(firebaseUser.uid)
      .update(updates);

  if (name != null) userName = name.trim();
  if (username != null) userUsername = username.trim();
  if (phone != null) userPhone = phone.trim();
  if (bio != null) userBio = bio.trim();
  if (image != null) {
    profileImageUrl = uploadedPhotoUrl;
    profileImageBase64 = null;
    profileImage = image;
  }

  notifyListeners();
}


  void processWithdrawal(String method, String details, double amountIQD) {
    double deductedUSD = amountIQD / 1320;
    balanceUSD -= deductedUSD;
    activities.insert(0, {
      'title': 'طلب سحب تجريبي عبر $method',
      'amount': '-${amountIQD.toStringAsFixed(0)} د.ع',
      'time': 'الآن (محاكاة)',
      'isPositive': false,
    });
    notifyListeners();
  }

  void addActivity(String title, String amount, bool isPositive) {
    activities.insert(0, {
      'title': title,
      'amount': amount,
      'time': 'الآن',
      'isPositive': isPositive,
    });
    notifyListeners();
  }

  var activities = [
    {
      'title': 'Amazon Simulation',
      'amount': r'+$145.99',
      'time': 'نشاط تجاري',
      'isPositive': true
    },
    {
      'title': 'App Store Simulation',
      'amount': r'-$99.00',
      'time': 'متجر التطبيقات',
      'isPositive': false
    },
    {
      'title': 'Tesla Motors Simulation',
      'amount': r'+$1,200.00',
      'time': 'أرباح استثمارية',
      'isPositive': true
    },
  ];
}

