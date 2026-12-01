import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'core/localization/app_strings.dart';
import 'features/games/virtual_world/presentation/widgets/cyber_grid_painter.dart';
import 'features/games/presentation/screens/games_screen.dart';
import 'features/ads_rewards/presentation/ads_rewards_screen.dart';
import 'features/wallet/presentation/wallet_screen.dart';
import 'features/chat/presentation/chat_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/profile/presentation/edit_profile_screen.dart';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
  options: const FirebaseOptions(
    apiKey: 'AIzaSyBG47Gf-eqG4ntdlRPeWLCX_IMt2Ko7ZBU',
    appId: '1:980811949086:android:d9426f8c37ac299f923a0f',
    messagingSenderId: '980811949086',
    projectId: 'ridepay-9bf93',
    storageBucket: 'ridepay-9bf93.firebasestorage.app',
  ),
).timeout(
  const Duration(seconds: 20),
);
await userModel.loadCurrentUserProfile();
    runApp(const RayidApp());
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xff090711),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Firebase startup error:\n$e',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ================= نموذج البيانات المركزي (UserAppModel) =================
class UserAppModel extends ChangeNotifier {
  bool isLoggedIn = FirebaseAuth.instance.currentUser != null;
  String currentLanguage = 'ar';

  String userName = 'محمد فريد';
  String userUsername = 'mohammed_rayid';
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

  void changeLanguage(String langCode) {
    currentLanguage = langCode;
    notifyListeners();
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
      'messages': [{'sender': 'النظام', 'text': 'مرحباً بك في المجموعة الجديدة!', 'time': 'الآن'}]
    });
    notifyListeners();
  }

  void sendSupportMessage(String text) {
    if (text.trim().isEmpty) return;
    supportMessages.add({'sender': 'user', 'text': text, 'time': 'الآن'});
    notifyListeners();

    Future.delayed(const Duration(seconds: 1), () {
      supportMessages.add({'sender': 'support', 'text': currentLanguage == 'ar' ? 'تم استلام رسالتك. سيقوم فريق الدعم بالرد قريباً.' : 'Message received. Support will reply shortly.', 'time': 'الآن'});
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
    addActivity('إنجاز لعبة الأركيد: $gameTitle', '+$earnedEntertainmentPoints نقطة (Score: $actualGameScore)', true);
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
      userEmail = data['email'] as String? ??
          firebaseUser.email ??
          '';
      userPhone = data['phone'] as String? ?? '';
profileImageBase64 = data['photoBase64'] as String?;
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

  Future<String?> signUpUser(String name, String username, String email, String phone, String password) async {
    try {
      UserCredential credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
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
  final bytes = await image.readAsBytes();
  final encodedImage = base64Encode(bytes);

  if (encodedImage.length > 700000) {
    throw Exception('حجم الصورة كبير، اختر صورة أصغر');
  }

  return encodedImage;
}
  Future<void> updateProfile({
  String? name,
  String? username,
  String? email,
  String? phone,
  File? image,
}) async {
  final firebaseUser = FirebaseAuth.instance.currentUser;

  if (firebaseUser == null) {
    throw Exception('يجب تسجيل الدخول أولاً');
  }

  final Map<String, dynamic> updates = {
    'updatedAt': FieldValue.serverTimestamp(),
  };

  if (name != null) {
    updates['name'] = name.trim();
  }

  if (username != null) {
    updates['username'] = username.trim();
  }

  if (phone != null) {
    updates['phone'] = phone.trim();
  }
  if (image != null) {
    updates['photoBase64'] =
        await uploadProfileImage(image, firebaseUser.uid);
  }
  await FirebaseFirestore.instance
      .collection('users')
      .doc(firebaseUser.uid)
      .update(updates);

  if (name != null) userName = name.trim();
  if (username != null) userUsername = username.trim();
  if (phone != null) userPhone = phone.trim();
  if (image != null) {
  profileImageBase64 = updates['photoBase64'] as String?;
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
    {'title': 'Amazon Simulation', 'amount': r'+$145.99', 'time': 'نشاط تجاري', 'isPositive': true},
    {'title': 'App Store Simulation', 'amount': r'-$99.00', 'time': 'متجر التطبيقات', 'isPositive': false},
    {'title': 'Tesla Motors Simulation', 'amount': r'+$1,200.00', 'time': 'أرباح استثمارية', 'isPositive': true},
  ];
}

final userModel = UserAppModel();

class RayidApp extends StatelessWidget {
  const RayidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: userModel,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'RAYID PAY',
          builder: (context, child) {
            return Directionality(
              textDirection: userModel.currentLanguage == 'ar' ? TextDirection.rtl : TextDirection.ltr,
              child: child!,
            );
          },
          theme: ThemeData.dark().copyWith(
            
scaffoldBackgroundColor: const Color(0xff090711),
primaryColor: const Color(0xff8B5CF6),
colorScheme: const ColorScheme.dark(
  primary: Color(0xff8B5CF6),
  secondary: Color(0xffFFD166),
  surface: Color(0xff171225),
),

            ),
          
          home: userModel.isLoggedIn ? const MainNavigationHub() : const AuthWrapperScreen(),
        );
      },
    );
  }
}

