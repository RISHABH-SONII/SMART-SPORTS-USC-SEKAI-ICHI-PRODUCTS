import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

import '../../../core/repository/customer_support_repository.dart';

String _toTitleCase(String text) {
  if (text.trim().isEmpty) return text.trim();
  return text
      .trim()
      .split(RegExp(r'[\s_]+'))
      .map((word) {
        if (word.isEmpty) return word;
        if (word.contains('/')) {
          return word
              .split('/')
              .map((part) => part.isEmpty
                  ? ''
                  : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
              .join('/');
        }
        if (word.contains('-')) {
          return word
              .split('-')
              .map((part) => part.isEmpty
                  ? ''
                  : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
              .join('-');
        }
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

class TicketConversationMessage {
  final String id;
  final String senderName;
  final String senderEmail;
  final String senderRole;
  final String? avatarUrl;
  final String subject;
  final String body;
  final DateTime? timestamp;
  final bool isAdmin;
  final bool isCurrentUser;

  TicketConversationMessage({
    required this.id,
    required this.senderName,
    required this.senderEmail,
    required String senderRole,
    this.avatarUrl,
    required this.subject,
    required this.body,
    this.timestamp,
    this.isAdmin = false,
    this.isCurrentUser = false,
  }) : senderRole = _toTitleCase(senderRole);

  /// Factory constructor to create message directly from API JSON response
  factory TicketConversationMessage.fromJson(Map<String, dynamic> json) {
    final rawRole = (json['sender_role'] ?? json['senderRole'] ?? json['role'] ?? '').toString();
    return TicketConversationMessage(
      id: json['id']?.toString() ?? '',
      senderName: _toTitleCase((json['sender_name'] ?? json['senderName'] ?? '').toString()),
      senderEmail: json['sender_email'] ?? json['senderEmail'] ?? '',
      senderRole: _toTitleCase(rawRole),
      avatarUrl: json['avatar_url'] ?? json['avatarUrl'],
      subject: json['subject'] ?? '',
      body: json['message'] ?? json['body'] ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())
          : (json['created_at'] != null
                ? DateTime.tryParse(json['created_at'].toString())
                : null),
      isAdmin: json['is_admin'] ?? json['isAdmin'] ?? false,
      isCurrentUser: json['is_current_user'] ?? json['isCurrentUser'] ?? false,
    );
  }

  /// Serialize message to JSON for API request payloads
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sender_name': senderName,
      'sender_email': senderEmail,
      'sender_role': senderRole,
      'avatar_url': avatarUrl,
      'subject': subject,
      'body': body,
      'created_at': timestamp?.toIso8601String(),
      'is_admin': isAdmin,
      'is_current_user': isCurrentUser,
    };
  }
}

class CommonTicketAdminConversationWidget extends StatefulWidget {
  final int? complaintId;
  final List<TicketConversationMessage>? initialMessages;
  final Function(String messageText, String subjectText)? onSendMessage;
  final VoidCallback? onAttachFile;
  final VoidCallback? onAttachImage;
  final String? currentUserName;
  final String? currentUserRole;
  final String? currentUserEmail;
  final int? currentUserId;
  final String? complainantRole;
  final String? complaintAgainstRole;
  final String? complaintAgainstName;
  final String? complainantName;

  const CommonTicketAdminConversationWidget({
    super.key,
    this.complaintId,
    this.initialMessages,
    this.onSendMessage,
    this.onAttachFile,
    this.onAttachImage,
    this.currentUserName,
    this.currentUserRole,
    this.currentUserEmail,
    this.currentUserId,
    this.complainantRole,
    this.complaintAgainstRole,
    this.complaintAgainstName,
    this.complainantName,
  });

  @override
  State<CommonTicketAdminConversationWidget> createState() =>
      _CommonTicketAdminConversationWidgetState();
}

class _CommonTicketAdminConversationWidgetState
    extends State<CommonTicketAdminConversationWidget> {

  late List<TicketConversationMessage> _messages;
  bool _isLoadingApi = false;
  final RichTextEditingController _messageController =
      RichTextEditingController();
  final TextEditingController _subjectController = TextEditingController();

  // Rich text formatting toggles & state
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;
  bool _isStrike = false;
  bool _isSubscript = false;
  bool _isSuperscript = false;
  TextAlign _textAlign = TextAlign.left;
  Color _textColor = const Color(0xFF1E293B);
  Color? _highlightColor;
  bool _isCode = false;
  bool _isBulletList = false;
  bool _isNumberedList = false;
  bool _hasSelection = false;
  int _selectedLineNumber = 0;

  void _onSelectionChanged() {
    final selection = _messageController.selection;
    final hasSelection = selection.isValid && !selection.isCollapsed;
    final text = _messageController.text;

    int lineNumber = 0;
    if (hasSelection && text.isNotEmpty) {
      lineNumber = 1;
      final startOffset = selection.start.clamp(0, text.length);
      for (int i = 0; i < startOffset; i++) {
        if (text[i] == '\n') {
          lineNumber++;
        }
      }
    }

    if (hasSelection != _hasSelection || lineNumber != _selectedLineNumber) {
      setState(() {
        _hasSelection = hasSelection;
        _selectedLineNumber = lineNumber;
      });
    }
  }

  String _previousText = '';

  void _handleTextChanged(String val) {
    if (_isBulletList) {
      if (val.length > _previousText.length && val.endsWith('\n')) {
        final lines = val.split('\n');
        if (lines.length >= 2) {
          final prevLine = lines[lines.length - 2].trim();
          if (prevLine == '•' || prevLine == '• ') {
            lines.removeAt(lines.length - 2);
            if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
            final newText = lines.join('\n');
            _messageController.value = TextEditingValue(
              text: newText,
              selection: TextSelection.collapsed(offset: newText.length),
            );
            setState(() {
              _isBulletList = false;
            });
            _previousText = newText;
            return;
          }
        }

        final newText = '$val• ';
        _messageController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
        _previousText = newText;
        return;
      }
    } else if (_isNumberedList) {
      if (val.length > _previousText.length && val.endsWith('\n')) {
        final lines = val.split('\n');
        if (lines.length >= 2) {
          final prevLine = lines[lines.length - 2].trim();
          final match = RegExp(r'^\d+\.$').firstMatch(prevLine);
          if (match != null || prevLine.isEmpty) {
            lines.removeAt(lines.length - 2);
            if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
            final newText = lines.join('\n');
            _messageController.value = TextEditingValue(
              text: newText,
              selection: TextSelection.collapsed(offset: newText.length),
            );
            setState(() {
              _isNumberedList = false;
            });
            _previousText = newText;
            return;
          }
        }

        final nextNum = lines.length;
        final newText = '$val$nextNum. ';
        _messageController.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
        _previousText = newText;
        return;
      }
    }

    _previousText = val;
  }

  void _toggleBulletList() {
    final text = _messageController.text;
    final isEnabling = !_isBulletList;

    setState(() {
      _isBulletList = isEnabling;
      if (isEnabling) _isNumberedList = false;
    });

    if (isEnabling) {
      if (text.isEmpty) {
        _messageController.value = const TextEditingValue(
          text: '• ',
          selection: TextSelection.collapsed(offset: 2),
        );
        _previousText = '• ';
      } else {
        final lines = text.split('\n');
        final bulletLines = lines.map((l) {
          final cleaned = l
              .replaceFirst(RegExp(r'^\d+\.\s*'), '')
              .replaceFirst(RegExp(r'^•\s*'), '');
          return '• $cleaned';
        }).join('\n');
        _messageController.value = TextEditingValue(
          text: bulletLines,
          selection: TextSelection.collapsed(offset: bulletLines.length),
        );
        _previousText = bulletLines;
      }
    } else {
      final lines = text.split('\n');
      final unbulletLines = lines.map((l) {
        if (l.startsWith('• ')) return l.substring(2);
        if (l.startsWith('•')) return l.substring(1).trimLeft();
        return l;
      }).join('\n');
      _messageController.value = TextEditingValue(
        text: unbulletLines,
        selection: TextSelection.collapsed(offset: unbulletLines.length),
      );
      _previousText = unbulletLines;
    }
  }

  void _toggleNumberedList() {
    final text = _messageController.text;
    final isEnabling = !_isNumberedList;

    setState(() {
      _isNumberedList = isEnabling;
      if (isEnabling) _isBulletList = false;
    });

    if (isEnabling) {
      if (text.isEmpty) {
        _messageController.value = const TextEditingValue(
          text: '1. ',
          selection: TextSelection.collapsed(offset: 3),
        );
        _previousText = '1. ';
      } else {
        final lines = text.split('\n');
        int count = 1;
        final numLines = lines.map((l) {
          final cleaned = l
              .replaceFirst(RegExp(r'^•\s*'), '')
              .replaceFirst(RegExp(r'^\d+\.\s*'), '');
          return '${count++}. $cleaned';
        }).join('\n');
        _messageController.value = TextEditingValue(
          text: numLines,
          selection: TextSelection.collapsed(offset: numLines.length),
        );
        _previousText = numLines;
      }
    } else {
      final lines = text.split('\n');
      final unnumLines = lines.map((l) {
        return l.replaceFirst(RegExp(r'^\d+\.\s*'), '');
      }).join('\n');
      _messageController.value = TextEditingValue(
        text: unnumLines,
        selection: TextSelection.collapsed(offset: unnumLines.length),
      );
      _previousText = unnumLines;
    }
  }

  void _insertTextPrefix(String prefix) {
    final text = _messageController.text;
    final selection = _messageController.selection;
    if (selection.isValid && selection.start >= 0) {
      final newText = text.replaceRange(selection.start, selection.end, prefix);
      _messageController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(
          offset: selection.start + prefix.length,
        ),
      );
    } else {
      _messageController.text = text + prefix;
    }
  }

  void _showInsertLinkDialog() {
    final text = _messageController.text;
    final selection = _messageController.selection;
    String selectedText = '';
    if (selection.isValid && !selection.isCollapsed) {
      final start = selection.start.clamp(0, text.length);
      final end = selection.end.clamp(0, text.length);
      selectedText = text.substring(start, end);
    }

    final urlController = TextEditingController(text: 'https://');

    showDialog(
      context: context,
      builder: (ctx) {
        String? errorMessage;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.r),
              ),
              backgroundColor: Colors.white,
              titlePadding: EdgeInsets.fromLTRB(20.w, 18.h, 16.w, 8.h),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
              actionsPadding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 14.h),
              title: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      Icons.link,
                      color: const Color(0xFF0284C7),
                      size: 20.r,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Text(
                    'Insert Link',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Montserrat',
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'URL',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Montserrat',
                      color: const Color(0xFF475569),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  TextField(
                    controller: urlController,
                    keyboardType: TextInputType.url,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: 'Poppins',
                      color: const Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'https://example.com',
                      hintStyle: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: 'Poppins',
                        color: const Color(0xFF94A3B8),
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.r),
                        borderSide: const BorderSide(
                          color: Color(0xFF0284C7),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  if (errorMessage != null) ...[
                    SizedBox(height: 8.h),
                    Text(
                      errorMessage!,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: Colors.redAccent,
                        fontFamily: 'Poppins',
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF253243),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                  ),
                  onPressed: () {
                    String url = urlController.text.trim();
                    if (url.isEmpty ||
                        url == 'https://' ||
                        url == 'http://') {
                      setDialogState(() {
                        errorMessage = 'Please enter a valid URL';
                      });
                      return;
                    }
                    if (!url.startsWith('http://') &&
                        !url.startsWith('https://')) {
                      url = 'https://$url';
                    }

                    String display = selectedText.trim();
                    if (display.isEmpty) {
                      display = url;
                    }

                    _messageController.insertHyperlink(
                      displayText: display,
                      url: url,
                      selection: selection,
                    );

                    Navigator.of(ctx).pop();
                  },
                  child: Text(
                    'Insert',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _indentText(bool increase) {
    final text = _messageController.text;
    if (text.isEmpty) return;
    if (increase) {
      _messageController.text = '    $text';
    } else if (text.startsWith('    ')) {
      _messageController.text = text.substring(4);
    } else if (text.startsWith('  ')) {
      _messageController.text = text.substring(2);
    }
  }

  void _clearFormatting() {
    setState(() {
      _isBold = false;
      _isItalic = false;
      _isUnderline = false;
      _isStrike = false;
      _isSubscript = false;
      _isSuperscript = false;
      _textAlign = TextAlign.left;
      _textColor = const Color(0xFF1E293B);
      _highlightColor = null;
      _isCode = false;
      _isBulletList = false;
      _isNumberedList = false;
    });
    _messageController.toggleStyle(clearAll: true);

    final text = _messageController.text;
    if (text.startsWith('• ')) {
      _messageController.text = text.substring(2);
    } else {
      final match = RegExp(r'^\d+\.\s*').firstMatch(text);
      if (match != null) {
        _messageController.text = text.substring(match.end);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _messages = widget.initialMessages ?? [];
    _messageController.addListener(_onSelectionChanged);
    if (widget.complaintId != null) {
      _fetchApiConversation();
    }
  }

  @override
  void didUpdateWidget(
    covariant CommonTicketAdminConversationWidget oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    if (widget.complaintId != null &&
        widget.complaintId != oldWidget.complaintId) {
      _fetchApiConversation();
    } else if (widget.initialMessages != null &&
        widget.initialMessages != oldWidget.initialMessages) {
      setState(() {
        _messages = List.from(widget.initialMessages!);
      });
    }
  }

  Future<void> _fetchApiConversation() async {
    if (widget.complaintId == null) return;
    setState(() => _isLoadingApi = true);
    try {
      final repo = CustomerSupportRepository();
      final response = await repo.getConversation(widget.complaintId!);
      final subjectText =
          response.conversation?.subject ?? 'Subject: Support Conversation';
      final raiserId = response.conversation?.raiserId ??
          response.conversation?.complainantId;
      final subjectId = response.conversation?.subjectId;

      final apiMessages = response.messages.map((m) {
        final senderTypeLower = m.senderType.toLowerCase().trim();
        final isSenderAdmin = senderTypeLower.contains('admin');
        final fullName = [
          m.firstName,
          m.lastName,
        ].where((s) => s != null && s.isNotEmpty).join(' ');

        // 1. Determine sender role
        String resolvedRole;
        if (isSenderAdmin) {
          resolvedRole = 'Admin';
        } else if (senderTypeLower == 'subject' ||
            senderTypeLower == 'against' ||
            (subjectId != null && m.senderId == subjectId)) {
          // Message is from the accused/target (e.g. Coach)
          resolvedRole = widget.complaintAgainstRole ?? 'Coach';
        } else if (senderTypeLower == 'complainant' ||
            senderTypeLower == 'raiser' ||
            (raiserId != null && m.senderId == raiserId)) {
          // Message is from complainant
          resolvedRole = widget.complainantRole ??
              widget.currentUserRole ??
              'Complainant';
        } else if (senderTypeLower.isNotEmpty && senderTypeLower != 'user') {
          resolvedRole = m.senderType;
        } else {
          resolvedRole = widget.currentUserRole ?? 'User';
        }

        // 2. Determine if message is from the logged-in user (for bubble alignment)
        bool isMsgFromCurrentUser = false;
        if (widget.currentUserId != null && widget.currentUserId! > 0) {
          isMsgFromCurrentUser = (m.senderId == widget.currentUserId);
        } else if (isSenderAdmin) {
          isMsgFromCurrentUser = false;
        } else {
          final userRoleLower =
              widget.currentUserRole?.toLowerCase().trim() ?? '';
          final complainantRoleLower =
              widget.complainantRole?.toLowerCase().trim() ?? '';
          final complaintAgainstLower =
              widget.complaintAgainstRole?.toLowerCase().trim() ?? '';

          if (userRoleLower.isNotEmpty &&
              userRoleLower == complaintAgainstLower) {
            isMsgFromCurrentUser =
                (subjectId != null && m.senderId == subjectId) ||
                    senderTypeLower == 'subject';
          } else if (userRoleLower.isNotEmpty &&
              userRoleLower == complainantRoleLower) {
            isMsgFromCurrentUser =
                (raiserId != null && m.senderId == raiserId) ||
                    senderTypeLower == 'complainant';
          } else {
            isMsgFromCurrentUser = !isSenderAdmin;
          }
        }

        // 3. Determine sender display name
        String resolvedName;
        if (fullName.isNotEmpty) {
          resolvedName = _toTitleCase(fullName);
        } else if (isSenderAdmin) {
          resolvedName = 'Admin';
        } else if (senderTypeLower == 'subject' ||
            (subjectId != null && m.senderId == subjectId)) {
          resolvedName = widget.complaintAgainstName ??
              widget.complaintAgainstRole ??
              'Coach';
        } else if (senderTypeLower == 'complainant' ||
            (raiserId != null && m.senderId == raiserId)) {
          resolvedName = widget.complainantName ??
              widget.currentUserName ??
              'Complainant';
        } else {
          resolvedName = widget.currentUserName ?? 'User';
        }

        return TicketConversationMessage(
          id: m.id.toString(),
          senderName: resolvedName,
          senderEmail:
              isMsgFromCurrentUser ? (widget.currentUserEmail ?? '') : '',
          senderRole: _toTitleCase(resolvedRole),
          subject: subjectText.startsWith('Subject:')
              ? subjectText
              : 'Subject: $subjectText',
          body: m.message,
          timestamp: DateTime.tryParse(m.createdAt),
          isAdmin: isSenderAdmin,
          isCurrentUser: isMsgFromCurrentUser,
        );
      }).toList();

      if (mounted) {
        setState(() {
          _messages = apiMessages;
        });
      }
    } catch (e) {
      debugPrint(
        'CustomerSupport: getConversation API failed ($e), retaining current messages',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingApi = false);
      }
    }
  }

  Future<void> _sendApiMessage(int complaintId, String messageHtml) async {
    try {
      final repo = CustomerSupportRepository();
      await repo.sendMessage(complaintId, messageHtml);
      _fetchApiConversation();
    } catch (e) {
      debugPrint('CustomerSupport: sendMessage API error ($e)');
    }
  }

  @override
  void dispose() {
    _messageController.removeListener(_onSelectionChanged);
    _messageController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  List<TicketConversationMessage> _getDefaultSampleMessages() {
    return [
      TicketConversationMessage(
        id: '1',
        senderName: 'Admin',
        senderEmail: 'EliteSportsArena@Info.Com',
        senderRole: 'Club',
        isAdmin: true,
        isCurrentUser: false,
        subject:
            'Subject: Warning Regarding Inappropriate Language During Training',
        body: '''
Dear Coach Name,<br/><br/>
We Have Received A Formal Complaint Regarding Your Behavior During The Training Session Held On [Date]. According To The Report, Your Comments During The Session Were Considered Rude And Made Some Players Uncomfortable.<br/><br/>
At [Platform/Club Name], We Expect All Coaches To Maintain A Respectful, Encouraging, And Professional Environment At All Times. This Includes The Use Of Appropriate Language, Tone, And Conduct When Interacting With Players, Parents, And Staff.<br/><br/>
This Message Serves As An Official Warning.<br/><br/>
Please Be Advised That Further Incidents Of Similar Nature May Result In Suspension From Coaching Activities On The Platform Or Further Disciplinary Action, As Per Our Community Guidelines.<br/><br/>
We Encourage You To Reflect On The Feedback And Ensure A Supportive And Respectful Approach In Future Sessions.<br/><br/>
If You Would Like To Discuss This Matter Or Share Your Perspective, Feel Free To Reach Out To The Admin Team.<br/><br/>
Sincerely,<br/>
Admin Name
''',
      ),
      TicketConversationMessage(
        id: '2',
        senderName: 'Coach',
        senderEmail: 'EliteSportsArena@Info.Com',
        senderRole: 'Club',
        isAdmin: false,
        isCurrentUser: true,
        subject:
            'Subject: Response To Warning – Regarding Training Session Feedback',
        body: '''
Dear AdminName,<br/><br/>
Thank You For Bringing This Matter To My Attention. I Sincerely Apologize If Any Of My Comments During The Session Were Perceived As Rude Or Inappropriate By The Players. It Was Never My Intention To Make Anyone Uncomfortable.<br/><br/>
I Understand The Importance Of Maintaining A Positive And Respectful Environment, Especially When Working With Young Athletes. I Will Be More Mindful Of My Tone And Choice Of Words Going Forward And Ensure That My Communication Reflects Encouragement And Professionalism At All Times.<br/><br/>
I Appreciate The Opportunity To Reflect And Improve, And I Remain Committed To Upholding The Standards Of The Platform And The Trust Placed In Me As A Coach.<br/><br/>
Please Feel Free To Share Any Specific Feedback That Could Help Me Better Support The Players.<br/><br/>
Regards,<br/>
Coach Name<br/>
Coach
''',
      ),
    ];
  }

  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }

  void _handleSendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    String formattedBody;

    // Process lists if bullet or numbered mode is active
    if (_isBulletList || text.startsWith('• ')) {
      final cleanText = text.startsWith('• ') ? text.substring(2) : text;
      final lines = cleanText.split('\n');
      formattedBody = '<ul>${lines.map((l) => '<li>$l</li>').join()}</ul>';
    } else if (_isNumberedList || RegExp(r'^\d+\.\s*').hasMatch(text)) {
      final cleanText = text.replaceFirst(RegExp(r'^\d+\.\s*'), '');
      final lines = cleanText.split('\n');
      formattedBody = '<ol>${lines.map((l) => '<li>$l</li>').join()}</ol>';
    } else {
      formattedBody = _messageController.toHtml().replaceAll('\n', '<br/>');
    }

    // Apply Text Alignment
    if (_textAlign == TextAlign.center) {
      formattedBody = '<div align="center">$formattedBody</div>';
    } else if (_textAlign == TextAlign.right) {
      formattedBody = '<div align="right">$formattedBody</div>';
    } else if (_textAlign == TextAlign.justify) {
      formattedBody = '<div align="justify">$formattedBody</div>';
    }

    final newMessage = TicketConversationMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      senderName: widget.currentUserName ?? 'User',
      senderEmail: widget.currentUserEmail ?? '',
      senderRole: _toTitleCase(widget.currentUserRole ?? 'User'),
      isAdmin: false,
      isCurrentUser: true,
      subject: _subjectController.text.trim().isNotEmpty
          ? 'Subject: ${_subjectController.text.trim()}'
          : 'Subject: Response To Admin',
      body: formattedBody,
    );

    setState(() {
      _messages.add(newMessage);
      _messageController.clear();
      _subjectController.clear();
      _isBold = false;
      _isItalic = false;
      _isUnderline = false;
      _isStrike = false;
      _isSubscript = false;
      _isSuperscript = false;
      _textAlign = TextAlign.left;
      _textColor = const Color(0xFF1E293B);
      _highlightColor = null;
      _isCode = false;
      _isBulletList = false;
      _isNumberedList = false;
    });

    if (widget.onSendMessage != null) {
      widget.onSendMessage!(formattedBody, newMessage.subject);
    }

    if (widget.complaintId != null) {
      _sendApiMessage(widget.complaintId!, formattedBody);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE4EFF8), Color(0xFFCCE0F0)],
        ),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white, width: 1.5),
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
          // Section Header
          Text(
            'Admin Message',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              fontFamily: 'Montserrat',
              color: const Color(0xFF1F2937),
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            '(This conversation in private between you and admin)',
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w400,
              fontFamily: 'Poppins',
              color: const Color(0xFF6B7280),
            ),
          ),
          SizedBox(height: 10.h),
          if (_isLoadingApi)
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: LinearProgressIndicator(
                  minHeight: 3.h,
                  color: const Color(0xFF3B82F6),
                  backgroundColor: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ),

          // Messages Thread
          if (_messages.isNotEmpty) ...[
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _messages.length,
              separatorBuilder: (context, index) => SizedBox(height: 10.h),
              itemBuilder: (context, index) {
                return _buildMessageItem(_messages[index]);
              },
            ),
            SizedBox(height: 10.h),
          ],

          // Message Composer Section (Rich Text Editor + Send Button)
          _buildMessageComposer(),
        ],
      ),
    );
  }

  Widget _buildMessageItem(TicketConversationMessage msg) {
    final isRightAligned = msg.isCurrentUser;

    return Column(
      crossAxisAlignment: isRightAligned
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        // Sender Header Badge (Navy Blue Pill)
        Align(
          alignment: isRightAligned
              ? Alignment.centerRight
              : Alignment.centerLeft,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: const Color(0xFF253243),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Role Badge Chip
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCE7F3),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    _toTitleCase(
                      msg.senderRole.trim().isNotEmpty
                          ? msg.senderRole
                          : (widget.currentUserRole ?? 'User'),
                    ),
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Montserrat',
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),

                // Avatar Icon
                CircleAvatar(
                  radius: 12.r,
                  backgroundColor: const Color(0xFF38BDF8),
                  child: Icon(
                    msg.isAdmin ? Icons.admin_panel_settings : Icons.person,
                    size: 14.r,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 8.w),

                // Sender Name & Email
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      msg.senderName,
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Montserrat',
                        color: const Color(0xFF38BDF8),
                      ),
                    ),
                    if (msg.senderEmail.isNotEmpty)
                      Text(
                        msg.senderEmail,
                        style: TextStyle(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Poppins',
                          color: const Color(0xFF94A3B8),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),

        SizedBox(height: 4.h),

        // Message Content Body Box
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          decoration: BoxDecoration(
            color: const Color(0xFFEBF2F9),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Subject Header
              if (msg.subject.isNotEmpty) ...[
                Text(
                  msg.subject,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Montserrat',
                    color: const Color(0xFF1E293B),
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 4.h),
              ],

              // Body Content
              HtmlWidget(
                msg.body,
                textStyle: TextStyle(
                  fontSize: 11.sp,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: const Color(0xFF333333),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMessageComposer() {
    double composerHeight = 146.h;
    double topClearanceGap = 0;

    if (_selectedLineNumber == 1) {
      composerHeight = 158.h;
      topClearanceGap = 12.h;
    } else if (_selectedLineNumber == 2) {
      composerHeight = 148.h;
      topClearanceGap = 2.h;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Text Input Box with Embedded Top Formatting Toolbar
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          height: composerHeight,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
          ),
          child: Column(
            children: [
              // Formatting Toolbar (Positioned at TOP of composer)
              _buildFormattingToolbar(),

              // Dynamic top clearance gap between toolbar and textfield
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                height: topClearanceGap,
              ),

              // Main Text Input Field
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 8.h,
                  ),
                  child: TextField(
                    controller: _messageController,
                    onChanged: _handleTextChanged,
                    maxLines: null,
                    expands: true,
                    textAlign: _textAlign,
                    contextMenuBuilder: (context, editableTextState) {
                      final anchors = editableTextState.contextMenuAnchors;
                      // Force Android native context menu to anchor BELOW if line 1 or 2 is selected
                      final customAnchors = (_selectedLineNumber == 1 || _selectedLineNumber == 2)
                          ? TextSelectionToolbarAnchors(
                              primaryAnchor: anchors.secondaryAnchor ??
                                  Offset(
                                    anchors.primaryAnchor.dx,
                                    anchors.primaryAnchor.dy + 30.h,
                                  ),
                              secondaryAnchor: anchors.primaryAnchor,
                            )
                          : anchors;
                      final items = List<ContextMenuButtonItem>.from(
                        editableTextState.contextMenuButtonItems,
                      );
                      if (editableTextState
                              .textEditingValue
                              .selection
                              .isValid &&
                          !editableTextState
                              .textEditingValue
                              .selection
                              .isCollapsed) {
                        items.insert(
                          0,
                          ContextMenuButtonItem(
                            label: 'Bold',
                            onPressed: () {
                              setState(() => _isBold = !_isBold);
                              _messageController.toggleStyle(isBold: _isBold);
                            },
                          ),
                        );
                        items.insert(
                          1,
                          ContextMenuButtonItem(
                            label: 'Italic',
                            onPressed: () {
                              setState(() => _isItalic = !_isItalic);
                              _messageController.toggleStyle(
                                isItalic: _isItalic,
                              );
                            },
                          ),
                        );
                        items.insert(
                          2,
                          ContextMenuButtonItem(
                            label: 'Underline',
                            onPressed: () {
                              setState(() => _isUnderline = !_isUnderline);
                              _messageController.toggleStyle(
                                isUnderline: _isUnderline,
                              );
                            },
                          ),
                        );
                      }
                      return AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: customAnchors,
                        buttonItems: items,
                      );
                    },
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: 'Poppins',
                      color: const Color(0xFF1E293B),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: TextStyle(
                        fontSize: 12.sp,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF94A3B8),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        SizedBox(height: 10.h),

        // Bottom Action Bar: Send Message Button (Fixed Width 139px)
        Align(
          alignment: Alignment.centerRight,
          child: InkWell(
            onTap: _handleSendMessage,
            borderRadius: BorderRadius.circular(50.r),
            child: Container(
              width: 139.w,
              height: 33.h,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF243447),
                borderRadius: BorderRadius.circular(50.r),
                border: Border.all(color: const Color(0xFF1E293B), width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Send Message',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Montserrat',
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFormattingToolbar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(10.r),
          topRight: Radius.circular(10.r),
        ),
        border: const Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildToolbarIconButton(
              text: 'B',
              isBold: true,
              isSelected: _isBold,
              onTap: () {
                setState(() => _isBold = !_isBold);
                _messageController.toggleStyle(isBold: _isBold);
              },
            ),
            _buildToolbarIconButton(
              text: 'I',
              isItalic: true,
              isSelected: _isItalic,
              onTap: () {
                setState(() => _isItalic = !_isItalic);
                _messageController.toggleStyle(isItalic: _isItalic);
              },
            ),
            _buildToolbarIconButton(
              text: 'U',
              isUnderline: true,
              isSelected: _isUnderline,
              onTap: () {
                setState(() => _isUnderline = !_isUnderline);
                _messageController.toggleStyle(isUnderline: _isUnderline);
              },
            ),
            _buildToolbarIconButton(
              text: 'S',
              isStrike: true,
              isSelected: _isStrike,
              onTap: () {
                setState(() => _isStrike = !_isStrike);
                _messageController.toggleStyle(isStrikethrough: _isStrike);
              },
            ),
            _buildToolbarIconButton(
              text: 'X₁',
              isSelected: _isSubscript,
              onTap: () {
                setState(() {
                  _isSubscript = !_isSubscript;
                  if (_isSubscript) _isSuperscript = false;
                });
                _messageController.toggleStyle(
                  isSubscript: _isSubscript,
                  isSuperscript: _isSuperscript ? true : null,
                );
              },
            ),
            _buildToolbarIconButton(
              text: 'X²',
              isSelected: _isSuperscript,
              onTap: () {
                setState(() {
                  _isSuperscript = !_isSuperscript;
                  if (_isSuperscript) _isSubscript = false;
                });
                _messageController.toggleStyle(
                  isSuperscript: _isSuperscript,
                  isSubscript: _isSubscript ? true : null,
                );
              },
            ),
            const _ToolbarDivider(),
            _buildToolbarIcon(
              Icons.format_align_left,
              isSelected: _textAlign == TextAlign.left,
              onTap: () => setState(() => _textAlign = TextAlign.left),
            ),
            _buildToolbarIcon(
              Icons.format_align_center,
              isSelected: _textAlign == TextAlign.center,
              onTap: () => setState(() => _textAlign = TextAlign.center),
            ),
            _buildToolbarIcon(
              Icons.format_align_right,
              isSelected: _textAlign == TextAlign.right,
              onTap: () => setState(() => _textAlign = TextAlign.right),
            ),
            _buildToolbarIcon(
              Icons.format_align_justify,
              isSelected: _textAlign == TextAlign.justify,
              onTap: () => setState(() => _textAlign = TextAlign.justify),
            ),
            const _ToolbarDivider(),
            PopupMenuButton<Color>(
              tooltip: 'Text Color',
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
              onSelected: (color) {
                setState(() => _textColor = color);
                _messageController.toggleStyle(textColor: color);
              },
              itemBuilder: (context) => [
                _buildColorMenuItem(const Color(0xFF1E293B), 'Default Dark'),
                _buildColorMenuItem(const Color(0xFFEF4444), 'Red'),
                _buildColorMenuItem(const Color(0xFF3B82F6), 'Blue'),
                _buildColorMenuItem(const Color(0xFF10B981), 'Green'),
                _buildColorMenuItem(const Color(0xFF8B5CF6), 'Purple'),
                _buildColorMenuItem(const Color(0xFFF97316), 'Orange'),
                _buildColorMenuItem(const Color(0xFF06B6D4), 'Cyan'),
              ],
              child: _buildToolbarIcon(
                Icons.format_color_text,
                color: _textColor,
                isSelected: _textColor != const Color(0xFF1E293B),
              ),
            ),
            PopupMenuButton<Color?>(
              tooltip: 'Highlight Color',
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
              onSelected: (color) {
                setState(() => _highlightColor = color);
                if (color == null) {
                  _messageController.toggleStyle(clearHighlightColor: true);
                } else {
                  _messageController.toggleStyle(highlightColor: color);
                }
              },
              itemBuilder: (context) => [
                _buildNullableColorMenuItem(
                  const Color(0xFFFEF08A),
                  'Yellow Highlight',
                ),
                _buildNullableColorMenuItem(
                  const Color(0xFFBAE6FD),
                  'Blue Highlight',
                ),
                _buildNullableColorMenuItem(
                  const Color(0xFFBBF7D0),
                  'Green Highlight',
                ),
                _buildNullableColorMenuItem(
                  const Color(0xFFFBCFE8),
                  'Pink Highlight',
                ),
                _buildNullableColorMenuItem(
                  const Color(0xFFFED7AA),
                  'Orange Highlight',
                ),
                _buildNullableColorMenuItem(null, 'No Highlight'),
              ],
              child: _buildToolbarIcon(
                Icons.border_color,
                color: _highlightColor ?? Colors.amber,
                isSelected: _highlightColor != null,
              ),
            ),
            PopupMenuButton<Color>(
              tooltip: 'Preset Theme Color',
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
              onSelected: (color) {
                setState(() => _textColor = color);
                _messageController.toggleStyle(textColor: color);
              },
              itemBuilder: (context) => [
                _buildColorMenuItem(const Color(0xFF2563EB), 'Royal Blue'),
                _buildColorMenuItem(const Color(0xFFDC2626), 'Crimson Red'),
                _buildColorMenuItem(const Color(0xFF059669), 'Emerald Green'),
                _buildColorMenuItem(const Color(0xFF7C3AED), 'Deep Purple'),
                _buildColorMenuItem(const Color(0xFFD97706), 'Amber Gold'),
              ],
              child: _buildToolbarIcon(
                Icons.color_lens_outlined,
                color: Colors.purple,
                isSelected: _textColor == const Color(0xFF7C3AED),
              ),
            ),
            _buildToolbarIcon(Icons.format_clear, onTap: _clearFormatting),
            const _ToolbarDivider(),
            _buildToolbarIcon(
              Icons.format_list_bulleted,
              isSelected: _isBulletList,
              onTap: _toggleBulletList,
            ),
            _buildToolbarIcon(
              Icons.format_list_numbered,
              isSelected: _isNumberedList,
              onTap: _toggleNumberedList,
            ),
            _buildToolbarIcon(
              Icons.format_indent_decrease,
              onTap: () => _indentText(false),
            ),
            _buildToolbarIcon(
              Icons.format_indent_increase,
              onTap: () => _indentText(true),
            ),
            const _ToolbarDivider(),
            _buildToolbarIcon(
              Icons.link,
              onTap: _showInsertLinkDialog,
            ),
            _buildToolbarIcon(
              Icons.image_outlined,
              onTap: () => widget.onAttachImage?.call(),
            ),
            _buildToolbarIcon(
              Icons.attach_file,
              onTap: () => widget.onAttachFile?.call(),
            ),
            _buildToolbarIcon(
              Icons.code,
              isSelected: _isCode,
              onTap: () {
                setState(() => _isCode = !_isCode);
                _messageController.toggleStyle(isCode: _isCode);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbarIconButton({
    required String text,
    bool isBold = false,
    bool isItalic = false,
    bool isUnderline = false,
    bool isStrike = false,
    bool isSelected = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
        margin: EdgeInsets.symmetric(horizontal: 2.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE2E8F0) : Colors.transparent,
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11.sp,
            fontFamily: 'Montserrat',
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
            decoration: isUnderline
                ? TextDecoration.underline
                : isStrike
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: isSelected
                ? const Color(0xFF1E293B)
                : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<Color> _buildColorMenuItem(Color color, String name) {
    final isSelected = _textColor == color || _highlightColor == color;

    return PopupMenuItem<Color>(
      value: color,
      height: 34.h,
      child: Row(
        children: [
          Container(
            width: 16.r,
            height: 16.r,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
            ),
            child: isSelected
                ? Icon(
                    Icons.check,
                    size: 10.r,
                    color: color.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
          SizedBox(width: 8.w),
          Text(
            name,
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: 'Poppins',
              color: const Color(0xFF1E293B),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  PopupMenuItem<Color?> _buildNullableColorMenuItem(Color? color, String name) {
    final isSelected = color == null
        ? _highlightColor == null
        : _highlightColor == color;

    return PopupMenuItem<Color?>(
      value: color,
      height: 34.h,
      child: Row(
        children: [
          Container(
            width: 16.r,
            height: 16.r,
            decoration: BoxDecoration(
              color: color ?? Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
            ),
            child: color == null
                ? Icon(Icons.block, size: 10.r, color: Colors.red)
                : isSelected
                ? Icon(
                    Icons.check,
                    size: 10.r,
                    color: color.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
          SizedBox(width: 8.w),
          Text(
            name,
            style: TextStyle(
              fontSize: 11.sp,
              fontFamily: 'Poppins',
              color: const Color(0xFF1E293B),
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbarIcon(
    IconData icon, {
    Color? color,
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
        margin: EdgeInsets.symmetric(horizontal: 1.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE2E8F0) : Colors.transparent,
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Icon(
          icon,
          size: 14.r,
          color:
              color ??
              (isSelected ? const Color(0xFF1E293B) : const Color(0xFF64748B)),
        ),
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  const _ToolbarDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 14.h,
      width: 1,
      margin: EdgeInsets.symmetric(horizontal: 6.w),
      color: const Color(0xFFCBD5E1),
    );
  }
}

class CharStyle {
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;
  final bool isSubscript;
  final bool isSuperscript;
  final bool isCode;
  final Color? textColor;
  final Color? highlightColor;
  final String? linkUrl;

  const CharStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
    this.isSubscript = false,
    this.isSuperscript = false,
    this.isCode = false,
    this.textColor,
    this.highlightColor,
    this.linkUrl,
  });

  CharStyle copyWith({
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    bool? isSubscript,
    bool? isSuperscript,
    bool? isCode,
    Color? textColor,
    Color? highlightColor,
    String? linkUrl,
    bool clearTextColor = false,
    bool clearHighlightColor = false,
    bool clearLinkUrl = false,
  }) {
    return CharStyle(
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
      isSubscript: isSubscript ?? this.isSubscript,
      isSuperscript: isSuperscript ?? this.isSuperscript,
      isCode: isCode ?? this.isCode,
      textColor: clearTextColor ? null : (textColor ?? this.textColor),
      highlightColor: clearHighlightColor
          ? null
          : (highlightColor ?? this.highlightColor),
      linkUrl: clearLinkUrl ? null : (linkUrl ?? this.linkUrl),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CharStyle &&
          runtimeType == other.runtimeType &&
          isBold == other.isBold &&
          isItalic == other.isItalic &&
          isUnderline == other.isUnderline &&
          isStrikethrough == other.isStrikethrough &&
          isSubscript == other.isSubscript &&
          isSuperscript == other.isSuperscript &&
          isCode == other.isCode &&
          textColor == other.textColor &&
          highlightColor == other.highlightColor &&
          linkUrl == other.linkUrl;

  @override
  int get hashCode => Object.hash(
    isBold,
    isItalic,
    isUnderline,
    isStrikethrough,
    isSubscript,
    isSuperscript,
    isCode,
    textColor,
    highlightColor,
    linkUrl,
  );
}

class RichTextEditingController extends TextEditingController {
  List<CharStyle> _charStyles = [];
  String _lastText = '';

  bool activeBold = false;
  bool activeItalic = false;
  bool activeUnderline = false;
  bool activeStrike = false;
  bool activeSubscript = false;
  bool activeSuperscript = false;
  bool activeCode = false;
  Color? activeTextColor;
  Color? activeHighlightColor;

  RichTextEditingController({super.text}) {
    _syncStylesWithText();
    addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (text == _lastText) return;
    _syncStylesWithText();
    _lastText = text;
  }

  void _syncStylesWithText() {
    final newText = text;
    final oldText = _lastText;

    if (newText == oldText && _charStyles.length == newText.length) return;

    if (newText.isEmpty) {
      _charStyles = [];
      _lastText = '';
      return;
    }

    if (oldText.isEmpty || _charStyles.length != oldText.length) {
      final activeStyle = CharStyle(
        isBold: activeBold,
        isItalic: activeItalic,
        isUnderline: activeUnderline,
        isStrikethrough: activeStrike,
        isSubscript: activeSubscript,
        isSuperscript: activeSuperscript,
        isCode: activeCode,
        textColor: activeTextColor,
        highlightColor: activeHighlightColor,
      );
      _charStyles = List.generate(newText.length, (_) => activeStyle);
      _lastText = newText;
      return;
    }

    int prefix = 0;
    while (prefix < oldText.length &&
        prefix < newText.length &&
        oldText[prefix] == newText[prefix]) {
      prefix++;
    }

    int suffix = 0;
    while (suffix < (oldText.length - prefix) &&
        suffix < (newText.length - prefix) &&
        oldText[oldText.length - 1 - suffix] ==
            newText[newText.length - 1 - suffix]) {
      suffix++;
    }

    int oldDeletedLen = oldText.length - prefix - suffix;
    int newInsertedLen = newText.length - prefix - suffix;

    if (oldDeletedLen < 0) oldDeletedLen = 0;
    if (newInsertedLen < 0) newInsertedLen = 0;

    CharStyle inheritStyle = CharStyle(
      isBold: activeBold,
      isItalic: activeItalic,
      isUnderline: activeUnderline,
      isStrikethrough: activeStrike,
      isSubscript: activeSubscript,
      isSuperscript: activeSuperscript,
      isCode: activeCode,
      textColor: activeTextColor,
      highlightColor: activeHighlightColor,
    );

    if (prefix > 0 && prefix - 1 < _charStyles.length) {
      inheritStyle = _charStyles[prefix - 1];
      if (inheritStyle.linkUrl != null) {
        inheritStyle = inheritStyle.copyWith(
          clearLinkUrl: true,
          clearTextColor: inheritStyle.textColor == const Color(0xFF2563EB),
        );
      }
    } else if (prefix < _charStyles.length) {
      inheritStyle = _charStyles[prefix];
      if (inheritStyle.linkUrl != null) {
        inheritStyle = inheritStyle.copyWith(
          clearLinkUrl: true,
          clearTextColor: inheritStyle.textColor == const Color(0xFF2563EB),
        );
      }
    }

    final newList = <CharStyle>[];
    newList.addAll(_charStyles.take(prefix));
    for (int i = 0; i < newInsertedLen; i++) {
      newList.add(inheritStyle);
    }
    int skipCount = prefix + oldDeletedLen;
    if (skipCount >= 0 && skipCount <= _charStyles.length) {
      newList.addAll(_charStyles.skip(skipCount));
    }

    if (newList.length != newText.length) {
      _charStyles = List.generate(
        newText.length,
        (i) => i < newList.length ? newList[i] : const CharStyle(),
      );
    } else {
      _charStyles = newList;
    }

    _lastText = newText;
  }

  void toggleStyle({
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
    bool? isSubscript,
    bool? isSuperscript,
    bool? isCode,
    Color? textColor,
    Color? highlightColor,
    bool clearTextColor = false,
    bool clearHighlightColor = false,
    bool clearAll = false,
  }) {
    if (clearAll) {
      activeBold = false;
      activeItalic = false;
      activeUnderline = false;
      activeStrike = false;
      activeSubscript = false;
      activeSuperscript = false;
      activeCode = false;
      activeTextColor = null;
      activeHighlightColor = null;
    }

    if (isBold != null) activeBold = isBold;
    if (isItalic != null) activeItalic = isItalic;
    if (isUnderline != null) activeUnderline = isUnderline;
    if (isStrikethrough != null) activeStrike = isStrikethrough;
    if (isSubscript != null) {
      activeSubscript = isSubscript;
      if (activeSubscript) activeSuperscript = false;
    }
    if (isSuperscript != null) {
      activeSuperscript = isSuperscript;
      if (activeSuperscript) activeSubscript = false;
    }
    if (isCode != null) activeCode = isCode;
    if (clearTextColor)
      activeTextColor = null;
    else if (textColor != null)
      activeTextColor = textColor;
    if (clearHighlightColor)
      activeHighlightColor = null;
    else if (highlightColor != null)
      activeHighlightColor = highlightColor;

    int start = 0;
    int end = text.length;

    if (selection.isValid && !selection.isCollapsed) {
      start = selection.start.clamp(0, text.length);
      end = selection.end.clamp(0, text.length);
      if (start > end) {
        final t = start;
        start = end;
        end = t;
      }
    }

    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      if (clearAll) {
        _charStyles[i] = const CharStyle();
      } else {
        final cs = _charStyles[i];
        _charStyles[i] = cs.copyWith(
          isBold: isBold,
          isItalic: isItalic,
          isUnderline: isUnderline,
          isStrikethrough: isStrikethrough,
          isSubscript: isSubscript,
          isSuperscript: isSuperscript,
          isCode: isCode,
          textColor: textColor,
          highlightColor: highlightColor,
          clearTextColor: clearTextColor,
          clearHighlightColor: clearHighlightColor,
        );
      }
    }

    notifyListeners();
  }

  void insertHyperlink({
    required String displayText,
    required String url,
    TextSelection? selection,
  }) {
    final currentText = text;
    final targetSelection = selection ?? this.selection;
    int insertStart = currentText.length;
    int insertEnd = currentText.length;

    if (targetSelection.isValid && targetSelection.start >= 0) {
      insertStart = targetSelection.start.clamp(0, currentText.length);
      insertEnd = targetSelection.end.clamp(0, currentText.length);
      if (insertStart > insertEnd) {
        final t = insertStart;
        insertStart = insertEnd;
        insertEnd = t;
      }
    }

    // Append a normal space after the link so user can immediately type normal text
    final textToInsert = '$displayText ';

    final newText =
        currentText.replaceRange(insertStart, insertEnd, textToInsert);

    final linkStyle = CharStyle(
      linkUrl: url,
      isUnderline: false,
      textColor: const Color(0xFF2563EB),
    );

    if (_charStyles.length != currentText.length) {
      _syncStylesWithText();
    }

    final newStyles = <CharStyle>[];
    if (insertStart <= _charStyles.length) {
      newStyles.addAll(_charStyles.take(insertStart));
    }
    for (int i = 0; i < displayText.length; i++) {
      newStyles.add(linkStyle);
    }
    // Trailing space has default normal style (not blue, not link)
    newStyles.add(const CharStyle());

    if (insertEnd <= _charStyles.length) {
      newStyles.addAll(_charStyles.skip(insertEnd));
    }

    _charStyles = newStyles;
    _lastText = newText;
    value = TextEditingValue(
      text: newText,
      selection:
          TextSelection.collapsed(offset: insertStart + textToInsert.length),
    );
    notifyListeners();
  }

  String toHtml() {
    final currentText = text;
    if (currentText.isEmpty) return '';
    if (_charStyles.length != currentText.length) {
      _syncStylesWithText();
    }

    final StringBuffer buffer = StringBuffer();
    int i = 0;

    while (i < currentText.length) {
      final style = i < _charStyles.length ? _charStyles[i] : const CharStyle();
      int j = i + 1;
      while (j < currentText.length) {
        final nextStyle = j < _charStyles.length
            ? _charStyles[j]
            : const CharStyle();
        if (nextStyle != style) break;
        j++;
      }

      String chunk = currentText.substring(i, j);
      chunk = chunk
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;');

      if (style.isBold) chunk = '<b>$chunk</b>';
      if (style.isItalic) chunk = '<i>$chunk</i>';
      if (style.isUnderline) chunk = '<u>$chunk</u>';
      if (style.isStrikethrough) chunk = '<s>$chunk</s>';
      if (style.isSubscript) chunk = '<sub>$chunk</sub>';
      if (style.isSuperscript) chunk = '<sup>$chunk</sup>';
      if (style.isCode) chunk = '<code>$chunk</code>';

      if (style.textColor != null &&
          style.textColor != const Color(0xFF1E293B)) {
        final hex =
            '#${style.textColor!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
        chunk = '<font color="$hex">$chunk</font>';
      }

      if (style.highlightColor != null) {
        final hex =
            '#${style.highlightColor!.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
        chunk =
            '<span style="background-color: $hex; padding: 2px 4px; border-radius: 3px;">$chunk</span>';
      }

      if (style.linkUrl != null && style.linkUrl!.isNotEmpty) {
        chunk =
            '<a href="${style.linkUrl}" style="text-decoration: none; color: #2563EB;">$chunk</a>';
      }

      buffer.write(chunk);
      i = j;
    }

    return buffer.toString();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final defaultStyle =
        style ??
        const TextStyle(
          fontSize: 12,
          fontFamily: 'Poppins',
          color: Color(0xFF1E293B),
        );
    final currentText = text;
    if (currentText.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    if (_charStyles.length != currentText.length) {
      _syncStylesWithText();
    }

    final List<InlineSpan> spans = [];
    int start = 0;

    while (start < currentText.length) {
      final CharStyle currentStyle = start < _charStyles.length
          ? _charStyles[start]
          : const CharStyle();
      int end = start + 1;
      while (end < currentText.length) {
        final CharStyle nextStyle = end < _charStyles.length
            ? _charStyles[end]
            : const CharStyle();
        if (nextStyle != currentStyle) break;
        end++;
      }

      final String segment = currentText.substring(start, end);
      final double fontSize =
          currentStyle.isSubscript || currentStyle.isSuperscript
          ? (defaultStyle.fontSize ?? 12) * 0.8
          : (defaultStyle.fontSize ?? 12);

      spans.add(
        TextSpan(
          text: segment,
          style: defaultStyle.copyWith(
            fontSize: fontSize,
            fontWeight: currentStyle.isBold ? FontWeight.bold : FontWeight.w400,
            fontStyle: currentStyle.isItalic
                ? FontStyle.italic
                : FontStyle.normal,
            fontFamily: currentStyle.isCode
                ? 'monospace'
                : defaultStyle.fontFamily,
            decoration: TextDecoration.combine([
              if (currentStyle.isUnderline) TextDecoration.underline,
              if (currentStyle.isStrikethrough) TextDecoration.lineThrough,
            ]),
            color: (currentStyle.linkUrl != null &&
                    currentStyle.linkUrl!.isNotEmpty)
                ? const Color(0xFF2563EB)
                : (currentStyle.textColor ?? defaultStyle.color),
            backgroundColor: currentStyle.highlightColor,
          ),
        ),
      );

      start = end;
    }

    return TextSpan(children: spans, style: defaultStyle);
  }
}
