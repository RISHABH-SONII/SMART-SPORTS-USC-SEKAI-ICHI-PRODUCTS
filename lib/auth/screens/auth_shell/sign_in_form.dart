import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/shared/widgets/form/password_field.dart';
import 'package:smart_sports/shared/widgets/form/rounded_text_field.dart';

import '../../../core/exceptions/api_exception.dart';
import '../../../core/images/images.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../repository/auth_repository.dart';
import '../../utils/role_registration_router.dart';
import '../../widgets/social_row.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState>();

  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  final List<TextEditingController> _otpControllers = List.generate(
    4,
    (_) => TextEditingController(text: '\u200B'),
  );
  final List<FocusNode> _otpFocusNodes = List.generate(4, (_) => FocusNode());

  final AuthRepository _authRepository = AuthRepository();
  bool _emailVerified = false;
  bool _showOtpSection = false;
  bool _isSignInButtonLoading = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  String? _emailError;
  String _lastPasswordValue = '';

  /// Guard flag – ensures _handlePostSignIn runs at most once per sign-in
  /// attempt, preventing race conditions between initState and ref.listen.
  bool _navigationHandled = false;

  @override
  void initState() {
    super.initState();
    passCtrl.addListener(_onPasswordChanged);
    for (int i = 0; i < 4; i++) {
      final index = i;
      _otpFocusNodes[index].addListener(() {
        if (_otpFocusNodes[index].hasFocus) {
          _otpControllers[index].selection = TextSelection.fromPosition(
            TextPosition(offset: _otpControllers[index].text.length),
          );
        }
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authState = ref.read(authStateProvider);
      debugPrint(
        '[SignInPage] initState → isAuthenticated=${authState.isAuthenticated}, '
        'user=${authState.user?.email}',
      );
      if (authState.isAuthenticated && authState.user != null) {
        _triggerNavigation(authState.user!);
      }
    });
  }

  void _onPasswordChanged() {
    if (passCtrl.text != _lastPasswordValue) {
      _lastPasswordValue = passCtrl.text;
      if (_emailVerified || _showOtpSection) {
        setState(() {
          _emailVerified = false;
          _showOtpSection = false;
        });
      }
    }
  }

  @override
  void dispose() {
    passCtrl.removeListener(_onPasswordChanged);
    emailCtrl.dispose();
    passCtrl.dispose();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  // Email verify API temporarily commented out
  /*
  Future<void> _checkEmailVerification() async {
    final emailText = emailCtrl.text.trim();
    if (emailText.isEmpty || Validators.email(emailText) != null) {
      return;
    }

    if (!mounted) return;

    try {
      final response = await _authRepository.checkEmailVerification(emailText);
      ...
    } catch (e) {
      ...
    }
  }
  */

  Future<void> _showEmailSentDialog(
    BuildContext context,
    String emailText,
    String message,
  ) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(Images.gmailIcon, width: 48, height: 48),
                const SizedBox(height: 16),
                const Text(
                  'Sign In OTP',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF192537),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Sign In OTP is sent to your email ID.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'A verification OTP has been sent to $emailText.\nPlease check your inbox and get OTP.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: AppTheme.collapseArrowGradient,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white, width: 1.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'OK',
                      style: TextStyle(
                        color: Color(0xFF233547),
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _sendOtp() async {
    final emailText = emailCtrl.text.trim();
    if (emailText.isEmpty) return;

    if (!mounted) return;
    setState(() {
      _isSendingOtp = true;
      _emailError = null;
    });
    _emailKey.currentState?.validate();

    try {
      final response = await _authRepository.sendOtp(emailText);
      if (!mounted) return;
      setState(() {
        _showOtpSection = true;
      });
      await _showEmailSentDialog(context, emailText, response.message);
      if (mounted) {
        _otpFocusNodes[0].requestFocus();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send OTP: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingOtp = false;
        });
      }
    }
  }

  /// Validates email and password credentials with the backend FIRST.
  /// If credentials are valid, sends OTP, shows popup, and opens the OTP box.
  Future<void> _checkCredentialsAndSendOtp() async {
    final emailText = emailCtrl.text.trim();
    final passText = passCtrl.text.trim();

    _clearOtpFields(requestFocus: false);
    setState(() {
      _isSignInButtonLoading = true;
      _isSendingOtp = true;
      _emailError = null;
    });
    _emailKey.currentState?.validate();

    try {
      // Step 1: Check login credentials with server first
      await _authRepository.checkLoginCredentials(
        SignInRequest(email: emailText, password: passText),
      );

      // Step 2: If login check succeeded, send OTP to user's email
      final response = await _authRepository.sendOtp(emailText);
      if (!mounted) return;
      setState(() {
        _showOtpSection = true;
      });

      // Step 3: Show "Mail has been sent!" dialog
      await _showEmailSentDialog(context, emailText, response.message);
      if (mounted) {
        _otpFocusNodes[0].requestFocus();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sign in check failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSignInButtonLoading = false;
          _isSendingOtp = false;
        });
      }
    }
  }

  Future<void> _onResendOtp() async {
    HapticFeedback.selectionClick();
    _clearOtpFields();
    await _sendOtp();
  }

  void _clearOtpFields({bool requestFocus = true}) {
    for (int i = 0; i < 4; i++) {
      _otpControllers[i].text = '\u200B';
    }
    if (requestFocus && mounted) {
      _otpFocusNodes[0].requestFocus();
    }
  }

  Future<void> _onVerifyOtpTap() async {
    final emailText = emailCtrl.text.trim();
    if (emailText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter email address'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final code = _otpControllers.map((c) => c.text.replaceAll('\u200B', '')).join();
    if (code.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter 4-digit OTP'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isVerifyingOtp = true;
      _isSignInButtonLoading = false;
    });

    try {
      final response = await _authRepository.verifyOtp(emailText, code);
      if (!mounted) return;

      if (response.verified) {
        _clearOtpFields(requestFocus: false);
        setState(() {
          _emailVerified = true;
          _showOtpSection = false;
          _emailError = null;
        });
        _emailKey.currentState?.validate();

        // OTP verified → complete login immediately
        await _completeLogin(emailText, passCtrl.text.trim());
      } else {
        _clearOtpFields();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty ? response.message : 'Verification failed',
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        _clearOtpFields();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _clearOtpFields();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isVerifyingOtp = false;
          _isSignInButtonLoading = false;
        });
      }
    }
  }

  Future<void> _completeLogin(String emailText, String passText) async {
    _navigationHandled = false;
    await ref
        .read(authStateProvider.notifier)
        .signIn(email: emailText, password: passText);

    if (!mounted) return;
    final authState = ref.read(authStateProvider);

    if (authState.isAuthenticated && authState.user != null) {
      _triggerNavigation(authState.user!);
    } else if (authState.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authState.error ?? 'Sign in failed'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _onSignIn() async {
    if (!_formKey.currentState!.validate()) return;

    final emailText = emailCtrl.text.trim();
    final passText = passCtrl.text.trim();

    // if (!_emailVerified) {
    //   if (_showOtpSection) {
    //     final code = _otpControllers.map((c) => c.text.replaceAll('\u200B', '')).join();
    //     if (code.length == 4) {
    //       await _onVerifyOtpTap();
    //     } else {
    //       ScaffoldMessenger.of(context).showSnackBar(
    //         const SnackBar(
    //           content: Text('Enter 4-digit OTP'),
    //           backgroundColor: Colors.orange,
    //         ),
    //       );
    //       _otpFocusNodes[0].requestFocus();
    //     }
    //     return;
    //   }
    //
    //   await _checkCredentialsAndSendOtp();
    //   return;
    // }

    setState(() {
      _isSignInButtonLoading = true;
    });

    try {
      await _completeLogin(emailText, passText);
    } finally {
      if (mounted) {
        setState(() {
          _isSignInButtonLoading = false;
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation helpers
  // ---------------------------------------------------------------------------

  /// Single entry-point called by both [initState] and [ref.listen].
  /// The [_navigationHandled] flag ensures we navigate at most once per
  /// sign-in attempt, preventing race conditions or double-pushes.
  void _triggerNavigation(UserProfile user) {
    if (_navigationHandled) {
      debugPrint('[SignInPage] _triggerNavigation – already handled, skipping.');
      return;
    }
    _navigationHandled = true;
    _handlePostSignIn(user);
  }

  /// After a successful sign-in, resolve the correct screen based on the
  /// user's registration state and role requirements and navigate there.
  ///
  /// Flow rules:
  /// - 3-step roles (`corporate`, `coach`, `freelancer`):
  ///   - Step 1: Role registration page
  ///   - Step 2: CommonMembershipPlan
  ///   - Step 3 (and subscription Free/Paid): OnboardingScreen (Dashboard)
  /// - 4-step roles (`club`, `member`, `merchandiser`):
  ///   - Step 1: Role registration / RoleSelection
  ///   - Step 2: Sub-details (FamilyDetails / BranchRegistration)
  ///   - Step 3: CommonMembershipPlan
  ///   - Step 4 (and subscription Free/Paid): OnboardingScreen (Dashboard)
  Future<void> _handlePostSignIn(UserProfile user) async {
    debugPrint(
      '[SignInPage] _handlePostSignIn → '
      'role=${user.role}, subscription=${user.subscriptionType}, '
      'currentStep=${user.currentStep}',
    );
    if (!mounted) return;

    final targetRoute = await RoleRegistrationRouter.resolveRoute(user: user);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => targetRoute));
  }

  Widget _buildOtpField(int i) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: TextField(
        controller: _otpControllers[i],
        focusNode: _otpFocusNodes[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF233547),
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          fillColor: Colors.transparent,
          filled: false,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: (v) {
          if (v.isEmpty) {
            _otpControllers[i].text = '\u200B';
            _otpControllers[i].selection = TextSelection.fromPosition(
              TextPosition(offset: _otpControllers[i].text.length),
            );
            if (i > 0) {
              _otpFocusNodes[i - 1].requestFocus();
              _otpControllers[i - 1].text = '\u200B';
              _otpControllers[i - 1].selection = TextSelection.fromPosition(
                TextPosition(offset: _otpControllers[i - 1].text.length),
              );
            }
          } else if (v == '\u200B') {
            if (i > 0) {
              _otpFocusNodes[i - 1].requestFocus();
            }
          } else {
            final digits = v.replaceAll('\u200B', '').replaceAll(RegExp(r'\D'), '');
            if (digits.length > 1) {
              for (int k = 0; k < digits.length && (i + k) < 4; k++) {
                _otpControllers[i + k].text = '\u200B${digits[k]}';
              }
              final nextIndex = (i + digits.length).clamp(0, 3);
              if (nextIndex < 4 && (i + digits.length) < 4) {
                _otpFocusNodes[nextIndex].requestFocus();
              } else {
                _otpFocusNodes[3].unfocus();
              }
            } else if (digits.isNotEmpty) {
              final lastDigit = digits.substring(digits.length - 1);
              _otpControllers[i].text = '\u200B$lastDigit';
              _otpControllers[i].selection = TextSelection.fromPosition(
                TextPosition(offset: _otpControllers[i].text.length),
              );
              if (i < 3) {
                _otpFocusNodes[i + 1].requestFocus();
              } else {
                _otpFocusNodes[i].unfocus();
              }
            } else {
              _otpControllers[i].text = '\u200B';
              _otpControllers[i].selection = TextSelection.fromPosition(
                TextPosition(offset: _otpControllers[i].text.length),
              );
            }
          }
        },
      ),
    );
  }

  Widget _buildEmailVerificationSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        gradient: AppTheme.collapseArrowGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Sign In OTP Verification',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF192537),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter Sign In OTP Sent To Your Email',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF233547),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 228,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(4, (i) => _buildOtpField(i)),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _isSendingOtp ? null : _onResendOtp,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF007DFE),
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  child: Text(_isSendingOtp ? 'Sending...' : 'Resend OTP'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              height: 49,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                ),
                borderRadius: BorderRadius.circular(50),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000), // #000000 25%
                    offset: Offset(0, 4),
                    blurRadius: 4,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isVerifyingOtp ? null : _onVerifyOtpTap,
                  borderRadius: BorderRadius.circular(50),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 50),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isVerifyingOtp)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        else
                          const Text(
                            'Verify',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      // Only act when authentication state genuinely transitions to authenticated.
      final justAuthenticated =
          (previous == null || !previous.isAuthenticated) && next.isAuthenticated;
      debugPrint(
        '[SignInPage] ref.listen → isAuthenticated=${next.isAuthenticated}, '
        'justAuthenticated=$justAuthenticated, user=${next.user?.email}',
      );
      if (justAuthenticated && next.user != null) {
        _triggerNavigation(next.user!);
      }
    });

    final authState = ref.watch(authStateProvider);
    final isAuthLoading = authState.isLoading;
    final isAnyLoading =
        isAuthLoading || _isSignInButtonLoading || _isSendingOtp || _isVerifyingOtp;

    final isSignInLoading = _isSignInButtonLoading;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoundedTextField(
            key: const ValueKey('signin_email_field'),
            fieldKey: _emailKey,
            controller: emailCtrl,
            label: 'Email Address',
            hint: 'Enter Email Address',
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              final formatError = Validators.email(v);
              if (formatError != null) return formatError;
              if (_emailError != null) return _emailError;
              return null;
            },
            suffix: _emailVerified
                ? const UnconstrainedBox(
                    child: Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(Icons.check_circle, color: Colors.green, size: 20),
                    ),
                  )
                : null,
            enabled: !isAnyLoading,
            onChanged: (value) {
              setState(() {
                if (_emailVerified) {
                  _emailVerified = false;
                }
                _showOtpSection = false;
                _emailError = null;
              });
            },
          ),
          const SizedBox(height: 20),
          PasswordField(
            controller: passCtrl,
            label: 'Password',
            hint: 'Enter Password',
            validator: (v) => Validators.password(v),
            enabled: !isAnyLoading,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: isAnyLoading
                  ? null
                  : () => Navigator.pushNamed(context, '/forgot'),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF007DFE),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_showOtpSection) ...[
            _buildEmailVerificationSection(),
            const SizedBox(height: 20),
          ],
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: isAnyLoading ? null : _onSignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF233547),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                elevation: 4,
                shadowColor: const Color(0xFF233547).withValues(alpha: 0.5),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              ),
              child: isSignInLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Sign In',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.login, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
          const Row(
            children: [
              Expanded(child: Divider(color: Colors.white, thickness: 1.5)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Or continue with',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Colors.white, thickness: 1.5)),
            ],
          ),
          const SizedBox(height: 16),
          const SocialRow(),
        ],
      ),
    );
  }
}