// ================= شاشة المصادقة =================
class AuthWrapperScreen extends StatefulWidget {
  const AuthWrapperScreen({super.key});

  @override
  State<AuthWrapperScreen> createState() => _AuthWrapperScreenState();
}

class _AuthWrapperScreenState extends State<AuthWrapperScreen> {
  bool isSigningUp = false;
  final _emailController = TextEditingController();
  final _passController = TextEditingController();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
 final _otpController = TextEditingController();
 final _newPasswordController = TextEditingController();
final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
bool _showOtpField = false;
bool _showPasswordResetFields = false;
bool _otpHasError = false;
int _otpShakeCount = 0;
bool _otpVerified = false;
  String? _otpResetEmail;
String? _otpResetToken;
  void _submitAuth() async {
    String lang = userModel.currentLanguage;
    if (_emailController.text.isEmpty || _passController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang == 'ar' ? 'يرجى إدخال البريد الإلكتروني وكلمة المرور.' : 'Please enter email and password.'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);
    String? errorResult;

    if (isSigningUp) {
      if (_nameController.text.isEmpty || _usernameController.text.isEmpty || _phoneController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang == 'ar' ? 'يرجى إكمال جميع الحقول المطلوبة.' : 'Please complete all fields.'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
        return;
      }
      errorResult = await userModel.signUpUser(_nameController.text, _usernameController.text, _emailController.text, _phoneController.text, _passController.text);
    } else {
      errorResult = await userModel.signInUser(_emailController.text, _passController.text);
    }

    setState(() => _isLoading = false);
    if (errorResult != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $errorResult'), backgroundColor: Colors.red));
    }
  }
 
  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    final lang = userModel.currentLanguage;

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == 'ar'
                ? 'أدخل بريدك الإلكتروني الصحيح أولاً.'
                : 'Enter a valid email address first.',
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == 'ar'
                ? 'تم إرسال رابط استعادة كلمة المرور إلى بريدك.'
                : 'Password reset link sent to your email.',
          ),
        ),
      );
    } on FirebaseAuthException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == 'ar'
                ? 'تعذر إرسال الرابط. تحقق من البريد وحاول مجدداً.'
                : 'Could not send the link. Check your email and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

