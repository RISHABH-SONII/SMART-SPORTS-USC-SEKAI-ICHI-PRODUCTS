import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/providers/referral_provider.dart';
import 'package:smart_sports/core/services/auth_service.dart';
import 'package:smart_sports/shared/widgets/form/rich_text_editing_controller.dart';
import 'package:smart_sports/shared/widgets/form/smart_list_formatter.dart';

class InviteReferralDialog extends ConsumerStatefulWidget {
  const InviteReferralDialog({super.key});

  @override
  ConsumerState<InviteReferralDialog> createState() =>
      _InviteReferralDialogState();
}

class _InviteReferralDialogState extends ConsumerState<InviteReferralDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _messageController = RichTextEditingController(
    text:
        'Hello, I am inviting you to subscribe to Smart Planner application. This application is useful for sports management and booking.',
  );

  bool _isLoading = false;
  String? _currentUserEmail;
  OverlayEntry? _errorOverlayEntry;
  String _selectedParagraph = 'paragraph';
  TextAlign _textAlign = TextAlign.left;
  bool _isBulletList = false;
  bool _isNumberedList = false;
  bool _isBlockquote = false;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onMessageTextChanged);
    _fetchLoggedInEmail();
  }

  Future<void> _fetchLoggedInEmail() async {
    final user = ref.read(currentUserProvider);
    String? email = user?.email.trim().toLowerCase();
    if (email == null || email.isEmpty) {
      email = ref.read(authStateProvider).user?.email.trim().toLowerCase();
    }
    if (email == null || email.isEmpty) {
      email = ref.read(authStateProvider).signInResponse?.user.email.trim().toLowerCase();
    }
    if (email == null || email.isEmpty) {
      final stored = await ref.read(authServiceProvider).getStoredEmail();
      email = stored?.trim().toLowerCase();
    }
    if (mounted && email != null && email.isNotEmpty) {
      setState(() {
        _currentUserEmail = email;
      });
    }
  }

  void _onMessageTextChanged() {
    if (!mounted) return;
    updateListStateFromCursor(
      controller: _messageController,
      currentIsNumbered: _isNumberedList,
      currentIsBullet: _isBulletList,
      onStateChanged:
          ({required bool isNumberedList, required bool isBulletList}) {
            setState(() {
              _isNumberedList = isNumberedList;
              _isBulletList = isBulletList;
            });
          },
    );
    if (_selectedParagraph != _messageController.currentHeading) {
      setState(() {
        _selectedParagraph = _messageController.currentHeading;
      });
    } else {
      setState(() {});
    }
  }

  void _applyLinePrefix(String type) {
    applySmartLinePrefix(
      controller: _messageController,
      type: type,
      isNumberedList: _isNumberedList,
      isBulletList: _isBulletList,
      onStateChanged:
          ({required bool isNumberedList, required bool isBulletList}) {
            setState(() {
              _isNumberedList = isNumberedList;
              _isBulletList = isBulletList;
            });
          },
    );
  }

  @override
  void dispose() {
    if (_errorOverlayEntry?.mounted ?? false) {
      _errorOverlayEntry?.remove();
      _errorOverlayEntry = null;
    }
    _messageController.removeListener(_onMessageTextChanged);
    _emailController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    _errorOverlayEntry?.remove();
    _errorOverlayEntry = null;

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    final overlayEntry = OverlayEntry(
      builder: (ctx) {
        final viewInsets = MediaQuery.of(ctx).viewInsets.bottom;
        final bottomPadding = MediaQuery.of(ctx).padding.bottom;
        final bottomOffset =
            viewInsets > 0 ? viewInsets + 16.0 : bottomPadding + 20.0;

        return Positioned(
          bottom: bottomOffset,
          left: 16.0,
          right: 16.0,
          child: Material(
            color: Colors.transparent,
            elevation: 999,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE53935), // Bright, highlighted red
                borderRadius: BorderRadius.circular(10.0),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black45,
                    blurRadius: 10.0,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    _errorOverlayEntry = overlayEntry;
    overlay.insert(overlayEntry);

    Future.delayed(const Duration(seconds: 4)).then((_) {
      if (_errorOverlayEntry == overlayEntry && overlayEntry.mounted) {
        overlayEntry.remove();
        _errorOverlayEntry = null;
      }
    });
  }

  void _sendInvite() async {
    // 1. Resolve logged-in email
    String? myEmail = _currentUserEmail;
    if (myEmail == null || myEmail.isEmpty) {
      myEmail = ref.read(currentUserProvider)?.email.trim().toLowerCase();
    }
    if (myEmail == null || myEmail.isEmpty) {
      myEmail = ref.read(authStateProvider).user?.email.trim().toLowerCase();
    }
    if (myEmail == null || myEmail.isEmpty) {
      myEmail = ref.read(authStateProvider).signInResponse?.user.email.trim().toLowerCase();
    }
    if (myEmail == null || myEmail.isEmpty) {
      final stored = await ref.read(authServiceProvider).getStoredEmail();
      myEmail = stored?.trim().toLowerCase();
    }
    _currentUserEmail = myEmail;

    // 2. Parse entered emails
    final rawInput = _emailController.text.trim();
    if (rawInput.isEmpty) {
      _showErrorSnackBar('Please enter at least one email address');
      return;
    }

    final emails = rawInput
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();

    if (emails.isEmpty) {
      _showErrorSnackBar('Please enter at least one email address');
      return;
    }

    // 3. Self-email check FIRST -> only bottom snackbar shows
    if (myEmail != null && myEmail.isNotEmpty) {
      final hasSelfEmail = emails.any((e) => e == myEmail);
      if (hasSelfEmail) {
        _showErrorSnackBar('You cannot send an invite to your own email address');
        return;
      }
    }

    // 4. Form validation check
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(referralRepositoryProvider);

      await repository.inviteReferral(
        emails: emails,
        message: _messageController.text,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Referral invitation sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Refresh the list to show new pending referrals
        ref.read(referralProvider.notifier).fetchReferrals();
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e.toString().replaceFirst('Exception: ', '').trim();
        _showErrorSnackBar(errorMsg);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickFile() async {
    // File picker implementation would go here
    // For now, just show a message
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('File picker functionality would be implemented here'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.95,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close button
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                padding: const EdgeInsets.all(16),
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      const Center(
                        child: Text(
                          'Invite Referrals',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Subtitle
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '(Generate an email list by entering multiple email addresses separated by a comma in a single input field)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Email Section
                      const Text(
                        'Email',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _emailController,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        keyboardType: TextInputType.emailAddress,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Enter email addresses separated by commas',
                          hintStyle: TextStyle(color: Colors.grey[400]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFF009A69),
                              width: 2,
                            ),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF3B82F6),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter at least one email address';
                          }
                          final emails = value
                              .split(',')
                              .map((e) => e.trim())
                              .where((e) => e.isNotEmpty)
                              .toList();
                          if (emails.isEmpty) {
                            return 'Please enter at least one email address';
                          }
                          final emailRegex = RegExp(
                            r'^[a-zA-Z0-9.\_%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                          );
                          for (final email in emails) {
                            if (!emailRegex.hasMatch(email)) {
                              return 'Enter valid email address';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 32),

                      // Invite Message Section
                      const Text(
                        'Invite Message',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Rich Text Editor Toolbar
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(12),
                          ),
                          color: const Color(0xFFF9FAFB),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              // Paragraph dropdown
                              DropdownButton<String>(
                                value: _selectedParagraph,
                                underline: const SizedBox(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'paragraph',
                                    child: Text('paragraph'),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() => _selectedParagraph = value!);
                                },
                                style: const TextStyle(fontSize: 14),
                              ),
                              const SizedBox(width: 8),
                              // Formatting buttons
                              _buildToolbarButton(
                                icon: Icons.format_bold,
                                isActive: _messageController.isStyleActive(
                                  'bold',
                                ),
                                onTap: () {
                                  _messageController.toggleStyle('bold');
                                  setState(() {});
                                },
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_italic,
                                isActive: _messageController.isStyleActive(
                                  'italic',
                                ),
                                onTap: () {
                                  _messageController.toggleStyle('italic');
                                  setState(() {});
                                },
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_underlined,
                                isActive: _messageController.isStyleActive(
                                  'underline',
                                ),
                                onTap: () {
                                  _messageController.toggleStyle('underline');
                                  setState(() {});
                                },
                              ),
                              _buildToolbarButton(
                                icon: Icons.strikethrough_s,
                                isActive: _messageController.isStyleActive(
                                  'strikethrough',
                                ),
                                onTap: () {
                                  _messageController.toggleStyle(
                                    'strikethrough',
                                  );
                                  setState(() {});
                                },
                              ),
                              const SizedBox(width: 8),
                              // Alignment buttons
                              _buildToolbarButton(
                                icon: Icons.format_align_left,
                                isActive: _textAlign == TextAlign.left,
                                onTap: () =>
                                    setState(() => _textAlign = TextAlign.left),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_align_center,
                                isActive: _textAlign == TextAlign.center,
                                onTap: () => setState(
                                  () => _textAlign = TextAlign.center,
                                ),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_align_right,
                                isActive: _textAlign == TextAlign.right,
                                onTap: () => setState(
                                  () => _textAlign = TextAlign.right,
                                ),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_align_justify,
                                isActive: _textAlign == TextAlign.justify,
                                onTap: () => setState(
                                  () => _textAlign = TextAlign.justify,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // List buttons
                              _buildToolbarButton(
                                icon: Icons.format_list_bulleted,
                                isActive: _isBulletList,
                                onTap: () => _applyLinePrefix('bullet'),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_list_numbered,
                                isActive: _isNumberedList,
                                onTap: () => _applyLinePrefix('number'),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_quote,
                                isActive: _isBlockquote,
                                onTap: () => setState(
                                  () => _isBlockquote = !_isBlockquote,
                                ),
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_indent_increase,
                                isActive: false,
                                onTap: () {},
                              ),
                              _buildToolbarButton(
                                icon: Icons.format_indent_decrease,
                                isActive: false,
                                onTap: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Rich Text Editor Content
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(color: Colors.grey[300]!),
                            right: BorderSide(color: Colors.grey[300]!),
                            bottom: BorderSide(color: Colors.grey[300]!),
                          ),
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: TextFormField(
                          controller: _messageController,
                          maxLines: 8,
                          textAlign: _textAlign,
                          inputFormatters: [
                            SmartListTextInputFormatter(
                              isNumberedListActive: () => _isNumberedList,
                              isBulletListActive: () => _isBulletList,
                              onNumberedListContinued: () {
                                if (!_isNumberedList || _isBulletList) {
                                  setState(() {
                                    _isNumberedList = true;
                                    _isBulletList = false;
                                  });
                                }
                              },
                              onBulletListContinued: () {
                                if (!_isBulletList || _isNumberedList) {
                                  setState(() {
                                    _isBulletList = true;
                                    _isNumberedList = false;
                                  });
                                }
                              },
                              onListDeactivated: () {
                                if (_isNumberedList || _isBulletList) {
                                  setState(() {
                                    _isNumberedList = false;
                                    _isBulletList = false;
                                  });
                                }
                              },
                            ),
                          ],
                          decoration: InputDecoration(
                            hintText: 'Enter your invitation message...',
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Attachment Section
                      const Text(
                        'Attachment',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickFile,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[300]!),
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.white,
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.attach_file, color: Colors.grey[400]),
                              const SizedBox(width: 12),
                              Text(
                                'select images or pdf',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '[Required file size is less than 6 MB]',
                        style: TextStyle(fontSize: 12, color: Colors.red[600]),
                      ),
                      const SizedBox(height: 40),

                      // SEND INVITE Button
                      Center(
                        child: Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4B5563), Color(0xFF009A69)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _sendInvite,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'SEND INVITE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbarButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF009A69) : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          icon,
          size: 18,
          color: isActive ? Colors.white : const Color(0xFF6B7280),
        ),
      ),
    );
  }
}
