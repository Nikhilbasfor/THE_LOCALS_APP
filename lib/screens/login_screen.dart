import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/geo_data.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/cinematic_scenic_background.dart';
import '../widgets/privacy_policy_dialog.dart';
import '../widgets/spring_interactions.dart';
import 'auth_screen.dart';
import 'guide/guide_main_screen.dart';
import 'guide/guide_onboarding_screen.dart';
import 'traveller/traveller_main_screen.dart';

class LoginScreen extends StatefulWidget {
  final String role; // "traveller" or "guide"

  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final AuthRepository _authRepo = AuthRepository();

  String _selectedCountryCode = '+91';
  bool _otpSent = false;
  String _verificationId = '';
  bool _isSendingOtp = false;

  bool _isLoading = false;
  String? _errorMessage;

  bool get isGuide => widget.role == 'guide';

  void _handleSendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 6) {
      setState(() {
        _errorMessage = 'Please enter a valid phone number.';
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSendingOtp = true;
    });

    final fullPhone = '$_selectedCountryCode$phone';

    try {
      await _authRepo.sendPhoneOtp(
        fullPhone: fullPhone,
        onCodeSent: (String verificationId, int? resendToken) {
          if (!mounted) return;
          setState(() {
            _verificationId = verificationId;
            _otpSent = true;
            _isSendingOtp = false;
          });
        },
        onVerificationFailed: (FirebaseAuthException e) {
          if (!mounted) return;
          setState(() {
            _isSendingOtp = false;
            _errorMessage = e.message ?? 'SMS sending failed. Please check phone number.';
          });
        },
        onAutoVerified: (PhoneAuthCredential credential) async {
          if (!mounted) return;
          if (credential.smsCode != null) {
            _otpController.text = credential.smsCode!;
          }
          await _handleOtpLogin();
        },
        onCodeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSendingOtp = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  Future<void> _handleOtpLogin() async {
    final phone = _phoneController.text.trim();
    final otp = _otpController.text.trim();

    if (phone.length < 6) {
      setState(() => _errorMessage = 'Please enter a valid phone number.');
      return;
    }
    if (otp.length < 6) {
      setState(() => _errorMessage = 'Please enter the 6-digit SMS OTP code.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final fullPhone = '$_selectedCountryCode$phone';

    try {
      UserModel userModel;
      if (_verificationId.isNotEmpty) {
        userModel = await _authRepo.verifyPhoneOtpAndLogin(
          verificationId: _verificationId,
          smsCode: otp,
          fullPhone: fullPhone,
          expectedRole: widget.role,
        );
      } else {
        userModel = await _authRepo.loginWithPhoneOtp(
          fullPhone: fullPhone,
          expectedRole: widget.role,
        );
      }

      if (!mounted) return;

      if (widget.role == 'traveller') {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const TravellerMainScreen()),
          (route) => false,
        );
      } else {
        // Requirement 14: If not verified by admin, navigate directly to Documents Under Review screen
        if (!userModel.verified) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => GuideOnboardingScreen(
                initialUser: userModel,
                initialStep: 5,
              ),
            ),
            (route) => false,
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const GuideMainScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = isGuide ? const Color(0xFF34D399) : const Color(0xFF38BDF8);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Text(
            isGuide ? 'HOST PORTAL' : 'TRAVELLER PORTAL',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.8,
              color: Colors.white,
            ),
          ),
        ),
        centerTitle: true,
      ),
      body: CinematicScenicBackground(
        imageUrl: isGuide
            ? 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1600&q=85'
            : 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1600&q=85',
        overlayAlpha: 0.65,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: bespokeBouncingScrollPhysics,
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      color: const Color(0xFF0F172A).withValues(alpha: 0.72),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(28.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header Icon
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accentColor.withValues(alpha: 0.4),
                                  width: 1.2,
                                ),
                              ),
                              child: Icon(
                                isGuide ? Icons.nature_people : Icons.backpack,
                                color: accentColor,
                                size: 32,
                              ),
                            ),
                          ).springPop(delayMs: 100),
                          const SizedBox(height: 14),

                          Text(
                            isGuide ? 'Host Sign In' : 'Traveller Sign In',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isGuide
                                ? 'Welcome back! Sign in to host experiences'
                                : 'Welcome back! Sign in to continue your adventure',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.75),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Error notification banner if any
                          if (_errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.brandRed.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.brandRed.withValues(alpha: 0.5)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, color: Colors.redAccent, size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // PHONE OTP FLOW (Requirements 3 & 12)
                          Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Country Code Dropdown
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedCountryCode,
                                      dropdownColor: const Color(0xFF1E293B),
                                      icon: const Icon(Icons.arrow_drop_down, color: Colors.white70),
                                      style: const TextStyle(color: Colors.white, fontSize: 13),
                                      items: countryList.map((c) {
                                        return DropdownMenuItem<String>(
                                          value: c.dialCode,
                                          child: Text('${c.flag} ${c.dialCode}'),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setState(() => _selectedCountryCode = val);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                // Phone Number Field
                                Expanded(
                                  child: TextFormField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    style: const TextStyle(color: Colors.white, fontSize: 14),
                                    decoration: InputDecoration(
                                      hintText: 'Enter Mobile Number',
                                      hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 13),
                                      prefixIcon: Icon(Icons.phone, color: accentColor, size: 18),
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.08),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        borderSide: BorderSide(color: accentColor, width: 1.5),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Send OTP Button
                            if (!_otpSent)
                              OutlinedButton.icon(
                                onPressed: _isSendingOtp ? null : _handleSendOtp,
                                icon: _isSendingOtp
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.send, size: 16, color: Colors.white),
                                label: Text(
                                  _isSendingOtp ? 'Sending OTP...' : 'Send Verification OTP',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: accentColor.withValues(alpha: 0.6)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),

                            // OTP sent hint card
                            if (_otpSent) ...[
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF065F46).withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFF34D399).withValues(alpha: 0.4)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle, color: Color(0xFF34D399), size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'SMS verification code sent to $_selectedCountryCode ${_phoneController.text.trim()}. Please enter below:',
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              // OTP input field
                              TextFormField(
                                controller: _otpController,
                                keyboardType: TextInputType.number,
                                maxLength: 6,
                                style: const TextStyle(color: Colors.white, fontSize: 18, letterSpacing: 8, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: '6-digit OTP',
                                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 13, letterSpacing: 1),
                                  filled: true,
                                  fillColor: Colors.white.withValues(alpha: 0.08),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: accentColor, width: 1.5),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              BouncingButton(
                                onPressed: _isLoading ? null : _handleOtpLogin,
                                isLoading: _isLoading,
                                backgroundColor: isGuide ? const Color(0xFF059669) : const Color(0xFF0284C7),
                                borderRadius: 14,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                child: Text(
                                  'Verify & Sign In as ${widget.role.toUpperCase()}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ],

                          const SizedBox(height: 20),

                          if (!isGuide) ...[
                            TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(builder: (_) => const TravellerMainScreen()),
                                  (route) => false,
                                );
                              },
                              icon: const Icon(Icons.explore, color: Color(0xFF38BDF8), size: 16),
                              label: const Text(
                                'Browse Trips as Guest ➔',
                                style: TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],

                          // Sign up link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 13,
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  if (isGuide) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const GuideOnboardingScreen(initialStep: 0),
                                      ),
                                    );
                                  } else {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => AuthScreen(role: widget.role),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  'Sign Up',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => PrivacyPolicyDialog.show(context),
                            child: Text(
                              'Privacy Policy',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 11,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