Future<void> _requestPasswordResetOtp() async {
  final email = _emailController.text.trim();
  final lang = userModel.currentLanguage;

  if (email.isEmpty || !email.contains('@')) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang == 'ar'
              ? 'أدخل بريدك الإلكتروني الصحيح أولاً.'
              : 'Enter a valid email address first.',
        ),
      ),
    );
    return;
  }

  setState(() => _isLoading = true);

  try {
final response = await http.post(
  Uri.parse(
    'https://site--rayid-pay-backend--ty622yc4dpnn.code.run/auth/request-password-reset-otp',
  ),
  headers: {
    'Content-Type': 'application/json',
  },
  body: jsonEncode({
    'email': email,
  }),
);

final data = jsonDecode(response.body);

if (response.statusCode != 200 || data['success'] != true) {
  throw Exception(
    data['message'] ?? 'Failed to request OTP',
  );
}
    _otpResetEmail = email;
setState(() => _showOtpField = true);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang == 'ar'
              ? 'إذا كان البريد مسجلاً، فستصلك تعليمات التحقق.'
              : 'If the email is registered, verification instructions will arrive.',
        ),
      ),
    );
  } catch (_) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang == 'ar'
              ? 'تعذر طلب رمز التحقق حالياً.'
              : 'Could not request a verification code.',
        ),
      ),
    );
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
} 
 Future<bool> _verifyPasswordResetOtp(String otp) async {
  final email = _otpResetEmail;

  if (email == null || email.isEmpty) {
    return false;
  }

  if (!RegExp(r'^\d{6}$').hasMatch(otp.trim())) {
    return false;
  }

  try {
    final response = await http.post(
  Uri.parse(
    'https://site--rayid-pay-backend--ty622yc4dpnn.code.run/auth/verify-password-reset-otp',
  ),
  headers: {
    'Content-Type': 'application/json',
  },
  body: jsonEncode({
    'email': email,
    'otp': otp.trim(),
  }),
);

final data = jsonDecode(response.body);

if (response.statusCode == 200 &&
    data is Map &&
    data['success'] == true &&
    data['resetToken'] is String) {
  _otpResetToken = data['resetToken'];
  return true;
}
  return false;
  } catch (e) {
    debugPrint('OTP verification error: $e');
    return false;
  }
 }
 Future<bool> _completePasswordReset(String newPassword) async {
  final email = _otpResetEmail;
  final resetToken = _otpResetToken;

  if (email == null ||
      email.isEmpty ||
      resetToken == null ||
      resetToken.isEmpty) {
    return false;
  }

  if (newPassword.length < 8 || newPassword.length > 128) {
    return false;
  }

  try {
    final response = await http.post(
  Uri.parse(
    'https://site--rayid-pay-backend--ty622yc4dpnn.code.run/auth/complete-password-reset',
  ),
  headers: {
    'Content-Type': 'application/json',
  },
  body: jsonEncode({
    'email': email,
    'resetToken': resetToken,
    'newPassword': newPassword,
  }),
);

final data = jsonDecode(response.body);

if (response.statusCode == 200 &&
    data is Map &&
    data['success'] == true) {
  _otpResetToken = null;
  _otpResetEmail = null;
  return true;
}

return false;
} catch (e) {
  debugPrint('Password reset error: $e');
  return false;
  }
      
  }
  Widget _buildAuthField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
  }) {
        return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      cursorColor: const Color(0xffFFD166),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: Colors.white70,
          fontSize: 14,
        ),
        prefixIcon: Icon(
          icon,
          color: const Color(0xffFFD166),
          size: 22,
        ),
        filled: true,
        fillColor: const Color(0xff211832),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 20,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: const Color(0xff8B5CF6).withOpacity(0.45),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: Color(0xffFFD166),
            width: 1.6,
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    String lang = userModel.currentLanguage;
    
