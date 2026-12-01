
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import '../../../core/localization/app_strings.dart';
import '../../../core/models/user_app_model.dart';

class AuthWrapperScreen extends StatefulWidget {
  final UserAppModel userModel;

  const AuthWrapperScreen({super.key, required this.userModel});

  @override
  State<AuthWrapperScreen> createState() => _AuthWrapperScreenState();
}

class _AuthWrapperScreenState extends State<AuthWrapperScreen> {
  UserAppModel get userModel => widget.userModel;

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == 'ar'
                ? 'يرجى إدخال البريد الإلكتروني وكلمة المرور.'
                : 'Please enter email and password.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    String? errorResult;

    if (isSigningUp) {
      if (_nameController.text.isEmpty ||
          _usernameController.text.isEmpty ||
          _phoneController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang == 'ar'
                  ? 'يرجى إكمال جميع الحقول المطلوبة.'
                  : 'Please complete all fields.',
            ),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      errorResult = await userModel.signUpUser(
        _nameController.text,
        _usernameController.text,
        _emailController.text,
        _phoneController.text,
        _passController.text,
      );
    } else {
      errorResult = await userModel.signInUser(
        _emailController.text,
        _passController.text,
      );
    }

    setState(() => _isLoading = false);

    if (errorResult != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: $errorResult'),
          backgroundColor: Colors.red,
        ),
      );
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
                              onPressed: _isLoading
                                  ? null
                                  : _requestPasswordResetOtp,
                              child: Text(
                                lang == 'ar'
                                    ? 'نسيت كلمة المرور؟'
                                    : 'Forgot Password?',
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
                              final shake =
                                  sin(value * pi * 6) * (1 - value) * 9;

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
                                labelText: lang == 'ar'
                                    ? 'رمز التحقق'
                                    : 'Verification code',
                                labelStyle: const TextStyle(
                                  color: Color(0xffFFD166),
                                ),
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
                                        : (_otpVerified
                                            ? Colors.green
                                            : Colors.transparent),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: _otpHasError
                                        ? Colors.red
                                        : (_otpVerified
                                            ? Colors.green
                                            : const Color(0xff8B5CF6)),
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
                                      final otp =
                                          _otpController.text.trim();

                                      if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'أدخل رمز التحقق المكوّن من 6 أرقام',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      setState(
                                        () => _isLoading = true,
                                      );

                                      final verified =
                                          await _verifyPasswordResetOtp(otp);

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

                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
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
                                lang == 'ar'
                                    ? 'تحقق من الرمز'
                                    : 'Verify Code',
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
                              labelStyle: const TextStyle(
                                color: Color(0xffFFD166),
                              ),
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
                              labelStyle: const TextStyle(
                                color: Color(0xffFFD166),
                              ),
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
                                      final newPassword =
                                          _newPasswordController.text;
                                      final confirmPassword =
                                          _confirmPasswordController.text;

                                      if (newPassword.length < 8 ||
                                          newPassword.length > 128) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'كلمة المرور يجب أن تكون بين 8 و128 حرفاً',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      if (newPassword != confirmPassword) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'كلمتا المرور غير متطابقتين',
                                            ),
                                          ),
                                        );
                                        return;
                                      }

                                      final success =
                                          await _completePasswordReset(
                                        newPassword,
                                      );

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

                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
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
                            onPressed: _isLoading ? null : _submitAuth,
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
                                        ? AppStrings.get(lang, 'createAccount')
                                        : AppStrings.get(lang, 'signIn'),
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

