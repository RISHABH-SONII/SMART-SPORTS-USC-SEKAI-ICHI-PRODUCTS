import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/common/models/api_models.dart';
// import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/models/complaint_user_item.dart';
import 'package:smart_sports/core/providers/customer_support_provider.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/customer_support/common_ticket_admin_conversation_widget.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:url_launcher/url_launcher.dart';

class CommonRaiseTicketScreen extends ConsumerStatefulWidget {
  final UserRole role;
  final SupportTicket? ticket;

  const CommonRaiseTicketScreen({super.key, required this.role, this.ticket});

  @override
  ConsumerState<CommonRaiseTicketScreen> createState() =>
      _CommonRaiseTicketScreenState();
}

class _CommonRaiseTicketScreenState
    extends ConsumerState<CommonRaiseTicketScreen> {
  final _formKey = GlobalKey<FormState>();
  final _complainantNameController = TextEditingController();
  final _complainantRoleController = TextEditingController();
  final _dateController = TextEditingController();
  final _titleController = TextEditingController();
  final _messageController = FormattedTextEditingController();
  final _messageFocusNode = FocusNode();
  final _againstIdController = TextEditingController();
  final _preferredResolutionController = TextEditingController();

  bool _isLoading = false;
  String _selectedStatus = 'Open';
  String _originalStatus = 'Open';
  bool _isSavingStatus = false;

  bool get _canChangeStatus {
    final ticket = widget.ticket;
    if (ticket == null) return false;

    // 1. Admin check via widget.role
    if (widget.role.name.toLowerCase() == 'admin') return true;

    // 2. Check currentUser from auth provider
    final currentUser = ref.watch(currentUserProvider);
    if (currentUser != null) {
      final userRole = currentUser.role?.trim().toLowerCase() ?? '';
      final designation = currentUser.designation?.trim().toLowerCase() ?? '';
      if (userRole == 'admin' ||
          userRole.contains('admin') ||
          designation.contains('admin')) {
        return true;
      }

      // 3. Creator check: match only by user ID
      if (ticket.userId != null && currentUser.id == ticket.userId) {
        return true;
      }
    }

    return false;
  }

  String _normalizeStatus(String? status) {
    if (status == null || status.trim().isEmpty) return 'Open';
    final s = status.trim().toLowerCase();
    if (s == 'closed' || s == 'resolved') return 'Closed';
    return 'Open';
  }

  File? _selectedFile;
  String? _fileError;
  String? _selectedCategory;
  String? _selectedComplaintAgainst;
  String? _selectedTargetId;
  String? _selectedTargetName;
  String? _selectedUrgency;
  String _selectedParagraph = 'paragraph';
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;
  bool _isStrikethrough = false;
  TextAlign _textAlign = TextAlign.left;
  bool _isBulletList = false;
  bool _isNumberedList = false;
  bool _isBlockquote = false;

  // Previous club API variables commented out as requested:
  // List<ClubItem> _fetchedClubs = [];
  // bool _isLoadingClubs = false;

  // Complaint Users list fetched dynamically from /api/complaint-users-list?role_name={role_name}
  List<ComplaintUserItem> _fetchedComplaintUsers = [];
  bool _isLoadingComplaintUsers = false;

  final bool _isChatMode = false;
  List<ConversationMessage> _chatMessages = [];
  bool _isLoadingChat = false;
  bool _isSendingMessage = false;
  final _chatMessageController = TextEditingController();
  final _chatScrollController = ScrollController();

  final List<String> _categories = [
    'Behavior',
    'Discipline',
    'Property',
    'Equipment',
    'Staff',
    'Facility',
    'Safety',
    'Other',
  ];

  final List<String> _complaintAgainstOptions = [
    'Coach',
    'Player',
    'Corporate',
    'Club',
    'Freelancer',
    'Merchandizer',
  ];

  final List<String> _urgencyOptions = ['Low', 'Medium', 'High'];

  // Original dropdown resolution options (commented out for reference):
  // final List<String> _resolutionOptions = [
  //   '1 Working Day',
  //   '2 Working Days',
  //   '3 Working Days',
  //   '1 Week',
  //   '2 Weeks',
  // ];

  final Map<String, List<Map<String, String>>> _targetOptions = {
    'Coach': [],
    'Player': [],
    'Corporate': [],
    'Club': [],
    'Freelancer': [],
    'Merchandizer': [],
  };

  // Previous club API implementation commented out as requested:
  // Future<void> _fetchClubs() async {
  //   if (!mounted) return;
  //   setState(() {
  //     _isLoadingClubs = true;
  //   });
  //   try {
  //     final repository = ref.read(authRepositoryProvider);
  //     final clubs = await repository.getClubsList();
  //     if (!mounted) return;
  //     setState(() {
  //       _fetchedClubs = clubs;
  //       _isLoadingClubs = false;
  //
  //       if (widget.ticket == null) {
  //         if (_selectedComplaintAgainst == 'Club' && _fetchedClubs.isNotEmpty) {
  //           _selectedTargetId = _fetchedClubs.first.id.toString();
  //           _selectedTargetName = _fetchedClubs.first.clubName;
  //           _againstIdController.text = _selectedTargetId ?? '';
  //         }
  //       } else {
  //         // View mode: Update target name if ID matches
  //         final ticket = widget.ticket!;
  //         if (ticket.complaintAgainst?.toLowerCase() == 'club') {
  //           final matching = _fetchedClubs.firstWhere(
  //             (c) => c.id.toString() == ticket.againstId,
  //             orElse: () => ClubItem(
  //               id: int.tryParse(ticket.againstId ?? '') ?? 0,
  //               userId: 0,
  //               clubName: 'Club ID #${ticket.againstId}',
  //               clubParentId: 0,
  //               noOfUsers: 0,
  //               sportsNames: const [],
  //               branches: 0,
  //               noOfCoaches: 0,
  //               noOfCourts: 0,
  //               isDeleted: 0,
  //               isFavouriteRaw: 0,
  //               ratingValue: 0,
  //               totalReviews: 0,
  //               coachImageUrls: const [],
  //               coachDetails: const [],
  //             ),
  //           );
  //           _selectedTargetName = matching.clubName;
  //         }
  //       }
  //     });
  //   } catch (e) {
  //     debugPrint('Error fetching clubs: $e');
  //     if (mounted) {
  //       setState(() {
  //         _isLoadingClubs = false;
  //       });
  //     }
  //   }
  // }

  /// Map Complaint Against option to role_name parameter required by /api/complaint-users-list
  String? _mapAgainstToRoleName(String? against) {
    if (against == null) return null;
    switch (against.toLowerCase()) {
      case 'coach':
        return 'coach';
      case 'player':
      case 'member':
        return 'member'; // Backend requires 'member' for players
      case 'corporate':
        return 'corporate';
      case 'club':
        return 'club';
      case 'freelancer':
        return 'freelancer';
      case 'merchandiser':
      case 'merchandizer':
        return 'merchandizer';
      default:
        return against.toLowerCase();
    }
  }

  /// Dynamically fetch complaint users list from API:
  /// GET /api/complaint-users-list?role_name={roleName}
  Future<void> _fetchComplaintUsers(String againstRole) async {
    final roleName = _mapAgainstToRoleName(againstRole);
    if (roleName == null) {
      if (mounted) {
        setState(() {
          _fetchedComplaintUsers = [];
          _isLoadingComplaintUsers = false;
        });
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _isLoadingComplaintUsers = true;
      _fetchedComplaintUsers = [];
    });

    try {
      final repository = ref.read(customerSupportRepositoryProvider);
      final users = await repository.getComplaintUsersList(roleName);
      if (!mounted) return;
      setState(() {
        _fetchedComplaintUsers = users;
        _isLoadingComplaintUsers = false;

        if (widget.ticket == null) {
          if (_fetchedComplaintUsers.isNotEmpty) {
            _selectedTargetId = _fetchedComplaintUsers.first.id.toString();
            _selectedTargetName = _fetchedComplaintUsers.first.displayName;
            _againstIdController.text = _selectedTargetId ?? '';
          } else {
            _selectedTargetId = null;
            _selectedTargetName = null;
            _againstIdController.text = '';
          }
        } else {
          // View mode: Update target name if ID matches
          final ticket = widget.ticket!;
          final matching = _fetchedComplaintUsers.firstWhere(
            (u) => u.id.toString() == ticket.againstId,
            orElse: () => ComplaintUserItem(
              id: int.tryParse(ticket.againstId ?? '') ?? 0,
              userId: 0,
              name: _selectedTargetName ?? 'ID #${ticket.againstId}',
            ),
          );
          _selectedTargetName = matching.displayName;
        }
      });
    } catch (e) {
      debugPrint('Error fetching complaint users for $roleName: $e');
      if (mounted) {
        setState(() {
          _isLoadingComplaintUsers = false;
        });
      }
    }
  }

  String _toTitleCase(String text) {
    if (text.trim().isEmpty) return text;
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_onMessageTextChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // _fetchClubs(); // Commented out as requested
      if (widget.ticket == null) {
        // Add mode: prefill complainant name, role, and date
        final currentUser = ref.read(currentUserProvider);
        _complainantNameController.text = currentUser?.name ?? '';
        _complainantRoleController.text = _toTitleCase(widget.role.name);
        _dateController.text = AppDateUtils.formatGlobalDate(ref, DateTime.now());

        if (_selectedComplaintAgainst != null) {
          _fetchComplaintUsers(_selectedComplaintAgainst!);
        }
      } else {
        // View mode: prefill all fields from the ticket
        final ticket = widget.ticket!;
        _selectedStatus = _normalizeStatus(ticket.status);
        _originalStatus = _selectedStatus;
        _complainantNameController.text = _toTitleCase(
          ticket.ticketFrom ?? ticket.complainantName ?? '',
        );
        _complainantRoleController.text = _toTitleCase(
          ticket.complainantRole ?? '',
        );
        String rawDate = ticket.date ?? ticket.complaintDate ?? '';
        if (rawDate.isNotEmpty) {
          try {
            final parsedDate = AppDateUtils.parseDate(rawDate) ??
                DateTime.tryParse(rawDate);
            if (parsedDate != null) {
              _dateController.text =
                  AppDateUtils.formatGlobalDate(ref, parsedDate);
            } else {
              _dateController.text = rawDate;
            }
          } catch (_) {
            _dateController.text = rawDate;
          }
        } else {
          _dateController.text = '';
        }
        _titleController.text = _toTitleCase(ticket.title);
        _messageController.text = ticket.description;
        _preferredResolutionController.text = ticket.preferredResolution ?? '';
        _againstIdController.text = ticket.againstId ?? '';

        // Find category matching case-insensitive
        final matchingCategory = _categories.firstWhere(
          (c) =>
              c.toLowerCase() == ticket.category.toLowerCase() ||
              (c == 'Behavior' &&
                  ticket.category.toLowerCase() == 'behavioral'),
          orElse: () => _categories.first,
        );
        _selectedCategory = matchingCategory;

        // Find complaint against matching case-insensitive
        if (ticket.complaintAgainst != null) {
          final ticketAgainst = ticket.complaintAgainst!.toLowerCase();
          final matchingAgainst = _complaintAgainstOptions.firstWhere(
            (a) => a.toLowerCase() == ticketAgainst,
            orElse: () => _complaintAgainstOptions.first,
          );
          _selectedComplaintAgainst = matchingAgainst;
        }

        // Find urgency matching case-insensitive
        if (ticket.urgencyLevel != null) {
          final matchingUrgency = _urgencyOptions.firstWhere(
            (u) => u.toLowerCase() == ticket.urgencyLevel!.toLowerCase(),
            orElse: () => _urgencyOptions.first,
          );
          _selectedUrgency = matchingUrgency;
        }

        // Find matching target name
        final targets = _targetOptions[_selectedComplaintAgainst] ?? [];
        final matchingTarget = targets.firstWhere(
          (t) => t['id'] == ticket.againstId,
          orElse: () => {
            'name': 'ID #${ticket.againstId}',
            'id': ticket.againstId ?? '',
          },
        );
        _selectedTargetId = matchingTarget['id']!;
        _selectedTargetName = matchingTarget['name']!;

        if (_selectedComplaintAgainst != null) {
          _fetchComplaintUsers(_selectedComplaintAgainst!);
        }
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() {
        _dateController.text = AppDateUtils.formatGlobalDate(ref, picked);
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();
        if (!mounted) return;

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
  void dispose() {
    _messageController.removeListener(_onMessageTextChanged);
    _chatMessageController.dispose();
    _chatScrollController.dispose();
    _titleController.dispose();
    _messageController.dispose();
    _messageFocusNode.dispose();
    _againstIdController.dispose();
    _preferredResolutionController.dispose();
    _complainantNameController.dispose();
    _complainantRoleController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Color _getRoleAccent() {
    switch (widget.role) {
      case UserRole.corporate:
        return const Color(0xFF414384);
      case UserRole.club:
        return const Color(0xFF414345);
      case UserRole.merchandiser:
        return const Color(0xFF2C8052);
      case UserRole.coach:
        return const Color(0xFF2C3BC5);
      case UserRole.freelancer:
        return const Color(0xFF1F6484);
      case UserRole.member:
        return const Color(0xFF009A69);
    }
  }

  void _raiseTicket() async {
    if (!_formKey.currentState!.validate() || _fileError != null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(customerSupportRepositoryProvider);

      final apiCategory = _selectedCategory == 'Behavior'
          ? 'behavioral'
          : _selectedCategory?.toLowerCase() ?? '';

      String formattedDescription = _messageController.toHtml();
      if (formattedDescription.isEmpty) {
        formattedDescription = _messageController.text;
      }

      // Convert line breaks to HTML breaks
      formattedDescription = formattedDescription.replaceAll('\n', '<br>');

      String alignStr = 'left';
      if (_textAlign == TextAlign.center) alignStr = 'center';
      if (_textAlign == TextAlign.right) alignStr = 'right';
      if (_textAlign == TextAlign.justify) alignStr = 'justify';

      formattedDescription =
          '<div style="text-align: $alignStr;">$formattedDescription</div>';

      await repository.createTicket(
        title: _titleController.text.trim(),
        category: apiCategory,
        complaintAgainst: _selectedComplaintAgainst?.toLowerCase() ?? '',
        againstId: _againstIdController.text.trim(),
        description: formattedDescription,
        preferredResolution: _preferredResolutionController.text.trim(),
        urgencyLevel: _selectedUrgency?.toLowerCase() ?? '',
        attachment: _selectedFile,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Support ticket raised successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        ref.read(customerSupportProvider.notifier).fetchTickets();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to raise support ticket: $e'),
            backgroundColor: Colors.red,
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

  Future<void> _saveStatus() async {
    if (widget.ticket?.id == null || !_canChangeStatus) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !_canChangeStatus
                ? 'Only Admin or the ticket creator can update status.'
                : 'Invalid complaint ID',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSavingStatus = true;
    });

    try {
      final repository = ref.read(customerSupportRepositoryProvider);
      await repository.updateTicketStatus(
        complaintId: widget.ticket!.id!,
        status: _selectedStatus,
      );

      // Immediately reflect in provider state and trigger refresh
      ref
          .read(customerSupportProvider.notifier)
          .updateLocalTicketStatus(widget.ticket!.id!, _selectedStatus);
      ref.read(customerSupportProvider.notifier).fetchTickets();

      if (mounted) {
        setState(() {
          _originalStatus = _selectedStatus;
          _isSavingStatus = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Complaint status updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSavingStatus = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showAttachmentDialog(
    BuildContext context,
    String fileUrl,
    String fileName,
  ) {
    if (fileUrl.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('No attachment available')));
      return;
    }

    var imageUrl = fileUrl;

    // If backend returns a local server path, strip everything up to '/public/'
    final publicIdx = imageUrl.indexOf('/public/');
    if (publicIdx != -1) {
      imageUrl = imageUrl.substring(publicIdx + '/public/'.length);
    }

    if (!imageUrl.startsWith('http')) {
      if (!imageUrl.startsWith('/')) {
        imageUrl = '/$imageUrl';
      }
      // Often Laravel storage paths start with /storage/ or just the folder name.
      // If it doesn't already have storage, we might not need to add it if the backend provides it,
      // but let's just append it to the base URL.
      imageUrl = 'https://stg-sports-admin.sekai-ichi.com$imageUrl';
    }

    final isPdf = fileName.toLowerCase().endsWith('.pdf');
    final isImage =
        fileName.toLowerCase().endsWith('.png') ||
        fileName.toLowerCase().endsWith('.jpg') ||
        fileName.toLowerCase().endsWith('.jpeg') ||
        fileName.toLowerCase().endsWith('.webp');

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Text(
                          'Upload Evidence',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (isImage)
                  Flexible(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: InteractiveViewer(
                        child: imageUrl.startsWith('http')
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.contain,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return const Padding(
                                        padding: EdgeInsets.all(24),
                                        child: CircularProgressIndicator(),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text('Failed to load image'),
                                  );
                                },
                              )
                            : Image.file(
                                File(imageUrl),
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Text('Failed to load local file'),
                                  );
                                },
                              ),
                      ),
                    ),
                  )
                else if (isPdf)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.picture_as_pdf,
                          size: 72,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          fileName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (imageUrl.startsWith('http'))
                          ElevatedButton.icon(
                            onPressed: () async {
                              final uri = Uri.parse(imageUrl);
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              } else {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not open PDF'),
                                    ),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.open_in_new, size: 18),
                            label: const Text('Open PDF Document'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.insert_drive_file,
                          size: 72,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          fileName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _fetchConversation() async {
    if (widget.ticket == null || widget.ticket!.id == null) return;
    if (_chatMessages.isEmpty) {
      setState(() {
        _isLoadingChat = true;
      });
    }
    try {
      final repository = ref.read(customerSupportRepositoryProvider);
      final response = await repository.getConversation(widget.ticket!.id!);
      if (mounted) {
        setState(() {
          _chatMessages = response.messages;
          _isLoadingChat = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      debugPrint('Error fetching conversation: $e');
      if (mounted) {
        setState(() {
          _isLoadingChat = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    if (_chatScrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_chatScrollController.hasClients) {
          _chatScrollController.animateTo(
            _chatScrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _sendChatMessage() async {
    final text = _chatMessageController.text.trim();
    if (text.isEmpty || widget.ticket == null || widget.ticket!.id == null) {
      return;
    }

    setState(() {
      _isSendingMessage = true;
    });

    try {
      final repository = ref.read(customerSupportRepositoryProvider);
      await repository.sendMessage(widget.ticket!.id!, text);
      _chatMessageController.clear();
      await _fetchConversation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send message: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingMessage = false;
        });
      }
    }
  }

  String? _getTargetDropdownValue() {
    final isViewMode = widget.ticket != null;
    if (isViewMode) return _selectedTargetId ?? '';

    final roleName = _mapAgainstToRoleName(_selectedComplaintAgainst);
    if (roleName != null) {
      if (_isLoadingComplaintUsers) return 'loading';
      if (_fetchedComplaintUsers.isEmpty) return 'no_users';
      final exists = _fetchedComplaintUsers.any(
        (u) => u.id.toString() == _selectedTargetId,
      );
      return exists ? _selectedTargetId : null;
    }

    final targets = _targetOptions[_selectedComplaintAgainst] ?? [];
    final exists = targets.any((t) => t['id'] == _selectedTargetId);
    return exists ? _selectedTargetId : null;
  }

  List<DropdownMenuItem<String>> _getTargetDropdownItems() {
    final isViewMode = widget.ticket != null;
    if (isViewMode) {
      return [
        DropdownMenuItem<String>(
          value: _selectedTargetId ?? '',
          child: Text(
            '${_selectedTargetName ?? "Target"} (ID: ${_selectedTargetId ?? ""})',
          ),
        ),
      ];
    }

    final roleName = _mapAgainstToRoleName(_selectedComplaintAgainst);
    if (roleName != null) {
      if (_isLoadingComplaintUsers) {
        return [
          const DropdownMenuItem<String>(
            value: 'loading',
            child: Text('Loading...'),
          ),
        ];
      }
      if (_fetchedComplaintUsers.isEmpty) {
        return [
          DropdownMenuItem<String>(
            value: 'no_users',
            child: Text('No ${_selectedComplaintAgainst ?? 'targets'} found'),
          ),
        ];
      }
      final seenIds = <String>{};
      final items = <DropdownMenuItem<String>>[];
      for (final u in _fetchedComplaintUsers) {
        final val = u.id.toString();
        if (seenIds.add(val)) {
          items.add(
            DropdownMenuItem<String>(
              value: val,
              child: Text('${u.displayName} (ID: ${u.id})'),
            ),
          );
        }
      }
      return items;
    }

    final targets = _targetOptions[_selectedComplaintAgainst] ?? [];
    return targets.map((t) {
      return DropdownMenuItem<String>(
        value: t['id']!,
        child: Text('${t['name']} (ID: ${t['id']})'),
      );
    }).toList();
  }

  void _applyTextStyle(String type) {
    final currentSelection = _messageController.selection;
    _messageController.toggleStyle(type);
    if (currentSelection.isValid) {
      _messageController.selection = currentSelection;
    }
    setState(() {
      _isBold = _messageController.isStyleActive('bold');
      _isItalic = _messageController.isStyleActive('italic');
      _isUnderline = _messageController.isStyleActive('underline');
      _isStrikethrough = _messageController.isStyleActive('strikethrough');
    });
  }

  void _onMessageTextChanged() {
    if (!mounted) return;
    final text = _messageController.text;
    final selection = _messageController.selection;
    if (!selection.isValid || selection.start < 0) return;

    final cursor = selection.extentOffset;
    final lineStart = text.lastIndexOf('\n', cursor > 0 ? cursor - 1 : 0);
    final actualStart = lineStart == -1 ? 0 : lineStart + 1;
    final lineEnd = text.indexOf('\n', cursor);
    final actualEnd = lineEnd == -1 ? text.length : lineEnd;

    if (actualStart <= actualEnd) {
      final currentLine = text.substring(actualStart, actualEnd);
      final isNum = RegExp(r'^\s*\d+\.').hasMatch(currentLine);
      final isBullet = RegExp(r'^\s*[•\-\*]').hasMatch(currentLine);

      final isB = _messageController.isStyleActive('bold');
      final isI = _messageController.isStyleActive('italic');
      final isU = _messageController.isStyleActive('underline');
      final isS = _messageController.isStyleActive('strikethrough');

      bool needsUpdate = false;
      if (currentLine.trim().isNotEmpty) {
        if (isNum != _isNumberedList || isBullet != _isBulletList) {
          _isNumberedList = isNum;
          _isBulletList = isBullet;
          needsUpdate = true;
        }
      }

      if (isB != _isBold ||
          isI != _isItalic ||
          isU != _isUnderline ||
          isS != _isStrikethrough) {
        _isBold = isB;
        _isItalic = isI;
        _isUnderline = isU;
        _isStrikethrough = isS;
        needsUpdate = true;
      }

      if (needsUpdate) {
        setState(() {});
      }
    }
  }

  void _applyLinePrefix(String type) {
    final text = _messageController.text;
    final selection = _messageController.selection;

    int start = selection.isValid && selection.start >= 0 ? selection.start : 0;
    int end = selection.isValid && selection.end >= 0
        ? selection.end
        : text.length;

    // If no text is selected, apply to the current line where cursor is.
    if (start == end && text.isNotEmpty) {
      final lineStart = text.lastIndexOf('\n', start > 0 ? start - 1 : 0);
      start = lineStart == -1 ? 0 : lineStart + 1;
      final lineEnd = text.indexOf('\n', end);
      end = lineEnd == -1 ? text.length : lineEnd;
    }

    String selectedText = text.substring(start, end);

    bool isAdding = false;
    if (type == 'bullet') {
      isAdding = !_isBulletList;
      _isBulletList = !_isBulletList;
      if (_isBulletList) _isNumberedList = false;
    } else if (type == 'number') {
      isAdding = !_isNumberedList;
      _isNumberedList = !_isNumberedList;
      if (_isNumberedList) _isBulletList = false;
    } else if (type == 'quote') {
      isAdding = !_isBlockquote;
      _isBlockquote = !_isBlockquote;
    }
    setState(() {});

    if (text.isEmpty && isAdding) {
      String prefix = type == 'bullet'
          ? '• '
          : (type == 'number' ? '1. ' : '"');
      String suffix = type == 'quote' ? '"' : '';
      _messageController.value = TextEditingValue(
        text: prefix + suffix,
        selection: TextSelection.collapsed(offset: prefix.length),
      );
      return;
    }

    String newSelectedText = selectedText;

    if (type == 'quote') {
      // For quotes, wrap the block in double quotes
      if (newSelectedText.startsWith('"') &&
          newSelectedText.endsWith('"') &&
          newSelectedText.length >= 2) {
        newSelectedText = newSelectedText.substring(
          1,
          newSelectedText.length - 1,
        );
      }

      if (isAdding) {
        newSelectedText = '"$newSelectedText"';
      }
    } else {
      // For bullets/numbers, apply per-line
      List<String> lines = selectedText.split('\n');
      for (int i = 0; i < lines.length; i++) {
        String line = lines[i];
        line = line.replaceFirst(RegExp(r'^•\s*'), '');
        line = line.replaceFirst(RegExp(r'^\d+\.\s*'), '');
        line = line.replaceFirst(RegExp(r'^>\s*'), '');

        if (isAdding) {
          if (type == 'bullet') {
            line = '• $line';
          } else if (type == 'number') {
            int startNum = i + 1;
            if (i == 0 && start > 0) {
              final prevNewline = text.lastIndexOf('\n', start - 2);
              final prevLineStart = prevNewline == -1 ? 0 : prevNewline + 1;
              final prevLine = text.substring(prevLineStart, start - 1);
              final prevMatch = RegExp(r'^\s*(\d+)\.').firstMatch(prevLine);
              if (prevMatch != null) {
                final prevNum = int.tryParse(prevMatch.group(1) ?? '');
                if (prevNum != null) {
                  startNum = prevNum + 1;
                }
              }
            }
            line = '$startNum. $line';
          }
        }
        lines[i] = line;
      }
      newSelectedText = lines.join('\n');
    }

    String newText =
        text.substring(0, start) + newSelectedText + text.substring(end);

    TextSelection newSelection;
    if (selection.isValid &&
        selection.start == selection.end &&
        text.isNotEmpty) {
      newSelection = TextSelection.collapsed(
        offset: (start + newSelectedText.length).clamp(0, newText.length),
      );
    } else {
      newSelection = TextSelection(
        baseOffset: start,
        extentOffset: (start + newSelectedText.length).clamp(0, newText.length),
      );
    }

    _messageController.value = TextEditingValue(
      text: newText,
      selection: newSelection,
    );
  }

  Widget _buildFieldLabel(String labelText, {bool isRequired = false}) {
    final formattedLabel = _capitalize(labelText);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          text: formattedLabel,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1F2937),
            fontFamily: 'Montserrat',
            height: 1.2,
            letterSpacing: 0.0,
          ),
          children: [
            if (isRequired)
              const TextSpan(
                text: ' *',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    String? hintText,
    TextStyle? hintStyle,
    Widget? suffixIcon,
    bool isReadOnly = false,
    Color? accentColor,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle:
          hintStyle ??
          const TextStyle(
            fontSize: 13,
            color: Color(0xFF9CA3AF),
            fontFamily: 'Poppins',
          ),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      filled: true,
      fillColor: isReadOnly ? const Color(0xFFE5E9F0) : Colors.white,
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(10),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(
          color: accentColor ?? const Color(0xFF1F2937),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      errorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red, width: 1),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }

  Widget _buildEvidenceWidget(bool isViewMode, Color accentColor) {
    if (isViewMode) {
      if (widget.ticket?.fileUrl?.isNotEmpty ?? false) {
        final fileName =
            (widget.ticket!.fileName != null &&
                widget.ticket!.fileName!.isNotEmpty)
            ? widget.ticket!.fileName!
            : widget.ticket!.fileUrl!.split('/').last;
        final ext = fileName.toLowerCase();
        final isPdf = ext.endsWith('.pdf');
        final isImage =
            ext.endsWith('.png') ||
            ext.endsWith('.jpg') ||
            ext.endsWith('.jpeg') ||
            ext.endsWith('.webp');

        String formattedUrl = widget.ticket!.fileUrl!;
        if (!formattedUrl.startsWith('http')) {
          formattedUrl = formattedUrl.replaceFirst(
            '/home/sekaichi/stg-sports-admin.sekai-ichi.com/public',
            'https://stg-sports-admin.sekai-ichi.com',
          );
          if (!formattedUrl.startsWith('http')) {
            if (formattedUrl.startsWith('/')) {
              formattedUrl =
                  'https://stg-sports-admin.sekai-ichi.com$formattedUrl';
            } else {
              formattedUrl =
                  'https://stg-sports-admin.sekai-ichi.com/$formattedUrl';
            }
          }
        }

        return InkWell(
          onTap: () => _showAttachmentDialog(context, formattedUrl, fileName),
          borderRadius: BorderRadius.circular(10.r),
          child: Container(
            width: double.infinity,
            height: isImage ? 120.h : 31.h,
            alignment: isImage ? null : Alignment.centerLeft,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 0),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F7FA),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(color: Colors.white, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8.8.r),
              child: isImage
                  ? Image.network(
                      formattedUrl,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFFF2F7FA),
                        padding: EdgeInsets.symmetric(horizontal: 12.w),
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            Icon(Icons.image, color: accentColor, size: 16.r),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                fileName,
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF333333),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Row(
                      children: [
                        Icon(
                          isPdf
                              ? Icons.picture_as_pdf
                              : Icons.insert_drive_file,
                          color: isPdf ? Colors.red : accentColor,
                          size: 16.r,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            fileName,
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF333333),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      } else {
        return Container(
          width: double.infinity,
          height: 31.h,
          alignment: Alignment.centerLeft,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F7FA),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            'No attachment provided',
            style: TextStyle(
              fontSize: 10.sp,
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w500,
              color: const Color(0xFFAAAAAA),
            ),
          ),
        );
      }
    }

    final selectedFileName = _selectedFile?.path.split('/').last ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (_selectedFile != null) {
              _showAttachmentDialog(
                context,
                _selectedFile!.path,
                selectedFileName,
              );
            } else {
              _pickFile();
            }
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Colors.white,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _selectedFile != null
                        ? selectedFileName
                        : (_fileError ?? 'Attach Evidence (Image / PDF)'),
                    style: TextStyle(
                      fontSize: 13,
                      color: _fileError != null
                          ? Colors.red
                          : (_selectedFile != null
                                ? const Color(0xFF1F2937)
                                : const Color(0xFF9CA3AF)),
                      fontFamily: 'Poppins',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  _selectedFile != null
                      ? Icons.check_circle
                      : Icons.attach_file,
                  color: _selectedFile != null
                      ? Colors.green
                      : const Color(0xFF64748B),
                  size: 20,
                ),
                if (_selectedFile != null) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _removeFile,
                    child: const Icon(
                      Icons.cancel,
                      color: Colors.red,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_fileError != null)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              _fileError!,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.red,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        const SizedBox(height: 4),
        const Text(
          '[Required file size is less than 6 MB]',
          style: TextStyle(
            fontSize: 11,
            color: Colors.red,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = _getRoleAccent();
    const gradient = AppTheme.darkNavyGradient;
    final isViewMode = widget.ticket != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFEBF2F7),
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircularBackButton(onTap: () => Navigator.of(context).pop()),
        ),
        title: Text(
          _isChatMode
              ? 'Conversation'
              : (isViewMode ? 'VIEW COMPLAINT' : 'ADD COMPLAINT'),
          style: const TextStyle(
            color: Color(0xFF1F2937),
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Montserrat',
          ),
        ),
        centerTitle: false,
        actions: [
          // Message/Conversation Icon (Commented out)
          // if (isViewMode)
          //   IconButton(
          //     icon: Icon(
          //       _isChatMode ? Icons.assignment : Icons.chat,
          //       color: const Color(0xFF1F2937),
          //     ),
          //     onPressed: () {
          //       setState(() {
          //         _isChatMode = !_isChatMode;
          //         if (_isChatMode) {
          //           _fetchConversation();
          //         }
          //       });
          //     },
          //   ),
          if (!isViewMode)
            Padding(
              padding: EdgeInsets.only(right: 16.w),
              child: Center(
                child: Container(
                  height: 30.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20.r),
                    gradient: gradient,
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _raiseTicket,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      minimumSize: Size(0, 30.h),
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            height: 16.r,
                            width: 16.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            'Submit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                  ),
                ),
              ),
            ),
          if (isViewMode && _canChangeStatus && _selectedStatus != _originalStatus)
            Padding(
              padding: EdgeInsets.only(right: 16.w),
              child: Center(
                child: Container(
                  height: 30.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20.r),
                    gradient: gradient,
                    boxShadow: [
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isSavingStatus ? null : _saveStatus,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      minimumSize: Size(0, 30.h),
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),
                    child: _isSavingStatus
                        ? SizedBox(
                            height: 16.r,
                            width: 16.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            'Save',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.sp,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Montserrat',
                            ),
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEBF2F7), Color(0xFFDCE5EE)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: _isChatMode
              ? _buildChatLayout(accentColor, gradient)
              : (isViewMode
                    ? _buildViewComplaintLayout(accentColor, gradient)
                    : _buildAddComplaintLayout(accentColor, gradient)),
        ),
      ),
    );
  }

  String _capitalize(String input) {
    if (input.trim().isEmpty) return '';
    final words = input.trim().split(RegExp(r'\s+'));
    return words
        .map((w) {
          if (w.isEmpty) return '';
          if (w.contains('/')) {
            return w
                .split('/')
                .map((part) => part.isEmpty
                    ? ''
                    : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
                .join('/');
          }
          return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
        })
        .join(' ');
  }

  String _formatDisplayDate(String? rawDate) {
    if (rawDate == null || rawDate.trim().isEmpty) return '';
    try {
      final parsed = AppDateUtils.parseDate(rawDate) ?? DateTime.tryParse(rawDate);
      if (parsed != null) {
        return AppDateUtils.formatGlobalDate(ref, parsed);
      }
      return rawDate;
    } catch (_) {
      return rawDate;
    }
  }

  Widget _buildDisabledField({
    required String labelText,
    required String valueText,
    String? hintText,
    bool isMultiLine = false,
    bool isStatusField = false,
    bool isDisabledStyle = false,
    bool isScrollable = false,
    Widget? customContent,
  }) {
    final bool hasValue =
        valueText.trim().isNotEmpty && valueText.trim() != '-';
    final String rawDisplay = hasValue ? valueText : (hintText ?? '-');
    final String displayValue = _capitalize(rawDisplay);
    final bool isPlaceholder = !hasValue && hintText != null;

    final TextStyle valueStyle = isStatusField
        ? TextStyle(
            fontSize: 12.sp,
            fontFamily: 'Montserrat',
            fontWeight: FontWeight.w700,
            height: 21.53 / 12,
            letterSpacing: 0.0,
            color: const Color(0xFF0F172A),
          )
        : TextStyle(
            fontSize: 10.sp,
            fontFamily: 'Poppins',
            fontWeight: (isPlaceholder || isDisabledStyle)
                ? FontWeight.w500
                : FontWeight.w600,
            height: 1.0,
            letterSpacing: 0.0,
            color: isDisabledStyle
                ? const Color(0xFF94A3B8)
                : isPlaceholder
                ? const Color(0xFFAAAAAA)
                : const Color(0xFF333333),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 18.h,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildFieldLabel(labelText),
          ),
        ),
        SizedBox(height: 4.h),
        Container(
          width: double.infinity,
          height: isMultiLine ? null : 31.h,
          alignment: isMultiLine ? null : Alignment.centerLeft,
          padding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: isMultiLine ? 12.h : 0,
          ),
          constraints: isMultiLine ? BoxConstraints(minHeight: 90.h) : null,
          decoration: BoxDecoration(
            color: isDisabledStyle
                ? const Color(0xFFDDE1E6)
                : const Color(0xFFF2F7FA),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child:
              customContent ??
              (isScrollable
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          displayValue,
                          style: valueStyle,
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    )
                  : Text(
                      displayValue,
                      style: valueStyle,
                      maxLines: isMultiLine ? null : 1,
                      overflow: isMultiLine ? null : TextOverflow.ellipsis,
                    )),
        ),
      ],
    );
  }

  Widget _buildStatusDropdownField() {
    if (!_canChangeStatus) {
      return _buildDisabledField(
        labelText: 'Status',
        valueText: _selectedStatus,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 18.h,
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildFieldLabel('Status'),
          ),
        ),
        SizedBox(height: 4.h),
        Container(
          width: double.infinity,
          height: 31.h,
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F7FA),
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: Colors.white, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedStatus,
              isExpanded: true,
              isDense: true,
              elevation: 3,
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: const Color(0xFF1F2937),
                size: 20.sp,
              ),
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(8.r),
              selectedItemBuilder: (BuildContext context) {
                return ['Open', 'Closed'].map<Widget>((String item) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1F2937),
                        fontFamily: 'Montserrat',
                      ),
                    ),
                  );
                }).toList();
              },
              items: [
                DropdownMenuItem<String>(
                  value: 'Open',
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Center(
                        child: Text(
                          'Open',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1F2937),
                            fontFamily: 'Montserrat',
                          ),
                        ),
                      ),
                      Positioned(
                        left: -16.0,
                        right: -16.0,
                        bottom: 0,
                        child: Container(
                          height: 1.5.h,
                          color: const Color(0xFF97BAD6),
                        ),
                      ),
                    ],
                  ),
                ),
                DropdownMenuItem<String>(
                  value: 'Closed',
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                    child: Center(
                      child: Text(
                        'Closed',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F2937),
                          fontFamily: 'Montserrat',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              onChanged: (String? newVal) {
                if (newVal != null && newVal != _selectedStatus) {
                  setState(() {
                    _selectedStatus = newVal;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildViewComplaintLayout(Color accentColor, LinearGradient gradient) {
    final currentUser = ref.watch(currentUserProvider);
    final currentRoleStr = _toTitleCase(currentUser?.role ?? widget.role.name);
    final dateResolvedVal = _formatDisplayDate(widget.ticket?.dateResolved);
    final effectiveResolvedDate = (_selectedStatus == 'Closed')
        ? (dateResolvedVal.isNotEmpty
              ? dateResolvedVal
              : AppDateUtils.formatGlobalDate(ref, DateTime.now()))
        : dateResolvedVal;
    final dateComplaintVal = _formatDisplayDate(
      widget.ticket?.complaintDate ??
          widget.ticket?.date ??
          _dateController.text,
    );
    final categoryVal = _capitalize(
      (widget.ticket?.category != null && widget.ticket!.category.isNotEmpty)
          ? widget.ticket!.category
          : (_selectedCategory ?? ''),
    );
    final titleVal =
        (widget.ticket?.title != null && widget.ticket!.title.isNotEmpty)
        ? widget.ticket!.title
        : _titleController.text;
    final descriptionVal =
        (widget.ticket?.description != null &&
            widget.ticket!.description.isNotEmpty)
        ? widget.ticket!.description
        : _messageController.text;
    final complaintAgainstVal = _capitalize(
      (widget.ticket?.complaintAgainst != null &&
              widget.ticket!.complaintAgainst!.isNotEmpty)
          ? widget.ticket!.complaintAgainst!
          : (_selectedComplaintAgainst ?? ''),
    );

    String targetNameVal = _selectedTargetName ?? '';
    if ((targetNameVal.isEmpty || targetNameVal.startsWith('ID #')) &&
        widget.ticket?.againstId != null &&
        widget.ticket!.againstId.toString().isNotEmpty) {
      final roleLabel = complaintAgainstVal.isNotEmpty
          ? complaintAgainstVal
          : 'Target';
      targetNameVal = '$roleLabel ID ${widget.ticket!.againstId}';
    }

    final resolutionVal =
        (widget.ticket?.preferredResolution != null &&
            widget.ticket!.preferredResolution!.isNotEmpty)
        ? widget.ticket!.preferredResolution!
        : _preferredResolutionController.text;
    final urgencyVal = _capitalize(
      (widget.ticket?.urgencyLevel != null &&
              widget.ticket!.urgencyLevel!.isNotEmpty)
          ? widget.ticket!.urgencyLevel!
          : (_selectedUrgency ?? ''),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
      child: Column(
        children: [
          // Card 1: Complaint Details Fields
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFE4EFF8), Color(0xFFCCE0F0)],
              ),
              borderRadius: BorderRadius.circular(20.r),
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
                // Row 1: Status & Date Resolved
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _buildStatusDropdownField()),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Date Resolved',
                        valueText: effectiveResolvedDate,
                        isDisabledStyle: true,
                        isScrollable: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),

                // Row 2: Date Of Complaint & Complaint Category
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Date Of Complaint',
                        valueText: dateComplaintVal.isNotEmpty
                            ? dateComplaintVal
                            : AppDateUtils.formatGlobalDate(ref, DateTime.now()),
                        isScrollable: true,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Complaint Category',
                        valueText: categoryVal,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),

                // Row 3: Complaint Title
                _buildDisabledField(
                  labelText: 'Complaint Title',
                  valueText: titleVal,
                ),
                SizedBox(height: 14.h),

                // Row 4: Description
                _buildFieldLabel('Description'),
                SizedBox(height: 4.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.r),
                  constraints: BoxConstraints(minHeight: 90.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F7FA),
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(color: Colors.white, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child:
                      descriptionVal.contains('<') &&
                          descriptionVal.contains('>')
                      ? HtmlWidget(
                          descriptionVal,
                          textStyle: TextStyle(
                            fontSize: 10.sp,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            height: 1.0,
                            letterSpacing: 0.0,
                            color: const Color(0xFF333333),
                          ),
                        )
                      : Text(
                          descriptionVal.isNotEmpty
                              ? descriptionVal
                              : 'No description provided',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600,
                            height: 1.0,
                            letterSpacing: 0.0,
                            color: const Color(0xFF333333),
                          ),
                        ),
                ),
                SizedBox(height: 14.h),

                // Row 5: Complaint Against & Target Name
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Complaint Against',
                        valueText: complaintAgainstVal,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Player/Coach/Club Names',
                        valueText: targetNameVal,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),

                // Row 6: Upload Evidence (Optional)
                _buildFieldLabel('Upload Evidence (Optional)'),
                SizedBox(height: 4.h),
                _buildEvidenceWidget(true, accentColor),
                SizedBox(height: 14.h),

                // Row 7: Preferred Resolution & Urgency Level
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Preferred Resolution',
                        valueText: resolutionVal,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _buildDisabledField(
                        labelText: 'Urgency Level',
                        valueText: urgencyVal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          // Card 2: Admin Message & Private Conversation Section (Separate Card)
          CommonTicketAdminConversationWidget(
            complaintId: widget.ticket?.id,
            currentUserName: _toTitleCase(
                currentUser?.name ?? widget.ticket?.complainantName ?? 'User'),
            currentUserRole: _toTitleCase(currentRoleStr),
            currentUserEmail: currentUser?.email ?? '',
            currentUserId: currentUser?.id,
            complainantRole: widget.ticket?.complainantRole != null &&
                    widget.ticket!.complainantRole!.trim().isNotEmpty
                ? _toTitleCase(widget.ticket!.complainantRole!)
                : null,
            complainantName: widget.ticket?.complainantName != null &&
                    widget.ticket!.complainantName!.trim().isNotEmpty
                ? _toTitleCase(widget.ticket!.complainantName!)
                : null,
            complaintAgainstRole: complaintAgainstVal.isNotEmpty
                ? _toTitleCase(complaintAgainstVal)
                : (widget.ticket?.complaintAgainst != null &&
                        widget.ticket!.complaintAgainst!.trim().isNotEmpty
                    ? _toTitleCase(widget.ticket!.complaintAgainst!)
                    : null),
            complaintAgainstName: targetNameVal.isNotEmpty
                ? _toTitleCase(targetNameVal)
                : null,
            onSendMessage: (messageText, subjectText) {
              // Callback for sending message to admin
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAddComplaintLayout(Color accentColor, LinearGradient gradient) {
    final isViewMode = widget.ticket != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Form(
        key: _formKey,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: AppTheme.userCardGradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // if (!isViewMode) ...[
              //   Center(
              //     child: Text(
              //       '(Create a new support ticket detailing your issue or complaint)',
              //       textAlign: TextAlign.center,
              //       style: TextStyle(
              //         fontSize: 12,
              //         color: Colors.grey[700],
              //         height: 1.4,
              //         fontFamily: 'Poppins',
              //       ),
              //     ),
              //   ),
              //   const SizedBox(height: 16),
              // ],

              // Row 1: Complainant Name & Role
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Complainant Name'),
                        TextFormField(
                          controller: _complainantNameController,
                          readOnly: true,
                          decoration: _buildInputDecoration(isReadOnly: true),
                          style: const TextStyle(
                            fontSize: 13,
                            fontFamily: 'Poppins',
                            color: Color(0xFF374151),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Complainant Role'),
                        TextFormField(
                          controller: _complainantRoleController,
                          readOnly: true,
                          decoration: _buildInputDecoration(isReadOnly: true),
                          style: const TextStyle(
                            fontSize: 13,
                            fontFamily: 'Poppins',
                            color: Color(0xFF374151),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 2: Date of Complaint & Category
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel('Date Of Complaint'),
                        TextFormField(
                          controller: _dateController,
                          readOnly: true,
                          onTap: isViewMode ? null : () => _selectDate(context),
                          decoration: _buildInputDecoration(
                            suffixIcon: const Icon(
                              Icons.calendar_today,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                            accentColor: accentColor,
                          ),
                          style: const TextStyle(
                            fontSize: 13,
                            fontFamily: 'Poppins',
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(
                          'Complaint Category',
                          isRequired: !isViewMode,
                        ),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedCategory,
                          hint: const Text(
                            'Select Category',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          validator: (value) =>
                              value == null ? 'Please select category' : null,
                          decoration: _buildInputDecoration(
                            isReadOnly: isViewMode,
                            accentColor: accentColor,
                          ),
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFF64748B),
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: isViewMode
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF1F2937),
                            fontFamily: 'Poppins',
                          ),
                          items: isViewMode
                              ? [
                                  DropdownMenuItem<String>(
                                    value: _selectedCategory ?? '',
                                    child: Text(
                                      _selectedCategory ?? 'Select Category',
                                    ),
                                  ),
                                ]
                              : _categories
                                    .map(
                                      (c) => DropdownMenuItem<String>(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                          onChanged: isViewMode
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedCategory = value);
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 3: Complaint Title
              _buildFieldLabel('Complaint Title', isRequired: !isViewMode),
              TextFormField(
                controller: _titleController,
                readOnly: isViewMode,
                contextMenuBuilder: (context, editableTextState) {
                  return AdaptiveTextSelectionToolbar.buttonItems(
                    anchors: editableTextState.contextMenuAnchors,
                    buttonItems: editableTextState.contextMenuButtonItems,
                  );
                },
                decoration: _buildInputDecoration(
                  hintText: 'Enter title or summary of issue',
                  isReadOnly: isViewMode,
                  accentColor: accentColor,
                ),
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: 'Poppins',
                  color: isViewMode
                      ? const Color(0xFF4B5563)
                      : const Color(0xFF1F2937),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Row 4: Description
              _buildFieldLabel('Description', isRequired: !isViewMode),
              isViewMode
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: HtmlWidget(
                        widget.ticket?.description ?? '-',
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'Poppins',
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(9),
                              ),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  DropdownButton<String>(
                                    value: _selectedParagraph,
                                    underline: const SizedBox(),
                                    items: [
                                      DropdownMenuItem(
                                        value: 'paragraph',
                                        child: Text(
                                          'paragraph',
                                          style: TextStyle(
                                            color: accentColor,
                                            fontFamily: 'Poppins',
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                    onChanged: (value) {
                                      if (value != null) {
                                        setState(
                                          () => _selectedParagraph = value,
                                        );
                                      }
                                    },
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildToolbarButton(
                                    icon: Icons.format_bold,
                                    isActive: _isBold,
                                    accentColor: accentColor,
                                    onTap: () => _applyTextStyle('bold'),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_italic,
                                    isActive: _isItalic,
                                    accentColor: accentColor,
                                    onTap: () => _applyTextStyle('italic'),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_underlined,
                                    isActive: _isUnderline,
                                    accentColor: accentColor,
                                    onTap: () => _applyTextStyle('underline'),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.strikethrough_s,
                                    isActive: _isStrikethrough,
                                    accentColor: accentColor,
                                    onTap: () =>
                                        _applyTextStyle('strikethrough'),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildToolbarButton(
                                    icon: Icons.format_align_left,
                                    isActive: _textAlign == TextAlign.left,
                                    accentColor: accentColor,
                                    onTap: () => setState(
                                      () => _textAlign = TextAlign.left,
                                    ),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_align_center,
                                    isActive: _textAlign == TextAlign.center,
                                    accentColor: accentColor,
                                    onTap: () => setState(
                                      () => _textAlign = TextAlign.center,
                                    ),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_align_right,
                                    isActive: _textAlign == TextAlign.right,
                                    accentColor: accentColor,
                                    onTap: () => setState(
                                      () => _textAlign = TextAlign.right,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _buildToolbarButton(
                                    icon: Icons.format_list_bulleted,
                                    isActive: _isBulletList,
                                    accentColor: accentColor,
                                    onTap: () => _applyLinePrefix('bullet'),
                                  ),
                                  _buildToolbarButton(
                                    icon: Icons.format_list_numbered,
                                    isActive: _isNumberedList,
                                    accentColor: accentColor,
                                    onTap: () => _applyLinePrefix('number'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: Color(0xFFE5E7EB)),
                          TextFormField(
                            controller: _messageController,
                            focusNode: _messageFocusNode,
                            maxLines: 5,
                            readOnly: isViewMode,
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
                            contextMenuBuilder: (context, editableTextState) {
                              final anchors =
                                  editableTextState.contextMenuAnchors;
                              final adjustedAnchors =
                                  TextSelectionToolbarAnchors(
                                    primaryAnchor:
                                        anchors.secondaryAnchor ??
                                        anchors.primaryAnchor,
                                    secondaryAnchor: anchors.secondaryAnchor,
                                  );
                              return AdaptiveTextSelectionToolbar.buttonItems(
                                anchors: adjustedAnchors,
                                buttonItems:
                                    editableTextState.contextMenuButtonItems,
                              );
                            },
                            decoration: const InputDecoration(
                              hintText:
                                  'Enter detailed description of your complaint...',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF9CA3AF),
                                fontFamily: 'Poppins',
                              ),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.all(12),
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'Poppins',
                              color: Color(0xFF1F2937),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a description';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
              const SizedBox(height: 14),

              // Row 5: Complaint Against & Target
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(
                          'Complaint Against',
                          isRequired: !isViewMode,
                        ),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedComplaintAgainst,
                          hint: const Text(
                            'Select Against',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          validator: (value) => value == null
                              ? 'Please select complaint against'
                              : null,
                          decoration: _buildInputDecoration(
                            isReadOnly: isViewMode,
                            accentColor: accentColor,
                          ),
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFF64748B),
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: isViewMode
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF1F2937),
                            fontFamily: 'Poppins',
                          ),
                          items: isViewMode
                              ? [
                                  DropdownMenuItem<String>(
                                    value: _selectedComplaintAgainst ?? '',
                                    child: Text(
                                      _selectedComplaintAgainst ??
                                          'Select Against',
                                    ),
                                  ),
                                ]
                              : _complaintAgainstOptions
                                    .map(
                                      (c) => DropdownMenuItem<String>(
                                        value: c,
                                        child: Text(c),
                                      ),
                                    )
                                    .toList(),
                          onChanged: isViewMode
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() {
                                      _selectedComplaintAgainst = value;
                                      _selectedTargetId = null;
                                      _selectedTargetName = null;
                                      _againstIdController.text = '';
                                    });

                                    final roleName = _mapAgainstToRoleName(value);
                                    if (roleName != null) {
                                      _fetchComplaintUsers(value);
                                    } else {
                                      final targets =
                                          _targetOptions[value] ?? [];
                                      setState(() {
                                        if (targets.isNotEmpty) {
                                          _selectedTargetId =
                                              targets.first['id']!;
                                          _selectedTargetName =
                                              targets.first['name']!;
                                          _againstIdController.text =
                                              _selectedTargetId!;
                                        }
                                      });
                                    }
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(
                          isViewMode
                              ? 'Player/Coach/Club Names'
                              : 'Select ${_selectedComplaintAgainst ?? 'Target'}',
                          isRequired: !isViewMode,
                        ),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          key: ValueKey(
                            '$_selectedComplaintAgainst-$_isLoadingComplaintUsers-$_selectedTargetId-${_fetchedComplaintUsers.length}',
                          ),
                          initialValue: _getTargetDropdownValue(),
                          hint: Text(
                            'Select ${_selectedComplaintAgainst ?? 'Name'}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          validator: (value) =>
                              (value == null || value == 'loading' || value == 'no_users')
                                  ? 'Please select target'
                                  : null,
                          decoration: _buildInputDecoration(
                            isReadOnly: isViewMode,
                            accentColor: accentColor,
                            suffixIcon: _isLoadingComplaintUsers
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: Padding(
                                      padding: EdgeInsets.all(10.0),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFF64748B),
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: isViewMode
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF1F2937),
                            fontFamily: 'Poppins',
                          ),
                          items: _getTargetDropdownItems(),
                          onChanged: isViewMode
                              ? null
                              : (value) {
                                  if (value != null &&
                                      value != 'loading' &&
                                      value != 'no_users') {
                                    final roleName = _mapAgainstToRoleName(
                                      _selectedComplaintAgainst,
                                    );
                                    if (roleName != null) {
                                      final selected =
                                          _fetchedComplaintUsers.firstWhere(
                                        (u) => u.id.toString() == value,
                                        orElse: () => ComplaintUserItem(
                                          id: int.tryParse(value) ?? 0,
                                          userId: 0,
                                          name: '',
                                        ),
                                      );
                                      setState(() {
                                        _selectedTargetId = value;
                                        _selectedTargetName =
                                            selected.displayName;
                                        _againstIdController.text = value;
                                      });
                                    } else {
                                      final targets =
                                          _targetOptions[_selectedComplaintAgainst] ??
                                          [];
                                      final selected = targets.firstWhere(
                                        (t) => t['id'] == value,
                                        orElse: () => {'name': '', 'id': value},
                                      );
                                      setState(() {
                                        _selectedTargetId = value;
                                        _selectedTargetName = selected['name']!;
                                        _againstIdController.text = value;
                                      });
                                    }
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 6: Upload Evidence (Optional)
              _buildFieldLabel('Upload Evidence (Optional)'),
              _buildEvidenceWidget(isViewMode, accentColor),
              const SizedBox(height: 14),

              // Row 7: Preferred Resolution & Urgency Level
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(
                          'Preferred Resolution',
                          isRequired: !isViewMode,
                        ),
                        TextFormField(
                          controller: _preferredResolutionController,
                          readOnly: isViewMode,
                          contextMenuBuilder: (context, editableTextState) {
                            return AdaptiveTextSelectionToolbar.buttonItems(
                              anchors: editableTextState.contextMenuAnchors,
                              buttonItems:
                                  editableTextState.contextMenuButtonItems,
                            );
                          },
                          decoration: _buildInputDecoration(
                            hintText: 'e.g., 3 days or 2 weeks',
                            hintStyle: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Poppins',
                            ),
                            isReadOnly: isViewMode,
                            accentColor: accentColor,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontFamily: 'Poppins',
                            color: isViewMode
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF1F2937),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Please enter preferred resolution';
                            }
                            return null;
                          },
                        ),
                        /* Original Dropdown Implementation (commented out as requested):
                                  DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue:
                                        _resolutionOptions.contains(
                                              _preferredResolutionController.text,
                                            )
                                            ? _preferredResolutionController.text
                                            : null,
                                    hint: const Text(
                                      'Select Resolution',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF9CA3AF),
                                        fontFamily: 'Poppins',
                                      ),
                                    ),
                                    validator: (value) {
                                      if (_preferredResolutionController.text.trim().isEmpty &&
                                          value == null) {
                                        return 'Please select resolution';
                                      }
                                      return null;
                                    },
                                    decoration: _buildInputDecoration(
                                      isReadOnly: isViewMode,
                                      accentColor: accentColor,
                                    ),
                                    dropdownColor: Colors.white,
                                    icon: const Icon(
                                      Icons.keyboard_arrow_down,
                                      color: Color(0xFF64748B),
                                    ),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isViewMode
                                          ? const Color(0xFF4B5563)
                                          : const Color(0xFF1F2937),
                                      fontFamily: 'Poppins',
                                    ),
                                    items: isViewMode
                                        ? [
                                            DropdownMenuItem<String>(
                                              value: _preferredResolutionController.text,
                                              child: Text(
                                                _preferredResolutionController.text.isEmpty
                                                    ? 'Select Resolution'
                                                    : _preferredResolutionController.text,
                                              ),
                                            ),
                                          ]
                                        : _resolutionOptions
                                            .map(
                                              (r) => DropdownMenuItem<String>(
                                                value: r,
                                                child: Text(r),
                                              ),
                                            )
                                            .toList(),
                                    onChanged: isViewMode
                                        ? null
                                        : (value) {
                                            if (value != null) {
                                              setState(() {
                                                _preferredResolutionController.text = value;
                                              });
                                            }
                                          },
                                  ),
                                  */
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(
                          'Urgency Level',
                          isRequired: !isViewMode,
                        ),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedUrgency,
                          hint: const Text(
                            'Select Urgency',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF9CA3AF),
                              fontFamily: 'Poppins',
                            ),
                          ),
                          validator: (value) => value == null
                              ? 'Please select urgency level'
                              : null,
                          decoration: _buildInputDecoration(
                            isReadOnly: isViewMode,
                            accentColor: accentColor,
                          ),
                          dropdownColor: Colors.white,
                          icon: const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFF64748B),
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: isViewMode
                                ? const Color(0xFF4B5563)
                                : const Color(0xFF1F2937),
                            fontFamily: 'Poppins',
                          ),
                          items: isViewMode
                              ? [
                                  DropdownMenuItem<String>(
                                    value: _selectedUrgency ?? '',
                                    child: Text(
                                      _selectedUrgency ?? 'Select Urgency',
                                    ),
                                  ),
                                ]
                              : _urgencyOptions
                                    .map(
                                      (u) => DropdownMenuItem<String>(
                                        value: u,
                                        child: Text(u),
                                      ),
                                    )
                                    .toList(),
                          onChanged: isViewMode
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedUrgency = value);
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatLayout(Color accentColor, LinearGradient gradient) {
    return Column(
      children: [
        // Message list
        Expanded(
          child: _isLoadingChat
              ? const Center(child: CircularProgressIndicator())
              : _chatMessages.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No conversation messages yet.',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Send a message to start conversation with Admin.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF4B5563),
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _chatScrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _chatMessages.length,
                  itemBuilder: (context, index) {
                    final message = _chatMessages[index];
                    final isCurrentUser =
                        message.senderType.toLowerCase() == 'complainant';
                    return _buildChatBubble(
                      message,
                      isCurrentUser,
                      accentColor,
                    );
                  },
                ),
        ),

        // Fixed Input Bar at bottom
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: TextField(
                    controller: _chatMessageController,
                    decoration: const InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: TextStyle(
                        color: Color(0xFF6B7280),
                        fontFamily: 'Poppins',
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: Color(0xFF1F2937),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendChatMessage(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _isSendingMessage
                  ? const SizedBox(
                      width: 48,
                      height: 48,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        gradient: gradient,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: _sendChatMessage,
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChatBubble(
    ConversationMessage message,
    bool isCurrentUser,
    Color accentColor,
  ) {
    String timeStr = message.createdAt;
    if (!timeStr.endsWith('Z') && !timeStr.contains('+')) {
      timeStr = '${timeStr.replaceAll(' ', 'T')}Z';
    }
    DateTime? parsedTime = DateTime.tryParse(timeStr);
    String formattedTime = '';
    if (parsedTime != null) {
      formattedTime = DateFormat('jm').format(parsedTime.toLocal());
    } else {
      formattedTime = message.createdAt;
    }

    final senderName = isCurrentUser
        ? 'You'
        : '${message.firstName ?? ''} ${message.lastName ?? ''}'.trim();
    final displayName = senderName.isEmpty ? 'Admin' : senderName;

    return Align(
      alignment: isCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isCurrentUser ? accentColor : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isCurrentUser
                ? const Radius.circular(16)
                : const Radius.circular(0),
            bottomRight: isCurrentUser
                ? const Radius.circular(0)
                : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isCurrentUser) ...[
              Text(
                displayName,
                style: TextStyle(
                  color: Colors.grey[800],
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  fontFamily: 'Montserrat',
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message.message,
              style: TextStyle(
                color: isCurrentUser ? Colors.white : Colors.black87,
                fontSize: 14,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                formattedTime,
                style: TextStyle(
                  color: isCurrentUser ? Colors.white70 : Colors.grey[600],
                  fontSize: 10,
                  fontFamily: 'Poppins',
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
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Container(
          padding: const EdgeInsets.all(6),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: isActive ? accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isActive ? Colors.white : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }
}

class CharStyle {
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final bool isStrikethrough;

  const CharStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.isStrikethrough = false,
  });

  CharStyle copyWith({
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    bool? isStrikethrough,
  }) {
    return CharStyle(
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      isStrikethrough: isStrikethrough ?? this.isStrikethrough,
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
          isStrikethrough == other.isStrikethrough;

  @override
  int get hashCode =>
      Object.hash(isBold, isItalic, isUnderline, isStrikethrough);
}

class FormattedTextEditingController extends TextEditingController {
  List<CharStyle> _charStyles = [];
  String _lastText = '';
  CharStyle? _typingStyleOverride;
  int _lastSelectionOffset = -1;

  FormattedTextEditingController({super.text}) {
    _syncStylesWithText();
    addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final textChanged = text != _lastText;
    if (textChanged) {
      _syncStylesWithText();
      _lastText = text;
    }

    if (!textChanged &&
        selection.isValid &&
        selection.isCollapsed &&
        selection.start != _lastSelectionOffset) {
      _lastSelectionOffset = selection.start;
      _typingStyleOverride = null;
    } else if (selection.isValid && selection.isCollapsed) {
      _lastSelectionOffset = selection.start;
    }
  }

  CharStyle get currentTypingStyle {
    if (_typingStyleOverride != null) {
      return _typingStyleOverride!;
    }
    if (text.isEmpty || !selection.isValid || selection.start < 0) {
      return const CharStyle();
    }
    if (selection.start < selection.end) {
      final idx = selection.start.clamp(0, _charStyles.length - 1);
      return _charStyles.isNotEmpty ? _charStyles[idx] : const CharStyle();
    }
    final pos = selection.start;
    if (pos == 0) {
      return const CharStyle();
    }
    if (pos - 1 < text.length &&
        (text[pos - 1] == '\n' || text[pos - 1] == '\r')) {
      return const CharStyle();
    }
    if (pos - 1 < _charStyles.length) {
      return _charStyles[pos - 1];
    }
    return const CharStyle();
  }

  void _syncStylesWithText() {
    final newText = text;
    final oldText = _lastText;

    if (newText == oldText && _charStyles.length == newText.length) return;

    if (newText.isEmpty) {
      _charStyles = [];
      _lastText = '';
      _typingStyleOverride = null;
      return;
    }

    if (oldText.isEmpty || _charStyles.length != oldText.length) {
      _charStyles = List.generate(newText.length, (_) => const CharStyle());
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

    final CharStyle inheritStyle = currentTypingStyle;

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

  void toggleStyle(String type) {
    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    int start = selection.isValid && selection.start >= 0 ? selection.start : 0;
    int end = selection.isValid && selection.end >= 0
        ? selection.end
        : text.length;

    if (start > end) {
      final temp = start;
      start = end;
      end = temp;
    }

    if (start == end) {
      final current = currentTypingStyle;
      final newStyle = current.copyWith(
        isBold: type == 'bold' ? !current.isBold : current.isBold,
        isItalic: type == 'italic' ? !current.isItalic : current.isItalic,
        isUnderline:
            type == 'underline' ? !current.isUnderline : current.isUnderline,
        isStrikethrough: type == 'strikethrough'
            ? !current.isStrikethrough
            : current.isStrikethrough,
      );
      _typingStyleOverride = newStyle;
      notifyListeners();
      return;
    }

    start = start.clamp(0, text.length);
    end = end.clamp(0, text.length);

    bool allHaveStyle = true;
    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      final cs = _charStyles[i];
      if (type == 'bold' && !cs.isBold) allHaveStyle = false;
      if (type == 'italic' && !cs.isItalic) allHaveStyle = false;
      if (type == 'underline' && !cs.isUnderline) allHaveStyle = false;
      if (type == 'strikethrough' && !cs.isStrikethrough) allHaveStyle = false;
    }

    bool targetState = !allHaveStyle;

    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      final cs = _charStyles[i];
      if (type == 'bold') _charStyles[i] = cs.copyWith(isBold: targetState);
      if (type == 'italic') _charStyles[i] = cs.copyWith(isItalic: targetState);
      if (type == 'underline') {
        _charStyles[i] = cs.copyWith(isUnderline: targetState);
      }
      if (type == 'strikethrough') {
        _charStyles[i] = cs.copyWith(isStrikethrough: targetState);
      }
    }

    final current = currentTypingStyle;
    _typingStyleOverride = current.copyWith(
      isBold: type == 'bold' ? targetState : current.isBold,
      isItalic: type == 'italic' ? targetState : current.isItalic,
      isUnderline: type == 'underline' ? targetState : current.isUnderline,
      isStrikethrough:
          type == 'strikethrough' ? targetState : current.isStrikethrough,
    );

    notifyListeners();
  }

  bool isStyleActive(String type) {
    if (_typingStyleOverride != null) {
      if (type == 'bold') return _typingStyleOverride!.isBold;
      if (type == 'italic') return _typingStyleOverride!.isItalic;
      if (type == 'underline') return _typingStyleOverride!.isUnderline;
      if (type == 'strikethrough') return _typingStyleOverride!.isStrikethrough;
    }

    if (text.isEmpty) return false;
    if (_charStyles.length != text.length) {
      _syncStylesWithText();
    }

    int start = selection.isValid && selection.start >= 0 ? selection.start : 0;
    int end = selection.isValid && selection.end >= 0
        ? selection.end
        : text.length;

    if (start > end) {
      final temp = start;
      start = end;
      end = temp;
    }

    if (start == end) {
      final cs = currentTypingStyle;
      if (type == 'bold') return cs.isBold;
      if (type == 'italic') return cs.isItalic;
      if (type == 'underline') return cs.isUnderline;
      if (type == 'strikethrough') return cs.isStrikethrough;
      return false;
    }

    start = start.clamp(0, text.length);
    end = end.clamp(0, text.length);

    for (int i = start; i < end; i++) {
      if (i >= _charStyles.length) break;
      final cs = _charStyles[i];
      if (type == 'bold' && cs.isBold) return true;
      if (type == 'italic' && cs.isItalic) return true;
      if (type == 'underline' && cs.isUnderline) return true;
      if (type == 'strikethrough' && cs.isStrikethrough) return true;
    }
    return false;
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
          fontSize: 14,
          fontFamily: 'Poppins',
          color: Colors.black87,
        );

    final String currentText = text;
    if (currentText.isEmpty) {
      return TextSpan(text: '', style: defaultStyle);
    }

    if (_charStyles.length != currentText.length) {
      _syncStylesWithText();
    }

    final bool hasComposing =
        withComposing &&
        value.isComposingRangeValid &&
        value.composing.start >= 0 &&
        value.composing.end <= currentText.length &&
        value.composing.start < value.composing.end;

    final int compStart = hasComposing ? value.composing.start : -1;
    final int compEnd = hasComposing ? value.composing.end : -1;

    final List<InlineSpan> spans = [];
    int start = 0;

    while (start < currentText.length) {
      final CharStyle currentStyle = start < _charStyles.length
          ? _charStyles[start]
          : const CharStyle();
      final bool isComp = hasComposing && start >= compStart && start < compEnd;

      int end = start + 1;
      while (end < currentText.length) {
        final CharStyle nextStyle = end < _charStyles.length
            ? _charStyles[end]
            : const CharStyle();
        final bool nextComp = hasComposing && end >= compStart && end < compEnd;
        if (nextStyle != currentStyle || nextComp != isComp) break;
        end++;
      }

      final String segment = currentText.substring(start, end);
      final bool underline = currentStyle.isUnderline || isComp;
      final bool strikethrough = currentStyle.isStrikethrough;

      TextDecoration decoration = TextDecoration.none;
      if (underline && strikethrough) {
        decoration = TextDecoration.combine([
          TextDecoration.underline,
          TextDecoration.lineThrough,
        ]);
      } else if (underline) {
        decoration = TextDecoration.underline;
      } else if (strikethrough) {
        decoration = TextDecoration.lineThrough;
      }

      spans.add(
        TextSpan(
          text: segment,
          style: defaultStyle.copyWith(
            fontWeight: currentStyle.isBold
                ? FontWeight.bold
                : FontWeight.normal,
            fontStyle: currentStyle.isItalic
                ? FontStyle.italic
                : FontStyle.normal,
            decoration: decoration,
          ),
        ),
      );

      start = end;
    }

    return TextSpan(style: defaultStyle, children: spans);
  }

  String toHtml() {
    final String currentText = text;
    if (currentText.isEmpty) return '';

    final StringBuffer buffer = StringBuffer();
    int start = 0;

    while (start < currentText.length) {
      final CharStyle cs = start < _charStyles.length
          ? _charStyles[start]
          : const CharStyle();

      int end = start + 1;
      while (end < currentText.length) {
        final CharStyle nextCs = end < _charStyles.length
            ? _charStyles[end]
            : const CharStyle();
        if (nextCs != cs) break;
        end++;
      }

      String segment = currentText.substring(start, end);
      if (cs.isBold) segment = '<b>$segment</b>';
      if (cs.isItalic) segment = '<i>$segment</i>';
      if (cs.isUnderline) segment = '<u>$segment</u>';
      if (cs.isStrikethrough) segment = '<s>$segment</s>';

      buffer.write(segment);
      start = end;
    }

    return buffer.toString();
  }

  void setHtml(String htmlText) {
    if (htmlText.isEmpty) {
      text = '';
      _charStyles = [];
      _lastText = '';
      return;
    }

    final RegExp tagRegExp = RegExp(r'</?(b|i|u|s)>', caseSensitive: false);
    final StringBuffer plainTextBuffer = StringBuffer();
    final List<CharStyle> styles = [];

    bool isBold = false;
    bool isItalic = false;
    bool isUnderline = false;
    bool isStrikethrough = false;

    int lastIndex = 0;
    for (final Match match in tagRegExp.allMatches(htmlText)) {
      if (match.start > lastIndex) {
        final content = htmlText.substring(lastIndex, match.start);
        plainTextBuffer.write(content);
        final cs = CharStyle(
          isBold: isBold,
          isItalic: isItalic,
          isUnderline: isUnderline,
          isStrikethrough: isStrikethrough,
        );
        for (int i = 0; i < content.length; i++) {
          styles.add(cs);
        }
      }

      final tag = match.group(0)!.toLowerCase();
      if (tag == '<b>') isBold = true;
      if (tag == '</b>') isBold = false;
      if (tag == '<i>') isItalic = true;
      if (tag == '</i>') isItalic = false;
      if (tag == '<u>') isUnderline = true;
      if (tag == '</u>') isUnderline = false;
      if (tag == '<s>') isStrikethrough = true;
      if (tag == '</s>') isStrikethrough = false;

      lastIndex = match.end;
    }

    if (lastIndex < htmlText.length) {
      final content = htmlText.substring(lastIndex);
      plainTextBuffer.write(content);
      final cs = CharStyle(
        isBold: isBold,
        isItalic: isItalic,
        isUnderline: isUnderline,
        isStrikethrough: isStrikethrough,
      );
      for (int i = 0; i < content.length; i++) {
        styles.add(cs);
      }
    }

    final newPlainText = plainTextBuffer.toString();
    text = newPlainText;
    _charStyles = styles;
    _lastText = newPlainText;
  }
}

class SmartListTextInputFormatter extends TextInputFormatter {
  final VoidCallback? onListDeactivated;
  final VoidCallback? onNumberedListContinued;
  final VoidCallback? onBulletListContinued;
  final bool Function()? isNumberedListActive;
  final bool Function()? isBulletListActive;

  SmartListTextInputFormatter({
    this.onListDeactivated,
    this.onNumberedListContinued,
    this.onBulletListContinued,
    this.isNumberedListActive,
    this.isBulletListActive,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Check if user pressed Enter (newline inserted)
    if (newValue.text.length > oldValue.text.length) {
      final changeStart =
          oldValue.selection.isValid && oldValue.selection.start >= 0
              ? oldValue.selection.start
              : _findFirstDiff(oldValue.text, newValue.text);

      final insertedLength = newValue.text.length - oldValue.text.length;
      if (changeStart >= 0 &&
          changeStart + insertedLength <= newValue.text.length) {
        final insertedText = newValue.text.substring(
          changeStart,
          changeStart + insertedLength,
        );

        if (insertedText == '\n' || insertedText == '\r\n') {
          return _handleNewline(
            oldValue,
            newValue,
            changeStart,
            insertedLength,
          );
        }
      }
    }

    // 2. Check if user pressed Backspace on an empty list prefix (e.g. "1. " or "• ")
    if (newValue.text.length < oldValue.text.length &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.baseOffset > 0) {
      final deletedOffset = oldValue.selection.baseOffset;
      final lineStart = oldValue.text.lastIndexOf('\n', deletedOffset - 1) + 1;
      final lineBeforeCursor = oldValue.text.substring(lineStart, deletedOffset);

      final emptyPrefixMatch =
          RegExp(r'^(\s*)(\d+\.|[•\-\*])\s$').firstMatch(lineBeforeCursor);
      if (emptyPrefixMatch != null) {
        final beforeLine = oldValue.text.substring(0, lineStart);
        final afterCursor = oldValue.text.substring(deletedOffset);
        onListDeactivated?.call();
        return TextEditingValue(
          text: '$beforeLine$afterCursor',
          selection: TextSelection.collapsed(offset: lineStart),
        );
      }
    }

    return newValue;
  }

  int _findFirstDiff(String a, String b) {
    int i = 0;
    while (i < a.length && i < b.length && a[i] == b[i]) {
      i++;
    }
    return i;
  }

  TextEditingValue _handleNewline(
    TextEditingValue oldValue,
    TextEditingValue newValue,
    int changeStart,
    int insertedLength,
  ) {
    final textBeforeNewline = newValue.text.substring(0, changeStart);
    final lastNewlineIndex = textBeforeNewline.lastIndexOf('\n');
    final lineStart = lastNewlineIndex == -1 ? 0 : lastNewlineIndex + 1;
    final currentLine = textBeforeNewline.substring(lineStart);

    // Case A: Empty numbered item, e.g. "2. " or "1. "
    final emptyNumbered =
        RegExp(r'^(\s*)(\d+)\.\s*$').firstMatch(currentLine);
    // Case B: Empty bullet item, e.g. "• " or "- " or "* "
    final emptyBullet =
        RegExp(r'^(\s*)([•\-\*])\s*$').firstMatch(currentLine);

    if (emptyNumbered != null || emptyBullet != null) {
      // User pressed Enter on empty list item -> Exit list mode!
      final beforeLine = newValue.text.substring(0, lineStart);
      final afterNewline = newValue.text.substring(changeStart + insertedLength);

      onListDeactivated?.call();

      return TextEditingValue(
        text: '$beforeLine$afterNewline',
        selection: TextSelection.collapsed(offset: lineStart),
      );
    }

    // Case C: Non-empty numbered item, e.g. "1. testing"
    final numberedMatch =
        RegExp(r'^(\s*)(\d+)\.\s+(.*)$').firstMatch(currentLine);
    if (numberedMatch != null) {
      final indent = numberedMatch.group(1) ?? '';
      final currentNum =
          int.tryParse(numberedMatch.group(2) ?? '1') ?? 1;
      final nextNum = currentNum + 1;
      final nextPrefix = '$indent$nextNum. ';

      onNumberedListContinued?.call();

      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final updatedAfter = _renumberSubsequent(after, nextNum);

      final newText = '$before$nextPrefix$updatedAfter';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;

      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case D: Non-empty bullet item, e.g. "• testing"
    final bulletMatch =
        RegExp(r'^(\s*)([•\-\*])\s+(.*)$').firstMatch(currentLine);
    if (bulletMatch != null) {
      final indent = bulletMatch.group(1) ?? '';
      final bulletChar = bulletMatch.group(2) ?? '•';
      final nextPrefix = '$indent$bulletChar ';

      onBulletListContinued?.call();

      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);

      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;

      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case E: Toolbar button says Numbered List is active
    if (isNumberedListActive?.call() == true) {
      const nextPrefix = '1. ';
      onNumberedListContinued?.call();
      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    // Case F: Toolbar button says Bullet List is active
    if (isBulletListActive?.call() == true) {
      const nextPrefix = '• ';
      onBulletListContinued?.call();
      final before = newValue.text.substring(0, changeStart + insertedLength);
      final after = newValue.text.substring(changeStart + insertedLength);
      final newText = '$before$nextPrefix$after';
      final newCursorPos = changeStart + insertedLength + nextPrefix.length;
      return TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newCursorPos),
      );
    }

    return newValue;
  }

  String _renumberSubsequent(String afterText, int insertedNum) {
    if (afterText.isEmpty) return afterText;
    final lines = afterText.split('\n');
    int expectedOldNum = insertedNum;
    bool modified = false;

    for (int i = 0; i < lines.length; i++) {
      final match = RegExp(r'^(\s*)(\d+)\.\s+(.*)$').firstMatch(lines[i]);
      if (match != null) {
        final currentNum = int.tryParse(match.group(2) ?? '');
        if (currentNum != null && currentNum == expectedOldNum) {
          final indent = match.group(1) ?? '';
          final rest = match.group(3) ?? '';
          final newNum = currentNum + 1;
          lines[i] = '$indent$newNum. $rest';
          expectedOldNum++;
          modified = true;
        } else {
          break;
        }
      } else {
        break;
      }
    }

    return modified ? lines.join('\n') : afterText;
  }
}