return Scaffold(
  backgroundColor: const Color(0xff090711),
  body: Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xff21143A),
          Color(0xff090711),
          Color(0xff090711),
        ],
      ),
    ),
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              const SizedBox(height: 18),

              Center(
                child: Container(
                  width: 108,
                  height: 108,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xff8B5CF6),
                        Color(0xff21143A),
                        Color(0xff090711),
                      ],
                    ),
                    border: Border.all(
                      color: const Color(0xffFFD166),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xff8B5CF6).withOpacity(0.45),
                        blurRadius: 30,
                        spreadRadius: 4,
                      ),
                      BoxShadow(
                        color: const Color(0xffFFD166).withOpacity(0.15),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.diamond_rounded,
                    size: 58,
                    color: Color(0xffFFD166),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Center(
                child: Text(
                  'RAYID PAY',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Color(0xffFFD166),
                    shadows: [
                      Shadow(
                        color: Color(0xff8B5CF6),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),


              Center(
                child: Text(
                  isSigningUp
                      ? (lang == 'ar'
                          ? 'إنشاء حساب جديد'
                          : 'Create Account')
                      : (lang == 'ar'
                          ? 'تسجيل الدخول إلى حسابك'
                          : 'Sign In to Your Dashboard'),
                  style: const TextStyle(
                    color: Color(0xffC4B5FD),
                    fontSize: 15,
                  ),
                ),
              ),

              const SizedBox(height: 35),

              Container(
                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xff2B1B45),
                      Color(0xff120D20),
                      Color(0xff211632),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xffFFD166).withOpacity(0.45),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xff8B5CF6).withOpacity(0.22),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: const Color(0xffFFD166).withOpacity(0.08),
                      blurRadius: 18,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    if (isSigningUp) ...[
                      _buildAuthField(
                        controller: _nameController,
                        label: AppStrings.get(lang, 'fullName'),
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 16),
                      _buildAuthField(
                        controller: _usernameController,
                        label: AppStrings.get(lang, 'username'),
                        icon: Icons.alternate_email,
                      ),
                      const SizedBox(height: 16),
                      _buildAuthField(
                        controller: _phoneController,
                        label: AppStrings.get(lang, 'phone'),
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 16),
                    ],

                    _buildAuthField(
                      controller: _emailController,
                      label: AppStrings.get(lang, 'email'),
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),

                    const SizedBox(height: 16),

                    _buildAuthField(
                      controller: _passController,
                      label: AppStrings.get(lang, 'password'),
                      icon: Icons.lock_outline,
                      obscureText: true,
                    ),

                 
if (!isSigningUp) ...[
  Align(
    alignment: Alignment.centerRight,
    child: TextButton(
      onPressed: _isLoading ? null : _requestPasswordResetOtp,
      child: Text(
        lang == 'ar' ? 'نسيت كلمة المرور؟' : 'Forgot Password?',
        style: const TextStyle(
          color: Color(0xffFFD166),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  ),
],

if (_showOtpField && !isSigningUp) ...[
  const SizedBox(height: 12),
  TweenAnimationBuilder<double>(
  key: ValueKey(_otpShakeCount),
  tween: Tween<double>(begin: 0, end: 1),
  duration: const Duration(milliseconds: 450),
  builder: (context, value, child) {
    final shake = sin(value * pi * 6) * (1 - value) * 9;

    return Transform.translate(
      offset: Offset(shake, 0),
      child: child,
    );
  },
  child: TextField(
    controller: _otpController,
    keyboardType: TextInputType.number,
    maxLength: 6,
    style: const TextStyle(color: Colors.white),
    onChanged: (_) {
      if (_otpHasError || _otpVerified) {
        setState(() {
          _otpHasError = false;
          _otpVerified = false;
        });
      }
    },
    decoration: InputDecoration(
      labelText: lang == 'ar' ? 'رمز التحقق' : 'Verification code',
      labelStyle: const TextStyle(color: Color(0xffFFD166)),
      counterText: '',
      filled: true,
      fillColor: const Color(0xff171225),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: _otpHasError
              ? Colors.red
              : (_otpVerified ? Colors.green : Colors.transparent),
          width: 1.5,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: _otpHasError
              ? Colors.red
              : (_otpVerified ? Colors.green : const Color(0xff8B5CF6)),
          width: 2,
        ),
      ),
    ),
  ),
),
  const SizedBox(height: 12),
if (_otpHasError) ...[
  const SizedBox(height: 8),
  const Text(
    'رمز التحقق غير صحيح، حاول مرة أخرى',
    style: TextStyle(
      color: Colors.red,
      fontSize: 13,
    ),
  ),
],
  SizedBox(
    width: double.infinity,
    height: 50,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffFFD166),
        foregroundColor: const Color(0xff171225),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: _isLoading
    ? null
    : () async {
        final otp = _otpController.text.trim();

        if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('أدخل رمز التحقق المكوّن من 6 أرقام'),
            ),
          );
          return;
        }

        setState(() => _isLoading = true);

        final verified = await _verifyPasswordResetOtp(otp);

        if (!mounted) return;

        setState(() {
  _isLoading = false;
  _otpHasError = !verified;
  _otpVerified = verified;

  if (verified) {
    _showPasswordResetFields = true;
  } else {
    _otpShakeCount++;
  }
});

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              verified
                  ? 'تم التحقق من الرمز بنجاح'
                  : 'الرمز غير صحيح أو انتهت صلاحيته',
            ),
          ),
        );
      },
      child: Text(
        lang == 'ar' ? 'تحقق من الرمز' : 'Verify Code',
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    ),
  ),
],
if (_showPasswordResetFields) ...[
  const SizedBox(height: 16),

  TextField(
    controller: _newPasswordController,
    obscureText: true,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: 'كلمة المرور الجديدة',
      labelStyle: const TextStyle(color: Color(0xffFFD166)),
      filled: true,
      fillColor: const Color(0xff171225),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),

  const SizedBox(height: 12),

  TextField(
    controller: _confirmPasswordController,
    obscureText: true,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      labelText: 'تأكيد كلمة المرور الجديدة',
      labelStyle: const TextStyle(color: Color(0xffFFD166)),
      filled: true,
      fillColor: const Color(0xff171225),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  ),
],
                    if (_showPasswordResetFields) ...[
  const SizedBox(height: 16),
  SizedBox(
    width: double.infinity,
    height: 50,
    child: ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xffFFD166),
        foregroundColor: const Color(0xff171225),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: _isLoading
          ? null
          : () async {
              final newPassword = _newPasswordController.text;
              final confirmPassword =
                  _confirmPasswordController.text;

              if (newPassword.length < 8 ||
                  newPassword.length > 128) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'كلمة المرور يجب أن تكون بين 8 و128 حرفاً',
                    ),
                  ),
                );
                return;
              }

              if (newPassword != confirmPassword) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('كلمتا المرور غير متطابقتين'),
                  ),
                );
                return;
              }

              
              final success =
                  await _completePasswordReset(newPassword);

              if (!mounted) return;

              setState(() {
  _isLoading = false;

  if (success) {
    _showOtpField = false;
    _showPasswordResetFields = false;
    _otpHasError = false;
    _otpVerified = false;

    _otpController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
  }
});

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? 'تم تغيير كلمة المرور بنجاح'
                        : 'تعذر تغيير كلمة المرور، حاول مرة أخرى',
                  ),
                ),
              );
            },
      child: const Text(
        'تغيير كلمة المرور',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    ),
  ),
],
const SizedBox(height: 25),

                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xff8B5CF6),
                          foregroundColor: Colors.white,
                          elevation: 5,
                          shadowColor: const Color(0xffFFD166),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed:
                            _isLoading ? null : _submitAuth,
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Color(0xffFFD166),
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                isSigningUp
                                    ? AppStrings.get(
                                        lang, 'createAccount')
                                    : AppStrings.get(
                                        lang, 'signIn'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              TextButton(
                onPressed: () {
                  setState(() => isSigningUp = !isSigningUp);
                },
                child: Text(
                  isSigningUp
                      ? (lang == 'ar'
                          ? 'لديك حساب بالفعل؟ تسجيل الدخول'
                          : 'Already have an account? Sign In')
                      : (lang == 'ar'
                          ? 'ليس لديك حساب؟ إنشاء حساب جديد'
                          : 'Need an account? Create one'),
                  style: const TextStyle(
                    color: Color(0xffFFD166),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}
    // ================= مركز التنقل السفلي =================
class MainNavigationHub extends StatefulWidget {
  final int initialIndex;
  const MainNavigationHub({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationHub> createState() => MainNavigationHubState();
}

class MainNavigationHubState extends State<MainNavigationHub> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    String lang = userModel.currentLanguage;

    
final List<Widget> pages = [
  HomeScreen(userModel: userModel),
  AdsRewardsScreen(lang: lang),
  const WalletScreen(),
  GamesScreen(lang: lang),
  ChatScreen(userModel: userModel),
  SettingsScreen(
    userModel: userModel,
    onEditProfile: () {
      Navigator.push(
        context,
        MaterialPageRoute(
        builder: (context) => EditProfileScreen(userModel: userModel),
        ),
      );
    },
  ),
];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xff090711),
          border: Border(
            top: BorderSide(
              color: Color(0xff8B5CF6),
              width: 1,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(0xff0B0712),
          selectedItemColor: const Color(0xffFFD166),
          unselectedItemColor: const Color(0xff9B8BAE),
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 10),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_rounded),
              label: AppStrings.get(lang, 'home'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.play_circle_fill_rounded),
              label: AppStrings.get(lang, 'ads'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.account_balance_wallet_rounded),
              label: AppStrings.get(lang, 'wallet'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.sports_esports_rounded),
              label: AppStrings.get(lang, 'games'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.chat_bubble_rounded),
              label: AppStrings.get(lang, 'chat'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.settings_rounded),
              label: AppStrings.get(lang, 'profile'),
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
 File? _selectedImage;
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _selectedImage = userModel.profileImage;
    _nameController = TextEditingController(text: userModel.userName);
    _usernameController = TextEditingController(text: userModel.userUsername);
    _emailController = TextEditingController(text: userModel.userEmail);
    _phoneController = TextEditingController(text: userModel.userPhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
  
  Future<void> _pickProfileImage() async {
  final XFile? picked = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    imageQuality: 45,
    maxWidth: 1000,
  );

  if (picked == null || !mounted) return;

  final CroppedFile? croppedFile = await ImageCropper().cropImage(
    sourcePath: picked.path,
    aspectRatio: const CropAspectRatio(
      ratioX: 1,
      ratioY: 1,
    ),
    compressQuality: 45,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: 'Crop profile photo',
        toolbarColor: const Color(0xff090711),
        toolbarWidgetColor: const Color(0xffFFD166),
        activeControlsWidgetColor: const Color(0xff8B5CF6),
        initAspectRatio: CropAspectRatioPreset.square,
        lockAspectRatio: true,
      ),
    ],
  );

  if (croppedFile != null && mounted) {
    setState(() {
      _selectedImage = File(croppedFile.path);
    });
  }
  }
  void _saveProfile() async {
  try {
    await userModel.updateProfile(
      name: _nameController.text,
      username: _usernameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      image: _selectedImage,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully!'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context);
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('فشل حفظ التعديلات: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
  }
  @override
  Widget build(BuildContext context) {
    String lang = userModel.currentLanguage;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.get(lang, 'manageProfile')), backgroundColor: const Color(0xff090711)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
                   Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundColor: const Color(0xff171225),
                  backgroundImage: _selectedImage != null
                 ? FileImage(_selectedImage!) as ImageProvider<Object>?
: (userModel.profileImageBase64 != null &&
        userModel.profileImageBase64!.isNotEmpty
    ? MemoryImage(base64Decode(userModel.profileImageBase64!))
        as ImageProvider<Object>?
    : null),
                  child: _selectedImage == null &&
        (userModel.profileImageBase64 == null ||
            userModel.profileImageBase64!.isEmpty)
                      ? const Icon(
                          Icons.person,
                          size: 55,
                          color: Color(0xffFFD166),
                        )
                      : null,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    backgroundColor: const Color(0xffFFD166),
                    child: IconButton(
                      onPressed: _pickProfileImage,
                      icon: const Icon(
                        Icons.camera_alt,
                        color: Color(0xff090711),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(controller: _nameController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: AppStrings.get(lang, 'fullName'), filled: true, fillColor: const Color(0xff171225))),
          const SizedBox(height: 14),
          TextField(controller: _usernameController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: AppStrings.get(lang, 'username'), filled: true, fillColor: const Color(0xff171225))),
          const SizedBox(height: 14),
          TextField(controller: _emailController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: AppStrings.get(lang, 'email'), filled: true, fillColor: const Color(0xff171225))),
          const SizedBox(height: 14),
          TextField(controller: _phoneController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: AppStrings.get(lang, 'phone'), filled: true, fillColor: const Color(0xff171225))),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xff8B5CF6), foregroundColor: const Color(0xffFFD166), minimumSize: const Size(double.infinity, 50)),
            onPressed: _saveProfile,
            child: Text(AppStrings.get(lang, 'saveChanges'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}
