import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/registration_constants.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/images/images.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_theme.dart';
import '../repository/auth_repository.dart';

class VerifyEmailWidget extends StatefulWidget {
  final String email;
  final VoidCallback onVerified;
  final VoidCallback onCancel;

  const VerifyEmailWidget({
    super.key,
    required this.email,
    required this.onVerified,
    required this.onCancel,
  });

  @override
  State<VerifyEmailWidget> createState() => _VerifyEmailWidgetState();
}

class _VerifyEmailWidgetState extends State<VerifyEmailWidget> {
  final ctrls = List.generate(4, (_) => TextEditingController(text: '\u200B'));
  final focusNodes = List.generate(4, (_) => FocusNode());
  final AuthRepository _authRepository = AuthRepository();
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 4; i++) {
      focusNodes[i].addListener(() {
        if (focusNodes[i].hasFocus) {
          ctrls[i].selection = TextSelection.fromPosition(
            TextPosition(offset: ctrls[i].text.length),
          );
        }
      });
    }
    // Send OTP automatically when widget loads and request focus on 1st OTP field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        focusNodes[0].requestFocus();
      }
      _sendOtp();
    });
  }

  @override
  void dispose() {
    for (final c in ctrls) {
      c.dispose();
    }
    for (final f in focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _showEmailSentDialog(BuildContext context, String emailText, String message) async {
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
                  color: Colors.black.withOpacity(0.15),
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
                  'Email Verification',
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
                        'Mail has been sent!',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'A verification mail has been sent to $emailText.\nPlease check your inbox to verify.',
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
                          color: Colors.black.withOpacity(0.1),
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
    if (mounted) {
      focusNodes[0].requestFocus();
    }
  }

  Future<void> _sendOtp() async {
    if (!mounted) return;

    setState(() {
      _isResending = true;
    });

    try {
      final response = await _authRepository.sendOtp(widget.email);

      if (mounted) {
        await _showEmailSentDialog(context, widget.email, response.message);
      }
    } on ApiException catch (e) {
      if (mounted) {
        focusNodes[0].requestFocus();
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
        focusNodes[0].requestFocus();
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
          _isResending = false;
        });
      }
    }
  }

  void _clearOtpFields() {
    for (int i = 0; i < 4; i++) {
      ctrls[i].text = '\u200B';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        focusNodes[0].requestFocus();
      }
    });
  }

  void _resend() async {
    HapticFeedback.selectionClick();
    _clearOtpFields();
    await _sendOtp();
  }

  Future<void> _verify() async {
    final code = ctrls.map((c) => c.text.replaceAll('\u200B', '')).join();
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
      _isLoading = true;
    });

    try {
      final response = await _authRepository.verifyOtp(widget.email, code);

      if (mounted) {
        if (response.verified) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );

          await StorageService().saveString(
            RegistrationConstants.KEY_REGISTRATION_STEP,
            RegistrationConstants.STEP_EMAIL_VERIFIED,
          );

          widget.onVerified();
        } else {
          _clearOtpFields();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response.message),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 4),
            ),
          );
        }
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
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        gradient: AppTheme.collapseArrowGradient,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.65), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Email Verification',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.onboardingActiveNavy,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter OTP Sent To Your Email',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppTheme.onboardingActiveNavy,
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
                  children: List.generate(4, (i) {
                    return Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.white, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: TextField(
                        controller: ctrls[i],
                        focusNode: focusNodes[i],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.onboardingActiveNavy,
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
                            ctrls[i].text = '\u200B';
                            ctrls[i].selection = TextSelection.fromPosition(
                              TextPosition(offset: ctrls[i].text.length),
                            );
                            if (i > 0) {
                              focusNodes[i - 1].requestFocus();
                              ctrls[i - 1].text = '\u200B';
                              ctrls[i - 1].selection = TextSelection.fromPosition(
                                TextPosition(offset: ctrls[i - 1].text.length),
                              );
                            }
                          } else if (v == '\u200B') {
                            if (i > 0) {
                              focusNodes[i - 1].requestFocus();
                            }
                          } else {
                            final digits = v.replaceAll('\u200B', '').replaceAll(RegExp(r'\D'), '');
                            if (digits.length > 1) {
                              for (int k = 0; k < digits.length && (i + k) < 4; k++) {
                                ctrls[i + k].text = '\u200B${digits[k]}';
                                ctrls[i + k].selection = TextSelection.fromPosition(
                                  TextPosition(offset: ctrls[i + k].text.length),
                                );
                              }
                              final nextIndex = i + digits.length;
                              if (nextIndex < 4) {
                                focusNodes[nextIndex].requestFocus();
                              } else {
                                FocusScope.of(context).unfocus();
                              }
                            } else if (digits.isNotEmpty) {
                              final lastDigit = digits.substring(digits.length - 1);
                              ctrls[i].text = '\u200B$lastDigit';
                              ctrls[i].selection = TextSelection.fromPosition(
                                TextPosition(offset: ctrls[i].text.length),
                              );
                              if (i < 3) {
                                focusNodes[i + 1].requestFocus();
                              } else {
                                focusNodes[i].unfocus();
                              }
                            } else {
                              ctrls[i].text = '\u200B';
                              ctrls[i].selection = TextSelection.fromPosition(
                                TextPosition(offset: ctrls[i].text.length),
                              );
                            }
                          }
                        },
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _isResending ? null : _resend,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.reviewsAuthorBlue,
                    textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  child: const Text('Resend OTP'),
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
                  onTap: _isLoading ? null : _verify,
                  borderRadius: BorderRadius.circular(50),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 50),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isLoading)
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
}
