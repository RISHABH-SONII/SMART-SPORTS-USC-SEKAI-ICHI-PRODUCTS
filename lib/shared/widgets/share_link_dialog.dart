import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/network/network_client.dart';

class ShareLinkDialog extends StatefulWidget {
  final String shareUrl;
  final String title;
  final String typeLabel; // e.g. "Court" or "Club"

  const ShareLinkDialog({
    super.key,
    required this.shareUrl,
    this.title = 'Share Link',
    this.typeLabel = 'Court',
  });

  static Future<void> show(
    BuildContext context, {
    required String shareUrl,
    String title = 'Share Link',
    String typeLabel = 'Court',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return ShareLinkDialog(
          shareUrl: shareUrl,
          title: title,
          typeLabel: typeLabel,
        );
      },
    );
  }

  @override
  State<ShareLinkDialog> createState() => _ShareLinkDialogState();
}

class _ShareLinkDialogState extends State<ShareLinkDialog> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSending = false;

  String get encodedUrl => Uri.encodeFull(widget.shareUrl);

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: encodedUrl)).then((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link copied to clipboard!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    });
  }

  void _sendEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSending = true;
    });

    try {
      final networkClient = NetworkClient();
      final url = ApiEndpoints.shareViaEmailUrl;
      final payload = {
        'share_url': encodedUrl,
        'email_id': _emailController.text.trim(),
      };

      final response = await networkClient.post<Map<String, dynamic>>(
        url,
        body: payload,
        requiresAuth: true,
      );

      if (!mounted) return;

      setState(() {
        _isSending = false;
      });

      if (response.success) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : '${widget.typeLabel} link shared via email successfully!',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'Failed to share link via email.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
      });

      final errorMessage = e is ApiException
          ? e.message
          : 'Failed to share link. Please try again.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Navy-to-purple gradient matches the design in the attached image
    const primaryGradient = LinearGradient(
      colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Container(
            decoration: const BoxDecoration(
              gradient: primaryGradient,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18.0,
                    fontFamily: 'Montserrat',
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20.0),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  splashRadius: 20,
                ),
              ],
            ),
          ),

          // Content Area
          Container(
            color: const Color(0xFFF3F4F6), // Light grey/off-white background
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Copy Link section
                  Text(
                    'Copy ${widget.typeLabel} Link',
                    style: const TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151),
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44.0,
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(
                              color: const Color(0xFFD1D5DB),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.link,
                                color: Color(0xFF6B7280),
                                size: 18.0,
                              ),
                              const SizedBox(width: 8.0),
                              Expanded(
                                child: Text(
                                  encodedUrl,
                                  style: const TextStyle(
                                    fontSize: 14.0,
                                    color: Color(0xFF4B5563),
                                    fontFamily: 'Poppins',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      // Copy Button
                      GestureDetector(
                        onTap: _copyToClipboard,
                        child: Container(
                          height: 40.0,
                          width: 80.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: primaryGradient,
                            borderRadius: BorderRadius.circular(20.0),
                          ),
                          child: const Text(
                            'Copy',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.0,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24.0),

                  // Email Section
                  Text(
                    'Share ${widget.typeLabel} Link Via Email',
                    style: const TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151),
                      fontFamily: 'Montserrat',
                    ),
                  ),
                  const SizedBox(height: 12.0),
                  const Text(
                    'Email',
                    style: TextStyle(
                      fontSize: 12.0,
                      color: Color(0xFF6B7280),
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 4.0),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            hintText: 'Abc@Gmail.Com',
                            hintStyle: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 14.0,
                            ),
                            fillColor: Colors.white,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12.0,
                              vertical: 10.0,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              borderSide: const BorderSide(
                                color: Color(0xFFD1D5DB),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8.0),
                              borderSide: const BorderSide(
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            errorStyle: const TextStyle(
                              fontSize: 11.0,
                              height: 0.8,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 14.0,
                            color: Color(0xFF1F2937),
                            fontFamily: 'Poppins',
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter email';
                            }
                            final emailRegex = RegExp(
                                r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$");
                            if (!emailRegex.hasMatch(value.trim())) {
                              return 'Invalid email format';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      // Send Button
                      GestureDetector(
                        onTap: _isSending ? null : _sendEmail,
                        child: Container(
                          height: 40.0,
                          width: 80.0,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: primaryGradient,
                            borderRadius: BorderRadius.circular(20.0),
                          ),
                          child: _isSending
                              ? const SizedBox(
                                  height: 16.0,
                                  width: 16.0,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text(
                                  'Send',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.0,
                                    fontFamily: 'Montserrat',
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
