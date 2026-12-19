import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/core/providers/referral_provider.dart';
import 'package:smart_sports/core/services/auth_service.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/form/rich_text_editing_controller.dart';
import 'package:smart_sports/shared/widgets/form/smart_list_formatter.dart';

class CommonInviteReferralDialog extends ConsumerStatefulWidget {
  final UserRole role;

  const CommonInviteReferralDialog({super.key, required this.role});

  @override
  ConsumerState<CommonInviteReferralDialog> createState() =>
      _CommonInviteReferralDialogState();
}

class _CommonInviteReferralDialogState
    extends ConsumerState<CommonInviteReferralDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _messageController = RichTextEditingController();
  final _messageFocusNode = FocusNode();

  bool _isLoading = false;
  File? _selectedFile;
  String? _fileError;
  String? _currentUserEmail;
  OverlayEntry? _errorOverlayEntry;
  String _selectedParagraph = 'paragraph';
  TextAlign _textAlign = TextAlign.left;
  bool _isBulletList = false;
  bool _isNumberedList = false;
  bool _isBlockquote = false;
  double _indent = 0.0;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();

        if (fileSize > 6 * 1024 * 1024) {
          setState(() {
            _fileError = 'File size must be less than 6 MB';
            _selectedFile = null;
          });
          return;
        }

        setState(() {
          _selectedFile = file;
          _fileError = null;
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
    }
  }

  void _removeFile() {
    setState(() {
      _selectedFile = null;
      _fileError = null;
    });
  }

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
    _messageFocusNode.dispose();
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
                        fontFamily: 'Poppins',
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

    // 4. File error check
    if (_fileError != null) {
      _showErrorSnackBar(_fileError!);
      return;
    }

    // 5. Form validation check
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
        attachment: _selectedFile,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Referral invitation sent successfully!'),
            backgroundColor: AppTheme.success,
          ),
        );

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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.92,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F6FA),
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Header Row: Circular Back Button & Title ---
                    Row(
                      children: [
                        CircularBackButton(
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'INVITE REFERRALS',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.cardLabelText,
                            fontFamily: 'Montserrat',
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // --- Subtitle / Description ---
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: Text(
                        '("Generate an email list by entering multiple email addresses separated by a comma in a single input field")',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.cardLabelText.withValues(alpha: 0.85),
                          fontFamily: 'Poppins',
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // --- Main Card Form Container ---
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: AppTheme.userCardGradient,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.white, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // --- Email Field ---
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.cardLabelText,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _emailController,
                            autovalidateMode:
                                AutovalidateMode.onUserInteraction,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) {
                              FocusScope.of(
                                context,
                              ).requestFocus(_messageFocusNode);
                            },
                            maxLines: 1,
                            decoration: InputDecoration(
                              hintText: 'admin@xyz.com , admin@xyz.com',
                              hintStyle: const TextStyle(
                                color: AppTheme.cardLinkText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Poppins',
                                height: 1.8,
                                letterSpacing: 0.0,
                              ),
                              errorStyle: const TextStyle(
                                color: AppTheme.error,
                                fontSize: 11,
                                fontFamily: 'Poppins',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: AppTheme.cardLinkText,
                                  width: 1.5,
                                ),
                              ),
                              filled: true,
                              fillColor: AppTheme.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            style: const TextStyle(
                              color: AppTheme.cardLinkText,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Poppins',
                              height: 1.8,
                              letterSpacing: 0.0,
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
                          const SizedBox(height: 16),

                          // --- Invite Message Field ---
                          const Text(
                            'Invite Message',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.cardLabelText,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Toolbar Header
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.white,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(8),
                                topRight: Radius.circular(8),
                              ),
                              border: Border(
                                bottom: BorderSide(
                                  color: Colors.grey.shade300,
                                  width: 1,
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedParagraph,
                                      isDense: true,
                                      icon: const Icon(
                                        Icons.arrow_drop_down,
                                        size: 18,
                                        color: AppTheme.cardLabelText,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'paragraph',
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right: 4.0,
                                            ),
                                            child: Text(
                                              'Paragraph',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.cardLabelText,
                                                fontWeight: FontWeight.w500,
                                                fontFamily: 'Poppins',
                                              ),
                                            ),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'heading1',
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right: 4.0,
                                            ),
                                            child: Text(
                                              'Heading 1',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.cardLabelText,
                                                fontWeight: FontWeight.bold,
                                                fontFamily: 'Poppins',
                                              ),
                                            ),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'heading2',
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                              right: 4.0,
                                            ),
                                            child: Text(
                                              'Heading 2',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppTheme.cardLabelText,
                                                fontWeight: FontWeight.w600,
                                                fontFamily: 'Poppins',
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                      onChanged: (value) {
                                        if (value != null) {
                                          _messageController.setHeading(value);
                                          setState(
                                            () => _selectedParagraph = value,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  _buildVerticalDivider(),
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
                                      _messageController.toggleStyle(
                                        'underline',
                                      );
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
                                  _buildVerticalDivider(),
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
                                  _buildVerticalDivider(),
                                  _buildToolbarButton(
                                    icon: Icons.format_quote,
                                    isActive: _isBlockquote,
                                    onTap: () => setState(
                                      () => _isBlockquote = !_isBlockquote,
                                    ),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_align_left,
                                    isActive: _textAlign == TextAlign.left,
                                    onTap: () => setState(
                                      () => _textAlign = TextAlign.left,
                                    ),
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
                                  _buildVerticalDivider(),
                                  _buildToolbarButton(
                                    icon: Icons.format_indent_increase,
                                    isActive: _indent > 0,
                                    onTap: () => setState(() {
                                      if (_indent < 48) _indent += 16;
                                    }),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_indent_decrease,
                                    isActive: _indent == 0,
                                    onTap: () => setState(() {
                                      if (_indent >= 16) _indent -= 16;
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Message Text Field
                          FormField<String>(
                            initialValue: _messageController.text,
                            validator: (value) {
                              if (_messageController.text.trim().isEmpty) {
                                return 'Please enter an invitation message';
                              }
                              return null;
                            },
                            builder: (FormFieldState<String> field) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    decoration: const BoxDecoration(
                                      color: AppTheme.white,
                                      borderRadius: BorderRadius.only(
                                        bottomLeft: Radius.circular(8),
                                        bottomRight: Radius.circular(8),
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: TextField(
                                      controller: _messageController,
                                      focusNode: _messageFocusNode,
                                      maxLines: 7,
                                      textAlign: _textAlign,
                                      inputFormatters: [
                                        SmartListTextInputFormatter(
                                          isNumberedListActive: () =>
                                              _isNumberedList,
                                          isBulletListActive: () =>
                                              _isBulletList,
                                          onNumberedListContinued: () {
                                            if (!_isNumberedList ||
                                                _isBulletList) {
                                              setState(() {
                                                _isNumberedList = true;
                                                _isBulletList = false;
                                              });
                                            }
                                          },
                                          onBulletListContinued: () {
                                            if (!_isBulletList ||
                                                _isNumberedList) {
                                              setState(() {
                                                _isBulletList = true;
                                                _isNumberedList = false;
                                              });
                                            }
                                          },
                                          onListDeactivated: () {
                                            if (_isNumberedList ||
                                                _isBulletList) {
                                              setState(() {
                                                _isNumberedList = false;
                                                _isBulletList = false;
                                              });
                                            }
                                          },
                                        ),
                                      ],
                                      onChanged: (value) =>
                                          field.didChange(value),
                                      decoration: InputDecoration(
                                        hintText:
                                            'Enter your invitation message...',
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        disabledBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.only(
                                          left: 12 + _indent,
                                          right: 12,
                                          top: 12,
                                          bottom: 12,
                                        ),
                                        filled: true,
                                        fillColor: AppTheme.white,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.cardLabelText,
                                        fontFamily: 'Poppins',
                                        height: 1.8,
                                        letterSpacing: 0.0,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  if (field.hasError)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 4.0,
                                        left: 4.0,
                                      ),
                                      child: Text(
                                        field.errorText!,
                                        style: const TextStyle(
                                          color: AppTheme.error,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // --- Attachment Field ---
                          const Text(
                            'Attachment',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.cardLabelText,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: _pickFile,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: AppTheme.white,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _selectedFile != null
                                          ? _selectedFile!.path.split('/').last
                                          : 'Select Images Or Pdf',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        fontFamily: 'Poppins',
                                        height: 1.8,
                                        letterSpacing: 0.0,
                                        color: _selectedFile != null
                                            ? AppTheme.cardLabelText
                                            : AppTheme.cardLinkText,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      maxLines: 1,
                                    ),
                                  ),
                                  if (_selectedFile != null)
                                    GestureDetector(
                                      onTap: _removeFile,
                                      child: const Icon(
                                        Icons.cancel,
                                        color: AppTheme.error,
                                        size: 18,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _fileError ??
                                '[Required file size is less than 6 MB]',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.error,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(height: 24),

                          // --- SEND INVITE Button ---
                          Center(
                            child: GestureDetector(
                              onTap: _isLoading ? null : _sendInvite,
                              child: Container(
                                width: 129,
                                height: 33,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.darkNavyGradient,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.25,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                AppTheme.white,
                                              ),
                                        ),
                                      )
                                    : const Text(
                                        'SEND INVITE',
                                        style: TextStyle(
                                          color: AppTheme.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          letterSpacing: 0.5,
                                          fontFamily: 'Montserrat',
                                        ),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 20,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: const Color(0xFFD1D5DB),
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
        padding: const EdgeInsets.all(5),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: isActive ? AppTheme.cardLabelText : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Icon(
          icon,
          size: 16,
          color: isActive ? AppTheme.white : const Color(0xFF6B7280),
        ),
      ),
    );
  }
}
