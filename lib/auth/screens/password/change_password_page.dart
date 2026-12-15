import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:smart_sports/shared/widgets/form/password_field.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../widgets/dialogs.dart';
import '../auth_shell/auth_shell.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final formKey = GlobalKey<FormState>();
  final oldP = TextEditingController();
  final newP = TextEditingController();
  final confirm = TextEditingController();

  @override
  void dispose() {
    oldP.dispose();
    newP.dispose();
    confirm.dispose();
    super.dispose();
  }

  void _submit() async {
    if (!formKey.currentState!.validate()) return;
    if (newP.text.trim() != confirm.text.trim()) {
      return showErrorDialog(
        context,
        'Password and Confirm Password Do not Match',
      );
    }
    await showSuccessDialog(context, 'Password changed successfully');
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;

    return Scaffold(
      body: Container(
        height: screenHeight,
        width: screenWidth,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              'assets/images/pngtree-a-large-cricket-stadium-green-field-empty-picture-image_15985507.jpg',
            ),
            fit: BoxFit.cover,
            alignment: Alignment(0.0, -0.2),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0.0, 0.3, 0.7, 1.0],
              colors: [
                Colors.black.withValues(alpha: 0.2),
                Colors.black.withValues(alpha: 0.1),
                Colors.black.withValues(alpha: 0.3),
                Colors.black.withValues(alpha: 0.7),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 40 : 16,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      screenHeight -
                          MediaQuery.of(context).padding.top -
                          MediaQuery.of(context).padding.bottom -
                          32,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isTablet ? 400 : double.infinity,
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: AppTheme.collapseArrowGradient,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 25,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(isTablet ? 28 : 16),
                            child: Form(
                              key: formKey,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PillTabSwitch(
                                    index: 0,
                                    onChanged: (i) {
                                      if (i == 0) {
                                        Navigator.of(context).pop();
                                      } else if (i == 1) {
                                        Navigator.of(context).pushReplacement(
                                          MaterialPageRoute(
                                            builder: (_) => const AuthShell(
                                              initialIndex: 1,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    labels: const ['Sign In', 'Sign Up'],
                                  ),
                                  const SizedBox(height: 24),
                                  const Text(
                                    'Change Password',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF192537),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  PasswordField(
                                    controller: oldP,
                                    label: 'Change Password',
                                    hint: 'Change Password',
                                    validator: Validators.password,
                                  ),
                                  const SizedBox(height: 16),
                                  PasswordField(
                                    controller: newP,
                                    label: 'New Password',
                                    hint: 'New Password',
                                    validator: Validators.password,
                                  ),
                                  const SizedBox(height: 16),
                                  PasswordField(
                                    controller: confirm,
                                    label: 'Confirm New Password',
                                    hint: 'Confirm New Password',
                                    validator: (v) =>
                                        Validators.confirmPassword(v, newP.text.trim()),
                                    textInputAction: TextInputAction.done,
                                  ),
                                  const SizedBox(height: 24),
                                  Container(
                                    height: 50,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          Color(0xFF22284F),
                                          Color(0xFF2C3F52),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(50),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x40000000),
                                          offset: Offset(0, 4),
                                          blurRadius: 4,
                                          spreadRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: _submit,
                                        borderRadius: BorderRadius.circular(50),
                                        child: const Center(
                                          child: Text(
                                            'Submit',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
    );
  }
}
