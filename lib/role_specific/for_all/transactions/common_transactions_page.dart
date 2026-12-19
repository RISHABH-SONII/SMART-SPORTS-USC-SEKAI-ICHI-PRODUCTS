import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:smart_sports/core/config/api_config.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';
import 'package:smart_sports/core/services/storage_service.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/club/screens/transactions/provider/transaction_provider.dart';
import 'package:smart_sports/role_specific/club/screens/transactions/models/transaction_model.dart';
import 'package:smart_sports/role_specific/club/screens/transactions/models/transaction_query_params.dart';
import 'package:smart_sports/role_specific/for_all/transactions/common_transaction_card.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/list_fields_header.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';

class CommonTransactionsPage extends ConsumerStatefulWidget {
  final UserRole role;
  final String? referenceId;
  final String? referenceType;
  final bool? isNavigate;
  const CommonTransactionsPage({
    super.key,
    required this.role,
    this.referenceId,
    this.referenceType,
    this.isNavigate,
  });

  @override
  ConsumerState<CommonTransactionsPage> createState() =>
      _CommonTransactionsPageState();
}

class _CommonTransactionsPageState extends ConsumerState<CommonTransactionsPage>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final TabController _tableTabs;
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _transactionIdController =
      TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final ScrollController _filterScrollController = ScrollController();

  DateTime? _fromDate;
  DateTime? _toDate;
  DateTime? _paymentDate;
  Timer? _debounce;
  String? _activeReferenceId;
  bool _pendingNavigateLookup = false;
  bool _triedAlternateRevenueType = false;
  String _selectedPaymentMethod = 'Select';
  String _selectedPaymentStatus = 'Select';
  String _period = 'ALL'; // 'ALL', 'Financial Year', 'Flexible Duration'
  String _financeType = 'All'; // 'All', 'Settled', 'Outstanding'
  String _revenueType = 'Credit'; // 'Credit', 'Expenses'
  String _feeType = 'Platform Fee'; // 'Platform Fee', 'Bookings'
  int _currentPage = 1;
  final int _perPage = 10;

  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  // Lazy loading state
  final List<TransactionModel> _allTransactions = [];
  bool _isLoadingMore = false;
  bool _hasMorePages = true;

  // Financial Year filters
  String _financialYearStartMonth = 'APR';
  final TextEditingController _financialYearStartYearController =
      TextEditingController();
  String _financialYearEndMonth = 'MAR';
  final TextEditingController _financialYearEndYearController =
      TextEditingController();
  bool _isFinancialYearInitialized = false;

  // Flexible Duration date filters
  DateTime? _flexibleStartDate;
  DateTime? _flexibleEndDate;

  final List<String> _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  List<String> get _years {
    final currentYear = DateTime.now().year;
    final startYear =
        int.tryParse(_financialYearStartYearController.text) ?? currentYear;
    final endYear =
        int.tryParse(_financialYearEndYearController.text) ?? currentYear;
    final minYear = [startYear, endYear, 2020].reduce((a, b) => a < b ? a : b);
    final maxYear = [
      startYear,
      endYear,
      currentYear + 10,
    ].reduce((a, b) => a > b ? a : b);
    return List.generate(
      maxYear - minYear + 1,
      (index) => (minYear + index).toString(),
    );
  }

  void _initFinancialYearFromSettings(SiteSettingData? settings) {
    final now = DateTime.now();
    final currentYear = now.year;
    final currentMonth = now.month;

    // Use API values if available, else fallback to 4 (APR) and 3 (MAR)
    final apiStartMonth = settings?.financialYearStart;
    final apiEndMonth = settings?.financialYearEnd;

    final startMonthNum = int.tryParse(apiStartMonth ?? '4') ?? 4;
    final endMonthNum = int.tryParse(apiEndMonth ?? '3') ?? 3;

    if (startMonthNum >= 1 && startMonthNum <= 12) {
      _financialYearStartMonth = _months[startMonthNum - 1];
    } else {
      _financialYearStartMonth = 'APR';
    }

    if (endMonthNum >= 1 && endMonthNum <= 12) {
      _financialYearEndMonth = _months[endMonthNum - 1];
    } else {
      _financialYearEndMonth = 'MAR';
    }

    int defaultStartYear;
    int defaultEndYear;

    if (startMonthNum == 1) {
      // Calendar year: JAN to DEC
      defaultStartYear = currentYear;
      defaultEndYear = currentYear;
    } else {
      // Financial year: e.g. APR to MAR
      if (currentMonth >= startMonthNum) {
        defaultStartYear = currentYear;
        defaultEndYear = currentYear + 1;
      } else {
        defaultStartYear = currentYear - 1;
        defaultEndYear = currentYear;
      }
    }

    _financialYearStartYearController.text = defaultStartYear.toString();
    _financialYearEndYearController.text = defaultEndYear.toString();

    if (settings != null &&
        (settings.financialYearStart != null ||
            settings.financialYearEnd != null)) {
      _isFinancialYearInitialized = true;
    }
  }

  void _updateFinancialYearEnd() {
    final startMonthIndex = _months.indexOf(_financialYearStartMonth);
    final startYear =
        int.tryParse(_financialYearStartYearController.text) ??
        DateTime.now().year;

    if (startMonthIndex == 0) {
      // Start is JAN (Index 0): 12-month period ends in DEC of same year
      _financialYearEndMonth = 'DEC';
      _financialYearEndYearController.text = startYear.toString();
    } else if (startMonthIndex > 0) {
      // Start is any other month: ends in previous month of next year (e.g. APR 2026 -> MAR 2027)
      _financialYearEndMonth = _months[startMonthIndex - 1];
      _financialYearEndYearController.text = (startYear + 1).toString();
    }
  }

  @override
  void initState() {
    super.initState();
    _filterScrollController.addListener(_onFilterScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkScroll();
      }
    });
    final trimmedRef = (widget.referenceId ?? '').trim();
    if (trimmedRef.isNotEmpty && trimmedRef != '0') {
      _activeReferenceId = trimmedRef;
    }
    _pendingNavigateLookup =
        (widget.isNavigate ?? false) && _activeReferenceId != null;

    final now = DateTime.now();
    _flexibleStartDate = now;
    _flexibleEndDate = now;
    final initialSettings = ref.read(paymentSettingsServiceProvider).value;
    _initFinancialYearFromSettings(initialSettings);
    _updateFinancialYearEnd();
    final labels = _getTabLabels();
    _tableTabs = TabController(length: labels.length, vsync: this);
    _tableTabs.addListener(_onTabChanged);

    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _filterScrollController.removeListener(_onFilterScroll);
    _filterScrollController.dispose();
    _debounce?.cancel();
    _tableTabs.dispose();
    _searchController.dispose();
    _transactionIdController.dispose();
    _amountController.dispose();
    _financialYearStartYearController.dispose();
    _financialYearEndYearController.dispose();
    _scrollController.dispose();
    super.dispose();
  }


  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final currentScroll = _filterScrollController.offset;
    final canLeft = currentScroll > 5;
    final canRight = currentScroll < (maxScroll - 5);

    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canLeft;
        _canScrollRight = canRight;
      });
    }
  }


  void _checkScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final canRight = maxScroll > 5;
    if (canRight != _canScrollRight) {
      setState(() => _canScrollRight = canRight);
    }
  }

  void _scrollFilter(bool forward) {
    if (!_filterScrollController.hasClients) return;
    final target = forward
        ? (_filterScrollController.offset + 140)
        : (_filterScrollController.offset - 140);
    _filterScrollController.animateTo(
      target.clamp(0.0, _filterScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _hasMorePages) {
      _loadNextPage();
    }
  }

  void _loadNextPage() {
    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });
  }

  void _onTabChanged() {
    if (_tableTabs.indexIsChanging) {
      _resetFiltersAndPage();
    }
  }

  void _resetFiltersAndPage() {
    setState(() {
      _activeReferenceId = null;
      _pendingNavigateLookup = false;
      _currentPage = 1;
      _allTransactions.clear();
      _hasMorePages = true;
      _isLoadingMore = false;
    });
  }

  List<TransactionModel> get _displayedTransactions {
    final txIdQuery = _transactionIdController.text.trim().toLowerCase();
    final amtQuery = _amountController.text.trim().toLowerCase();

    return _allTransactions.where((t) {
      if (_activeReferenceId != null && _activeReferenceId!.isNotEmpty) {
        final refQuery = _activeReferenceId!.toLowerCase();
        final idStr = (t.id ?? '').toString().toLowerCase();
        final txIdStr = (t.transactionId ?? '').toString().toLowerCase();
        final subIdStr = (t.subscriptionId ?? '').toString().toLowerCase();
        final isSubscriptionRef =
            widget.referenceType?.toLowerCase() == 'subscription';
        final matches = isSubscriptionRef && subIdStr.isNotEmpty
            ? subIdStr == refQuery
            : (idStr == refQuery || txIdStr == refQuery || subIdStr == refQuery);
        if (!matches) {
          return false;
        }
      }
      if (txIdQuery.isNotEmpty) {
        final idStr = (t.transactionId ?? t.id ?? '').toString().toLowerCase();
        final subIdStr = (t.subscriptionId ?? '').toString().toLowerCase();
        if (!idStr.contains(txIdQuery) && !subIdStr.contains(txIdQuery)) {
          return false;
        }
      }
      if (amtQuery.isNotEmpty) {
        final amt = (t.amount ?? t.netTotalAmount ?? t.subscriptionAmount ?? '')
            .toLowerCase();
        if (!amt.contains(amtQuery)) {
          return false;
        }
      }
      if (_selectedPaymentMethod != 'Select') {
        final method = (t.paymentMethod ?? t.paymentType ?? '').toLowerCase();
        if (!method.contains(_selectedPaymentMethod.toLowerCase())) {
          return false;
        }
      }
      if (_selectedPaymentStatus != 'Select') {
        final status = (t.paymentStatus ?? '').toLowerCase();
        if (!status.contains(_selectedPaymentStatus.toLowerCase())) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  List<String> _getTabLabels() {
    return const ['Platform Fee', 'Bookings'];
  }

  String? _getServiceTypeForIndex(int index) {
    if (index == 1 || _feeType == 'Bookings') {
      return 'bookings';
    }
    return null;
  }

  int _getMonthNumber(String month) {
    const map = {
      'JAN': 1,
      'FEB': 2,
      'MAR': 3,
      'APR': 4,
      'MAY': 5,
      'JUN': 6,
      'JUL': 7,
      'AUG': 8,
      'SEP': 9,
      'OCT': 10,
      'NOV': 11,
      'DEC': 12,
    };
    return map[month] ?? 1;
  }

  TransactionQueryParams _getQueryParams() {
    String? formattedStartDate;
    String? formattedEndDate;
    String? financialYearStart;
    String? financialYearEnd;
    String? flexibleDurationStart;
    String? flexibleDurationEnd;

    if (_period == 'Financial Year') {
      final startYear =
          int.tryParse(_financialYearStartYearController.text) ?? 2026;
      final endYear =
          int.tryParse(_financialYearEndYearController.text) ?? 2027;
      final startMonth = _getMonthNumber(_financialYearStartMonth);
      final endMonth = _getMonthNumber(_financialYearEndMonth);

      formattedStartDate =
          "$startYear-${startMonth.toString().padLeft(2, '0')}-01";
      final lastDay = DateTime(endYear, endMonth + 1, 0).day;
      formattedEndDate =
          "$endYear-${endMonth.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}";

      financialYearStart =
          "${startMonth.toString().padLeft(2, '0')}-$startYear";
      financialYearEnd = "${endMonth.toString().padLeft(2, '0')}-$endYear";
    } else if (_period == 'Flexible Duration') {
      final now = DateTime.now();
      final startDate = _flexibleStartDate ?? now;
      final endDate = _flexibleEndDate ?? now;

      formattedStartDate = DateFormat('yyyy-MM-dd').format(startDate);
      formattedEndDate = DateFormat('yyyy-MM-dd').format(endDate);
      flexibleDurationStart = formattedStartDate;
      flexibleDurationEnd = formattedEndDate;
    } else {
      if (_fromDate != null) {
        formattedStartDate = DateFormat('yyyy-MM-dd').format(_fromDate!);
      }
      if (_toDate != null) {
        formattedEndDate = DateFormat('yyyy-MM-dd').format(_toDate!);
      }
    }

    String? formattedPaymentDate;
    if (_paymentDate != null) {
      formattedPaymentDate = DateFormat('yyyy-MM-dd').format(_paymentDate!);
    }

    final int effectivePerPage =
        (_pendingNavigateLookup || _activeReferenceId != null) ? 50 : _perPage;

    return TransactionQueryParams(
      page: _currentPage,
      perPage: effectivePerPage,
      serviceType: _getServiceTypeForIndex(_tableTabs.index),
      transactionId: _transactionIdController.text.isNotEmpty
          ? _transactionIdController.text
          : null,
      amount: _amountController.text.isNotEmpty ? _amountController.text : null,
      netTotalAmount: _amountController.text.isNotEmpty
          ? _amountController.text
          : null,
      paymentMethod: _selectedPaymentMethod != 'Select'
          ? _selectedPaymentMethod
          : null,
      paymentStatus: _selectedPaymentStatus != 'Select'
          ? _selectedPaymentStatus
          : null,
      // startDate: formattedStartDate,
      // endDate: formattedEndDate,
      financialYearStart: financialYearStart,
      financialYearEnd: financialYearEnd,
      flexibleDurationStart: flexibleDurationStart,
      flexibleDurationEnd: flexibleDurationEnd,
      paymentDate: formattedPaymentDate,
      orderBy: 'id|ASC',
      commonSearch: _searchController.text.isNotEmpty
          ? _searchController.text
          : null,
      transactionStatus: _financeType,
      transactionType: _revenueType == 'Credit' ? 'Credits' : _revenueType,
      transactionCategory: _feeType,
      subscriptionID: widget.referenceType?.toLowerCase() == 'subscription'
          ? widget.referenceId
          : null,
    );
  }

  Future<void> _downloadAndShareDocument({
    required int transactionId,
    required bool isInvoice,
  }) async {
    final fileName = isInvoice
        ? 'invoice_$transactionId.pdf'
        : 'receipt_$transactionId.pdf';
    final url = isInvoice
        ? ApiEndpoints.getDownloadInvoiceUrl(transactionId)
        : ApiEndpoints.getDownloadReceiptUrl(transactionId);

    double progressValue = 0.0;
    StateSetter? dialogSetState;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dCtx) => StatefulBuilder(
        builder: (context, setDState) {
          dialogSetState = setDState;
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFEAF1F8), Color(0xFF9FBFD8)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    value: progressValue > 0 ? progressValue : null,
                    color: const Color(0xFF252E42),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isInvoice
                        ? 'Downloading Invoice...'
                        : 'Downloading Receipt...',
                    style: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2B364B),
                    ),
                  ),
                  if (progressValue > 0) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${(progressValue * 100).toInt()}%',
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                        color: Color(0xFF2B364B),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );

    try {
      final token =
          await StorageService().getString('auth_token') ?? ApiConfig.authToken;
      if (token != null && ApiConfig.authToken == null) {
        ApiConfig.authToken = token;
      }

      final task = DownloadTask(
        url: url,
        filename: fileName,
        headers: {
          ...ApiConfig.headers,
          'Accept': 'application/pdf, application/json, */*',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        updates: Updates.progress,
        retries: 3,
        baseDirectory: BaseDirectory.applicationDocuments,
      );

      final result = await FileDownloader().download(
        task,
        onProgress: (progress) {
          if (progress >= 0.0 && progress <= 1.0) {
            progressValue = progress;
            dialogSetState?.call(() {});
          }
        },
      );

      if (mounted) Navigator.of(context).pop();

      if (mounted) {
        if (result.status == TaskStatus.complete) {
          if (Platform.isAndroid) {
            // Move the downloaded file to the public Downloads folder
            final dest = await FileDownloader().moveToSharedStorage(
              task,
              SharedStorage.downloads,
            );

            if (dest != null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'File downloaded successfully to Downloads folder!',
                  ),
                  action: SnackBarAction(
                    label: 'Open',
                    textColor: Colors.white,
                    onPressed: () => FileDownloader().openFile(filePath: dest),
                  ),
                ),
              );
            } else {
              final localPath = await task.filePath();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'File downloaded successfully!',
                  ),
                  action: SnackBarAction(
                    label: 'Open',
                    textColor: Colors.white,
                    onPressed: () => FileDownloader().openFile(filePath: localPath),
                  ),
                ),
              );
            }
          } else {
            // On iOS, files are stored in the app's Documents folder and visible in the Files app
            final localPath = await task.filePath();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'File downloaded successfully to Files!',
                ),
                action: SnackBarAction(
                  label: 'Open',
                  textColor: Colors.white,
                  onPressed: () => FileDownloader().openFile(filePath: localPath),
                ),
              ),
            );
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Download failed with status: ${result.status}'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    }
  }

  void _showInvoiceDialog(TransactionModel transaction) {
    showDialog(
      context: context,
      builder: (BuildContext dCtx) {
        final periodStr = _formatSubscriptionPeriod(
          transaction.subscriptionStartDate,
          transaction.subscriptionEndDate,
        );
        final paymentDateFormatted = _formatDate(transaction.paymentDate);

        final rows = [
          _buildInvoiceRow(
            'Transaction ID:',
            (transaction.transactionId ?? transaction.id)?.toString(),
          ),
          _buildInvoiceRow(
            'Subscription ID:',
            transaction.subscriptionId?.toString(),
          ),
          _buildInvoiceRow('Payment Type:', transaction.paymentType),
          _buildInvoiceRow('Net Amount:', transaction.netTotalAmount),
          _buildInvoiceRow(
            'Subscription Amount:',
            transaction.subscriptionAmount,
          ),
          if (transaction.amount != null &&
              transaction.amount != transaction.netTotalAmount &&
              transaction.amount != transaction.subscriptionAmount)
            _buildInvoiceRow('Amount:', transaction.amount),
          _buildInvoiceRow(
            'Quantity:',
            (transaction.displayQuantity)?.toString(),
          ),
          _buildInvoiceRow('Payment Method:', transaction.paymentMethod),
          _buildInvoiceRow('Payment Status:', transaction.paymentStatus),
          _buildInvoiceRow(
            'Subscription Status:',
            transaction.displaySubscriptionStatus,
          ),
          _buildInvoiceRow('Subscription Period:', periodStr),
          _buildInvoiceRow('Payment Date:', paymentDateFormatted),
        ].whereType<Widget>().toList();

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            constraints: BoxConstraints(maxWidth: 500.w),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF1F8), Color(0xFF9FBFD8)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.white, width: 2.w),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10.r,
                  offset: Offset(0, 4.h),
                ),
              ],
            ),
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoice - ${transaction.subscriptionId ?? transaction.transactionId ?? transaction.id ?? '-'}',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                    color: const Color(0xFF2B364B),
                  ),
                ),
                SizedBox(height: 14.h),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: rows.isNotEmpty
                          ? rows
                          : [
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 8.h),
                                child: Text(
                                  'No invoice details available',
                                  style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 12.sp,
                                    color: const Color(0xFF2B364B),
                                  ),
                                ),
                              ),
                            ],
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(dCtx).pop(),
                      child: Text(
                        'Close',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: const Color(0xFF252E42),
                          fontWeight: FontWeight.w600,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    ElevatedButton(
                      onPressed:
                          (transaction.paymentStatus ?? 'Paid').toLowerCase() ==
                              'pending'
                          ? null
                          : () {
                              Navigator.of(dCtx).pop();
                              final docId =
                                  transaction.subscriptionId ??
                                  transaction.transactionId ??
                                  transaction.id;
                              if (docId != null) {
                                _downloadAndShareDocument(
                                  transactionId: docId,
                                  isInvoice: true,
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Subscription/Transaction ID not found',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF252E42),
                        disabledBackgroundColor: Colors.grey,
                      ),
                      child: Text(
                        'Download PDF',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget? _buildInvoiceRow(String label, dynamic rawValue) {
    if (rawValue == null) return null;
    final value = rawValue.toString().trim();
    if (value.isEmpty ||
        value == '-' ||
        value.toLowerCase() == 'null' ||
        value == '- - -') {
      return null;
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontFamily: 'Poppins',
              fontSize: 12.sp,
              color: const Color(0xFF2B364B),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12.sp,
                color: const Color(0xFF2B364B),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty || dateStr.trim() == '-') {
      return null;
    }
    try {
      final date = AppDateUtils.parseDate(dateStr.trim()) ??
          DateTime.tryParse(dateStr.trim());
      if (date != null) {
        return AppDateUtils.formatGlobalDate(ref, date);
      }
      return dateStr.trim();
    } catch (_) {
      return dateStr.trim();
    }
  }

  String? _formatSubscriptionPeriod(String? start, String? end) {
    final startFormatted = _formatDate(start);
    final endFormatted = _formatDate(end);

    final hasStart =
        startFormatted != null &&
        startFormatted != '-' &&
        startFormatted.isNotEmpty;
    final hasEnd =
        endFormatted != null && endFormatted != '-' && endFormatted.isNotEmpty;

    if (hasStart && hasEnd) {
      return '$startFormatted - $endFormatted';
    } else if (hasStart) {
      return startFormatted;
    } else if (hasEnd) {
      return endFormatted;
    }
    return null;
  }

  void _downloadReceipt(TransactionModel transaction) {
    showDialog(
      context: context,
      builder: (BuildContext dCtx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            constraints: BoxConstraints(maxWidth: 400.w),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFEAF1F8), Color(0xFF9FBFD8)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.white, width: 2.w),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10.r,
                  offset: Offset(0, 4.h),
                ),
              ],
            ),
            padding: EdgeInsets.all(16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Download Receipt',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontWeight: FontWeight.bold,
                    fontSize: 16.sp,
                    color: const Color(0xFF2B364B),
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'Are you sure you want to download the receipt for ${transaction.subscriptionId != null ? 'Subscription ${transaction.subscriptionId}' : 'Transaction ${transaction.transactionId ?? transaction.id ?? '-'}'}?',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: const Color(0xFF2B364B),
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(dCtx).pop(),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: const Color(0xFF252E42),
                          fontWeight: FontWeight.w600,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(dCtx).pop();
                        final docId =
                            transaction.subscriptionId ??
                            transaction.transactionId ??
                            transaction.id;
                        if (docId != null) {
                          _downloadAndShareDocument(
                            transactionId: docId,
                            isInvoice: false,
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Subscription/Transaction ID not found',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF252E42),
                      ),
                      child: Text(
                        'Download',
                        style: TextStyle(
                          fontFamily: 'Montserrat',
                          color: Colors.white,
                          fontSize: 12.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    ref.listen<AsyncValue<SiteSettingData?>>(paymentSettingsServiceProvider, (
      prev,
      next,
    ) {
      final settings = next.value;
      if (settings != null && !_isFinancialYearInitialized) {
        setState(() {
          _initFinancialYearFromSettings(settings);
          _updateFinancialYearEnd();
          if (_period == 'Financial Year') {
            _resetFiltersAndPage();
          }
        });
      }
    });

    final queryParams = _getQueryParams();
    final transactionsAsync = ref.watch(transactionListProvider(queryParams));

    return Scaffold(
      backgroundColor: const Color(0xFFEDF3F7),
      appBar: CustomAppBar(
        title: 'TRANSACTIONS',
        role: widget.role,
        backgroundColor: const Color(0xFFEDF3F7),
      ),
      drawer: _buildDrawer(),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 6.h),

            // Level 1: Finance Type Segmented Control (All | Settled | Outstanding)
            _buildFinanceTypeBar(),

            SizedBox(height: 10.h),

            // Level 2: Revenue Type Pills (Credit | Expenses)
            Transform.translate(
              offset: const Offset(0, 1),
              child: _buildRevenueTypeBar(),
            ),

            // Main White Container covering Level 3 Fee Type Tabs, Search, Sub-filters, Header & List View
            Expanded(
              child: Container(
                margin: EdgeInsets.fromLTRB(10.w, 0, 10.w, 4.h),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1F8),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: const Color(0xFF233246),
                    width: 1.w,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8.r,
                      offset: Offset(0, 2.h),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Level 3 Fee Type Tabs (Platform Fee | Bookings) via shared TabSelector
                    _buildFeeTypeTabs(),

                    SizedBox(height: 8.h),

                    // Search Bar using shared SearchMenuBar widget
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 2.h,
                      ),
                      child: SearchMenuBar(
                        controller: _searchController,
                        onSearch: _resetFiltersAndPage,
                        onChanged: (v) {
                          if (_debounce?.isActive ?? false) {
                            _debounce!.cancel();
                          }
                          _debounce = Timer(
                            const Duration(milliseconds: 500),
                            () {
                              _resetFiltersAndPage();
                            },
                          );
                        },
                        showFilter: false,
                        showMenuIcon: true,
                      ),
                    ),

                    SizedBox(height: 6.h),

                    // Top Period Chips ("All", "Financial Year", "Flexible Duration")
                    Transform.translate(
                      offset: const Offset(0, 1),
                      child: _buildPeriodSelection(),
                    ),

                    // 1px Border Container wrapping Sub-filter Date Bar, Column Filters Bar, ListFieldsHeader & Transactions List
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.fromLTRB(6.w, 0, 6.w, 6.h),
                        padding: EdgeInsets.all(6.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: const Color(0xFF233246),
                            width: 1.w,
                          ),
                        ),
                        child: Column(
                          children: [
                            // Sub-filter Date Bar (for Financial Year & Flexible Duration)
                            if (_period == 'Financial Year' ||
                                _period == 'Flexible Duration') ...[
                              _buildSubFilterDateBar(),
                              SizedBox(height: 6.h),
                            ],

                            // Horizontal Column Filters Bar (Table Header Bar)
                            _buildColumnFiltersBar(),

                            SizedBox(height: 6.h),

                            // Shared Reusable ListFieldsHeader Widget
                            const ListFieldsHeader(
                              leftTitle: 'Fields',
                              rightTitle: 'Details',
                              margin: EdgeInsets.zero,
                            ),
                            SizedBox(height: 4.h),

                            // List of Transactions with Infinite Scroll / Lazy Loading
                            Expanded(
                              child: transactionsAsync.when(
                                data: (listData) {
                                  // Synchronize lazy loaded transactions
                                  if (_currentPage == 1) {
                                    _allTransactions.clear();
                                    _allTransactions.addAll(listData.data);
                                  } else {
                                    for (final item in listData.data) {
                                      final itemKey = item.transactionId ?? item.id;
                                      final exists = itemKey != null &&
                                          _allTransactions.any(
                                            (t) =>
                                                (t.transactionId ?? t.id) ==
                                                itemKey,
                                          );
                                      if (!exists) {
                                        _allTransactions.add(item);
                                      }
                                    }
                                  }
                                  _hasMorePages =
                                      listData.currentPage < listData.lastPage;
                                  _isLoadingMore = false;

                                  final displayList = _displayedTransactions;
                                  if (displayList.isEmpty) {
                                    if (_pendingNavigateLookup) {
                                      if (!_triedAlternateRevenueType) {
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                          if (!mounted ||
                                              !_pendingNavigateLookup ||
                                              _triedAlternateRevenueType) {
                                            return;
                                          }
                                          setState(() {
                                            _triedAlternateRevenueType = true;
                                            _revenueType =
                                                _revenueType == 'Expenses'
                                                    ? 'Credit'
                                                    : 'Expenses';
                                            _currentPage = 1;
                                            _allTransactions.clear();
                                            _hasMorePages = true;
                                            _isLoadingMore = false;
                                          });
                                        });
                                        return const UserListShimmer();
                                      } else {
                                        _pendingNavigateLookup = false;
                                      }
                                    }
                                    return RefreshIndicator(
                                      color: const Color(0xFF252E42),
                                      onRefresh: () async {
                                        _resetFiltersAndPage();
                                        return ref.refresh(
                                          transactionListProvider(
                                            queryParams,
                                          ).future,
                                        );
                                      },
                                      child: ListView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        children: [_buildEmptyState()],
                                      ),
                                    );
                                  }

                                  _pendingNavigateLookup = false;
                                  return RefreshIndicator(
                                    color: const Color(0xFF252E42),
                                    onRefresh: () async {
                                      _resetFiltersAndPage();
                                      return ref.refresh(
                                        transactionListProvider(
                                          queryParams,
                                        ).future,
                                      );
                                    },
                                    child: ListView.builder(
                                      controller: _scrollController,
                                      padding: EdgeInsets.only(
                                        bottom: 24.h,
                                        top: 4.h,
                                      ),
                                      itemCount:
                                          displayList.length +
                                          (_hasMorePages ? 1 : 0),
                                      itemBuilder: (ctx, i) {
                                        if (i == displayList.length) {
                                          return const CommonUserCardShimmer();
                                        }
                                        final transaction = displayList[i];
                                        return CommonTransactionCard(
                                          transaction: transaction,
                                          role: widget.role,
                                          period: _period,
                                          paymentType:
                                              _feeType == 'Platform Fee'
                                              ? 'Priority Bookings'
                                              : 'Slots Fee',
                                          onShowInvoice: () =>
                                              _showInvoiceDialog(transaction),
                                          onDownloadReceipt: () =>
                                              _downloadReceipt(transaction),
                                        );
                                      },
                                    ),
                                  );
                                },
                                loading: () {
                                  final displayList = _displayedTransactions;
                                  if (_currentPage > 1 &&
                                      displayList.isNotEmpty) {
                                    return ListView.builder(
                                      controller: _scrollController,
                                      padding: EdgeInsets.only(
                                        bottom: 24.h,
                                        top: 4.h,
                                      ),
                                      itemCount: displayList.length + 1,
                                      itemBuilder: (ctx, i) {
                                        if (i == displayList.length) {
                                          return const CommonUserCardShimmer();
                                        }
                                        return CommonTransactionCard(
                                          transaction: displayList[i],
                                          role: widget.role,
                                          period: _period,
                                          paymentType:
                                              _feeType == 'Platform Fee'
                                              ? 'Priority Bookings'
                                              : 'Slots Fee',
                                          onShowInvoice: () =>
                                              _showInvoiceDialog(
                                                displayList[i],
                                              ),
                                          onDownloadReceipt: () =>
                                              _downloadReceipt(displayList[i]),
                                        );
                                      },
                                    );
                                  }
                                  return const UserListShimmer();
                                },
                                error: (e, _) => Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.error_outline,
                                        size: 48.sp,
                                        color: Colors.red,
                                      ),
                                      SizedBox(height: 16.h),
                                      Text(
                                        e.toString(),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          fontSize: 13.sp,
                                        ),
                                      ),
                                      SizedBox(height: 16.h),
                                      ElevatedButton(
                                        onPressed: () {
                                          _resetFiltersAndPage();
                                          ref.invalidate(
                                            transactionListProvider(
                                              queryParams,
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF252E42,
                                          ),
                                          foregroundColor: Colors.white,
                                        ),
                                        child: Text(
                                          'Retry',
                                          style: TextStyle(
                                            fontFamily: 'Montserrat',
                                            fontSize: 12.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Period Chips ("All", "Financial Year", "Flexible Duration") ──
  Widget _buildPeriodSelection() {
    final List<String> periods = ['All', 'Financial Year', 'Flexible Duration'];
    final selectedIndex = periods.indexWhere(
      (p) => p.toLowerCase() == _period.toLowerCase(),
    );
    final activeIndex = selectedIndex != -1 ? selectedIndex : 0;

    return Container(
      margin: EdgeInsets.fromLTRB(10.w, 2.h, 10.w, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildPeriodTab('All', 0, activeIndex == 0),
              ),
              SizedBox(width: 6.w),
              Expanded(
                flex: 5,
                child: _buildPeriodTab('Financial Year', 1, activeIndex == 1),
              ),
              SizedBox(width: 6.w),
              Expanded(
                flex: 6,
                child: _buildPeriodTab(
                  'Flexible Duration',
                  2,
                  activeIndex == 2,
                ),
              ),
            ],
          ),
          _buildPeriodTabIndicator(activeIndex),
        ],
      ),
    );
  }

  Widget _buildPeriodTabIndicator(int selectedIndex) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 6.0.w;
        final totalGaps = gap * 2;
        final availableWidth = constraints.maxWidth - totalGaps;

        const flexes = [3, 5, 6];
        const totalFlex = 14;

        final tabWidths = [
          (availableWidth * flexes[0]) / totalFlex,
          (availableWidth * flexes[1]) / totalFlex,
          (availableWidth * flexes[2]) / totalFlex,
        ];

        final tabLefts = [
          0.0,
          tabWidths[0] + gap,
          tabWidths[0] + gap + tabWidths[1] + gap,
        ];

        final currentTabWidth = tabWidths[selectedIndex];
        final indicatorWidth = (currentTabWidth * 0.65).clamp(36.0.w, 70.0.w);
        final indicatorLeft =
            tabLefts[selectedIndex] + (currentTabWidth - indicatorWidth) / 2;

        return SizedBox(
          height: 7.h,
          width: double.infinity,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                left: indicatorLeft,
                bottom: 0,
                child: SizedBox(
                  width: indicatorWidth,
                  height: 7.h,
                  child: CustomPaint(
                    painter: PeriodTabNubPainter(
                      color: const Color(0xFF233246),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodTab(String text, int index, bool isSelected) {
    return InkWell(
      onTap: () {
        setState(() {
          if (index == 0) _period = 'ALL';
          if (index == 1) _period = 'Financial Year';
          if (index == 2) {
            _period = 'Flexible Duration';
            _flexibleStartDate ??= DateTime.now();
            _flexibleEndDate ??= DateTime.now();
          }
          _resetFiltersAndPage();
        });
      },
      borderRadius: BorderRadius.circular(22.r),
      child: Container(
        height: 28.h,
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF252E42) : Colors.white,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: const Color(0xFF252E42), width: 1.5.w),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF252E42).withValues(alpha: 0.25),
                    blurRadius: 6.r,
                    offset: Offset(0, 3.h),
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF1E293B),
                fontWeight: FontWeight.w700,
                fontSize: 10.sp,
                fontFamily: 'Montserrat',
              ),
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
  }

  // ── Sub Filter Date Bar (Financial Year & Flexible Duration) ─────
  Widget _buildSubFilterDateBar() {
    final boxDecoration = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6.r),
      border: Border.all(color: const Color(0xFFCFDCED), width: 1.0.w),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFFB0C4DE).withValues(alpha: 0.35),
          blurRadius: 4.r,
          spreadRadius: 0,
          offset: Offset(0, 2.h),
        ),
      ],
    );

    const inputBorderColor = Color(0xFF4A5568);

    if (_period == 'Financial Year') {
      return Row(
        children: [
          // Start Month Box
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
              decoration: boxDecoration,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Start Month',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2B364B),
                          fontFamily: 'Montserrat',
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Month Dropdown Container
                      Container(
                        width: 44.w,
                        height: 25.h,
                        padding: EdgeInsets.only(left: 3.w, right: 1.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(
                            color: inputBorderColor,
                            width: 1.w,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _financialYearStartMonth,
                            isExpanded: true,
                            isDense: true,
                            padding: EdgeInsets.zero,
                            iconSize: 12.sp,
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              size: 12.sp,
                              color: const Color(0xFF1F2937),
                            ),
                            selectedItemBuilder: (context) => _months
                                .map(
                                  (m) => Center(
                                    child: Text(
                                      m,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                )
                                .toList(),
                            items: _months
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      m,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _financialYearStartMonth = val;
                                  _updateFinancialYearEnd();
                                  _resetFiltersAndPage();
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      SizedBox(width: 2.w),

                      // Year Dropdown Container
                      Container(
                        width: 32.w,
                        height: 25.h,
                        padding: EdgeInsets.symmetric(horizontal: 1.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(
                            color: inputBorderColor,
                            width: 1.w,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _financialYearStartYearController.text,
                            isExpanded: true,
                            isDense: true,
                            padding: EdgeInsets.zero,
                            iconSize: 0,
                            icon: const SizedBox.shrink(),
                            selectedItemBuilder: (context) => _years
                                .map(
                                  (y) => Center(
                                    child: Text(
                                      y,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                )
                                .toList(),
                            items: _years
                                .map(
                                  (y) => DropdownMenuItem(
                                    value: y,
                                    child: Text(
                                      y,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _financialYearStartYearController.text = val;
                                  _updateFinancialYearEnd();
                                  _resetFiltersAndPage();
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SizedBox(width: 5.w),

          // End Month Box
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
              decoration: boxDecoration,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'End Month',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2B364B),
                          fontFamily: 'Montserrat',
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  SizedBox(width: 2.w),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Month Dropdown Container
                      Container(
                        width: 44.w,
                        height: 25.h,
                        padding: EdgeInsets.only(left: 3.w, right: 1.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(
                            color: inputBorderColor,
                            width: 1.w,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _financialYearEndMonth,
                            isExpanded: true,
                            isDense: true,
                            padding: EdgeInsets.zero,
                            iconSize: 12.sp,
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              size: 12.sp,
                              color: const Color(0xFF1F2937),
                            ),
                            selectedItemBuilder: (context) => _months
                                .map(
                                  (m) => Center(
                                    child: Text(
                                      m,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                )
                                .toList(),
                            items: _months
                                .map(
                                  (m) => DropdownMenuItem(
                                    value: m,
                                    child: Text(
                                      m,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _financialYearEndMonth = val;
                                  _resetFiltersAndPage();
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      SizedBox(width: 2.w),

                      // Year Dropdown Container
                      Container(
                        width: 32.w,
                        height: 25.h,
                        padding: EdgeInsets.symmetric(horizontal: 1.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4.r),
                          border: Border.all(
                            color: inputBorderColor,
                            width: 1.w,
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _financialYearEndYearController.text,
                            isExpanded: true,
                            isDense: true,
                            padding: EdgeInsets.zero,
                            iconSize: 0,
                            icon: const SizedBox.shrink(),
                            selectedItemBuilder: (context) => _years
                                .map(
                                  (y) => Center(
                                    child: Text(
                                      y,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                )
                                .toList(),
                            items: _years
                                .map(
                                  (y) => DropdownMenuItem(
                                    value: y,
                                    child: Text(
                                      y,
                                      style: TextStyle(
                                        fontSize: 10.sp,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF1F2937),
                                        fontFamily: 'Montserrat',
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() {
                                  _financialYearEndYearController.text = val;
                                  _resetFiltersAndPage();
                                });
                              }
                            },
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
      );
    } else if (_period == 'Flexible Duration') {
      final now = DateTime.now();
      final startDate = _flexibleStartDate ?? now;
      final endDate = _flexibleEndDate ?? now;

      // final startDateStr = AppDateUtils.formatGlobalDate(
      //   ref,
      //   startDate,
      // ).toUpperCase();
      // final endDateStr = AppDateUtils.formatGlobalDate(
      //   ref,
      //   endDate,
      // ).toUpperCase();
      final startDateStr = DateFormat('dd-MM-yyyy').format(startDate).toUpperCase();;

      final endDateStr = DateFormat('dd-MM-yyyy').format(endDate).toUpperCase();;

      return Row(
        children: [
          // Start Date Picker Box
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
              decoration: boxDecoration,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Start Date',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2B364B),
                          fontFamily: 'Montserrat',
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  SizedBox(width: 2.w),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: startDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xFF233246),
                              onPrimary: Colors.white,
                              onSurface: Color(0xFF1E293B),
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF233246),
                              ),
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setState(() {
                          _flexibleStartDate = picked;
                          if (_flexibleEndDate != null &&
                              picked.isAfter(_flexibleEndDate!)) {
                            _flexibleEndDate = picked;
                          }
                          _resetFiltersAndPage();
                        });
                      }
                    },
                    child: Container(
                      height: 25.h,
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                        border: Border.all(
                          color: inputBorderColor,
                          width: 1.0.w,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                startDateStr,
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                  color: const Color(0xFF1F2937),
                                  fontFamily: 'Montserrat',
                                ),
                                maxLines: 1,
                              ),
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 13.sp,
                            color: const Color(0xFF475569),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(width: 5.w),

          // End Date Picker Box
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 5.h),
              decoration: boxDecoration,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'End Date',
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF2B364B),
                          fontFamily: 'Montserrat',
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                  SizedBox(width: 2.w),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: endDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                        builder: (context, child) => Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: Color(0xFF233246),
                              onPrimary: Colors.white,
                              onSurface: Color(0xFF1E293B),
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF233246),
                              ),
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setState(() {
                          _flexibleEndDate = picked;
                          if (_flexibleStartDate != null &&
                              picked.isBefore(_flexibleStartDate!)) {
                            _flexibleStartDate = picked;
                          }
                          _resetFiltersAndPage();
                        });
                      }
                    },
                    child: Container(
                      height: 25.h,
                      padding: EdgeInsets.symmetric(
                        horizontal: 4.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4.r),
                        border: Border.all(
                          color: inputBorderColor,
                          width: 1.0.w,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                endDateStr,
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.2,
                                  color: const Color(0xFF1F2937),
                                  fontFamily: 'Montserrat',
                                ),
                                maxLines: 1,
                              ),
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 13.sp,
                            color: const Color(0xFF475569),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  // ── Level 1: Finance Type Segmented Bar (All | Settled | Outstanding) ──
  Widget _buildFinanceTypeBar() {
    final types = ['All', 'Settled', 'Outstanding'];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: SizedBox(
        height: 24.h,
        child: Row(
          children: types.asMap().entries.map((entry) {
            final idx = entry.key;
            final type = entry.value;
            final isSelected = _financeType.toLowerCase() == type.toLowerCase();

            // Corner radius based on position (All = top-left 5, bottom-left 5)
            final borderRadius = idx == 0
                ? BorderRadius.only(
                    topLeft: Radius.circular(5.r),
                    bottomLeft: Radius.circular(5.r),
                  )
                : idx == types.length - 1
                ? BorderRadius.only(
                    topRight: Radius.circular(5.r),
                    bottomRight: Radius.circular(5.r),
                  )
                : BorderRadius.zero;

            // Gradient for selected, or user-specified gradient for unselected
            final Decoration decoration = isSelected
                ? BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: borderRadius,
                  )
                : BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Color(0x8083A4D4), // rgba(131, 164, 212, 0.5)
                        Color(0x80B6FBFF), // rgba(182, 251, 255, 0.5)
                      ],
                    ),
                    borderRadius: borderRadius,
                  );

            return Expanded(
              child: InkWell(
                onTap: () {
                  setState(() {
                    _financeType = type;
                    _resetFiltersAndPage();
                  });
                },
                borderRadius: borderRadius,
                child: Container(
                  height: 24.h,
                  alignment: Alignment.center,
                  decoration: decoration,
                  child: Text(
                    type,
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w700,
                      fontSize: 10.sp,
                      height: 1.0,
                      color: isSelected
                          ? Colors.white
                          : const Color(0xFF22284F),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Level 2: Revenue Type Pills (Credit | Expenses) ──
  Widget _buildRevenueTypeBar() {
    final isCredit = _revenueType.toLowerCase() == 'credit';
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      child: Row(
        children: [
          // Credit Pill with Nub
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    _revenueType = 'Credit';
                    _resetFiltersAndPage();
                  });
                },
                borderRadius: BorderRadius.circular(22.r),
                child: Container(
                  width: 115.w,
                  height: 28.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isCredit ? const Color(0xFF253347) : Colors.white,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(
                      color: const Color(0xFF253347),
                      width: 1.5.w,
                    ),
                    boxShadow: isCredit
                        ? [
                            BoxShadow(
                              color: const Color(
                                0xFF253347,
                              ).withValues(alpha: 0.25),
                              blurRadius: 6.r,
                              offset: Offset(0, 2.h),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    'Credit',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5.sp,
                      color: isCredit ? Colors.white : const Color(0xFF253347),
                    ),
                  ),
                ),
              ),
              if (isCredit)
                SizedBox(
                  width: 55.w,
                  height: 5.h,
                  child: CustomPaint(
                    painter: PeriodTabNubPainter(
                      color: const Color(0xFF253347),
                    ),
                  ),
                )
              else
                SizedBox(height: 5.h),
            ],
          ),
          SizedBox(width: 12.w),

          // Expenses Pill with Nub
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () {
                  setState(() {
                    _revenueType = 'Expenses';
                    _resetFiltersAndPage();
                  });
                },
                borderRadius: BorderRadius.circular(22.r),
                child: Container(
                  width: 115.w,
                  height: 28.h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: !isCredit ? const Color(0xFF253347) : Colors.white,
                    borderRadius: BorderRadius.circular(22.r),
                    border: Border.all(
                      color: const Color(0xFF253347),
                      width: 1.5.w,
                    ),
                    boxShadow: !isCredit
                        ? [
                            BoxShadow(
                              color: const Color(
                                0xFF253347,
                              ).withValues(alpha: 0.25),
                              blurRadius: 6.r,
                              offset: Offset(0, 2.h),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    'Expenses',
                    style: TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5.sp,
                      color: !isCredit ? Colors.white : const Color(0xFF253347),
                    ),
                  ),
                ),
              ),
              if (!isCredit)
                SizedBox(
                  width: 55.w,
                  height: 5.h,
                  child: CustomPaint(
                    painter: PeriodTabNubPainter(
                      color: const Color(0xFF253347),
                    ),
                  ),
                )
              else
                SizedBox(height: 5.h),
            ],
          ),
        ],
      ),
    );
  }

  // ── Level 3: Fee Type Tabs (Platform Fee | Bookings) via shared TabSelector ──
  Widget _buildFeeTypeTabs() {
    return TabSelector(
      items: const ['Platform Fee', 'Bookings'],
      selectedItem: _feeType,
      onChanged: (tab) {
        setState(() {
          _feeType = tab;
          final idx = tab == 'Bookings' ? 1 : 0;
          if (_tableTabs.index != idx) _tableTabs.animateTo(idx);
          _resetFiltersAndPage();
        });
      },
      minTabs: 2,
      activeBgColor: const Color(0xFFEAF1F8),
      inactiveBottomBgColor: const Color(0xFF9FBFD8),
    );
  }


  // arrow button for scrolling the column filters bar
  Widget _buildScrollArrowButton({
    required bool isRight,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                'Filter',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 16,
              height: 33,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                isRight
                    ? Icons.chevron_right_rounded
                    : Icons.chevron_left_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Column Filters Header Bar (Transaction Id, Amount, Method, Status, Date) ──
  Widget _buildColumnFiltersBar() {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: const Color(0xFF233246),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_canScrollLeft)
            Padding(
              padding: const EdgeInsets.only(right: 3),
              child: _buildScrollArrowButton(
                isRight: false,
                onTap: () => _scrollFilter(false),
              ),
            ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                _onFilterScroll();
                return false;
              },
              child: SingleChildScrollView(
                controller: _filterScrollController,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                  // 1. Transaction Id
                  _buildTableFilterColumn(
                    title: 'Transaction Id',
                    child: _buildSmallSearchInput(
                      controller: _transactionIdController,
                      hint: 'search',
                      onChanged: (v) {
                        if (_debounce?.isActive ?? false) _debounce!.cancel();
                        _debounce = Timer(const Duration(milliseconds: 500), () {
                          _resetFiltersAndPage();
                        });
                      },
                      onSubmitted: (v) {
                        if (_debounce?.isActive ?? false) _debounce!.cancel();
                        _resetFiltersAndPage();
                      },
                    ),
                  ),
                  _buildColumnDivider(),

                  // 2. Amount
                  _buildTableFilterColumn(
                    title: 'Amount',
                    child: _buildSmallSearchInput(
                      controller: _amountController,
                      hint: 'search',
                      keyboardType: TextInputType.number,
                      onChanged: (v) {
                        if (_debounce?.isActive ?? false) _debounce!.cancel();
                        _debounce = Timer(const Duration(milliseconds: 500), () {
                          _resetFiltersAndPage();
                        });
                      },
                      onSubmitted: (v) {
                        if (_debounce?.isActive ?? false) _debounce!.cancel();
                        _resetFiltersAndPage();
                      },
                    ),
                  ),
                  _buildColumnDivider(),

                  // 3. Payment Method
                  _buildTableFilterColumn(
                    title: 'Payment Method',
                    child: _buildSmallDropdownInput(
                      width: 95.w,
                      value: _selectedPaymentMethod,
                      items: const [
                        'Select',
                        'Stripe',
                        'PayPal',
                        'Bank Transfer',
                        // 'Card',
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _selectedPaymentMethod = v;
                            _resetFiltersAndPage();
                          });
                        }
                      },
                    ),
                  ),
                  _buildColumnDivider(),

                  // 4. Status
                  _buildTableFilterColumn(
                    title: 'Status',
                    child: _buildSmallDropdownInput(
                      value: _selectedPaymentStatus,
                      items: const [
                        'Select',
                        'Paid',
                        'Pending',
                        'Failed',
                        'Refunded',
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          setState(() {
                            _selectedPaymentStatus = v;
                            _resetFiltersAndPage();
                          });
                        }
                      },
                    ),
                  ),
                  _buildColumnDivider(),

                  // 5. Payment Date
                  _buildTableFilterColumn(
                    title: 'Payment Date',
                    showFilterIcon: false,
                    child: InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _paymentDate ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          builder: (context, child) => Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFF233246),
                                onPrimary: Colors.white,
                                onSurface: Color(0xFF1E293B),
                              ),
                              textButtonTheme: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF233246),
                                ),
                              ),
                            ),
                            child: child!,
                          ),
                        );
                        if (picked != null) {
                          setState(() {
                            _paymentDate = picked;
                            _resetFiltersAndPage();
                          });
                        }
                      },
                      child: Container(
                        height: 23.h,
                        padding: EdgeInsets.symmetric(horizontal: 6.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _paymentDate != null
                                  ? AppDateUtils.formatGlobalDate(
                                      ref,
                                      _paymentDate!,
                                    )
                                  : 'Select Date',
                              style: TextStyle(
                                fontFamily: 'Montserrat',
                                fontSize: 9.sp,
                                color: _paymentDate != null
                                    ? const Color(0xFF253347)
                                    : const Color(0xFF94A3B8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(width: 4.w),
                            if (_paymentDate != null) ...[
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _paymentDate = null;
                                    _resetFiltersAndPage();
                                  });
                                },
                                child: Padding(
                                  padding: EdgeInsets.only(right: 3.w),
                                  child: Icon(
                                    Icons.close,
                                    size: 11.sp,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                            Icon(
                              Icons.calendar_month,
                              size: 13.sp,
                              color: const Color(0xFF475569),
                            ),
                          ],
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
          if (_canScrollRight)
            Padding(
              padding: const EdgeInsets.only(left: 3),
              child: _buildScrollArrowButton(
                isRight: true,
                onTap: () => _scrollFilter(true),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildColumnDivider() {
    return Container(width: 1.w, color: Colors.white.withValues(alpha: 0.2));
  }

  Widget _buildTableFilterColumn({
    required String title,
    required Widget child,
    bool showFilterIcon = true,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 3.h),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              child,
              if (showFilterIcon) ...[
                SizedBox(width: 4.w),
                Icon(Icons.filter_list, size: 15.sp, color: Colors.white),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallSearchInput({
    required TextEditingController controller,
    required String hint,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    return Container(
      width: 85.w,
      height: 23.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3.r),
      ),
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Row(
        children: [
          Icon(Icons.search, size: 12.sp, color: const Color(0xFF94A3B8)),
          SizedBox(width: 2.w),
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 9.sp,
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 2.h),
                hintText: hint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                hintStyle: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 9.sp,
                  color: const Color(0xFF94A3B8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallDropdownInput({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    double? width,
  }) {
    return Container(
      width: width ?? 85.w,
      height: 23.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(3.r),
      ),
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(value) ? value : items.first,
          isDense: true,
          isExpanded: true,
          icon: Icon(
            Icons.arrow_drop_down,
            size: 14.sp,
            color: const Color(0xFF475569),
          ),
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 9.sp,
            color: const Color(0xFF0F172A),
            fontWeight: FontWeight.w500,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(fontSize: 9.sp, fontFamily: 'Montserrat'),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // ── Drawer ───────────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      elevation: 0,
      child: SafeArea(
        child: RoleSidebar(
          role: widget.role,
          selectedIndex: 1,
          edgeToEdge: true,
          onSelectIndex: (i) =>
              RoleNavigationManager.navigateToScreen(context, widget.role, i),
          onProfileTap: () =>
              RoleNavigationManager.navigateToProfile(context, widget.role),
          onSignOut: () => AuthUtils.handleLogoutFromContext(context),
        ),
      ),
    );
  }

  // ── Empty State ──────────────────────────────────────────────────
  Widget _buildEmptyState() => Padding(
    padding: EdgeInsets.only(top: 80.h),
    child: Center(
      child: Column(
        children: [
          Icon(
            Icons.swap_horiz,
            size: 72.sp,
            color: const Color(0xFF252E42).withValues(alpha: 0.35),
          ),
          SizedBox(height: 16.h),
          Text(
            'No transactions found',
            style: TextStyle(
              fontSize: 18.sp,
              color: const Color(0xFF374151),
              fontWeight: FontWeight.w600,
              fontFamily: 'Montserrat',
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              fontSize: 13.sp,
              color: const Color(0xFF9CA3AF),
              fontFamily: 'Poppins',
            ),
          ),
        ],
      ),
    ),
  );
}

class PeriodTabNubPainter extends CustomPainter {
  final Color color;
  PeriodTabNubPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    const double concaveRadius = 10;

    path.moveTo(0, 0);
    path.quadraticBezierTo(concaveRadius, size.height / 2, 0, size.height);
    path.lineTo(size.width, size.height);
    path.quadraticBezierTo(
      size.width - concaveRadius,
      size.height / 2,
      size.width,
      0,
    );
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
