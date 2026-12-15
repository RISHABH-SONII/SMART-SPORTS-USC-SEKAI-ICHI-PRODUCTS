import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/config/api_config.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/role_specific/for_all/users/providers/common_users_provider.dart';
import 'package:smart_sports/role_specific/for_all/users/widgets/common_user_card_shimmer.dart';

class CommonBankFinancialsTab extends ConsumerStatefulWidget {
  final int? userId;
  final UserRole role;

  const CommonBankFinancialsTab({
    super.key,
    required this.userId,
    required this.role,
  });

  @override
  ConsumerState<CommonBankFinancialsTab> createState() =>
      _CommonBankFinancialsTabState();
}

class _CommonBankFinancialsTabState
    extends ConsumerState<CommonBankFinancialsTab> {
  final _accountNameController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _branchNameController = TextEditingController();
  final _accountTypeController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _swiftCodeController = TextEditingController();
  final _ifscCodeController = TextEditingController();
  final _paypalIdController = TextEditingController();
  final _paypalUrlController = TextEditingController();
  final _stripeIdController = TextEditingController();
  final _zelleIdController = TextEditingController();
  final _stripeSecretKeyController = TextEditingController();
  final _bankPassbookController = TextEditingController();

  @override
  void dispose() {
    _accountNameController.dispose();
    _bankNameController.dispose();
    _branchNameController.dispose();
    _accountTypeController.dispose();
    _accountNumberController.dispose();
    _swiftCodeController.dispose();
    _ifscCodeController.dispose();
    _paypalIdController.dispose();
    _paypalUrlController.dispose();
    _stripeIdController.dispose();
    _zelleIdController.dispose();
    _stripeSecretKeyController.dispose();
    _bankPassbookController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _extractBankDataMap(Map<String, dynamic>? payload) {
    if (payload == null || payload.isEmpty) return <String, dynamic>{};
    dynamic raw = payload['data'] ?? payload;
    if (raw is Map && raw.containsKey('data') && raw['data'] is Map) {
      raw = raw['data'];
    }
    if (raw is Map &&
        raw.containsKey('bank_details') &&
        raw['bank_details'] is Map) {
      raw = raw['bank_details'];
    }
    return raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  }

  void _prefillData(Map<String, dynamic>? payload) {
    final data = _extractBankDataMap(payload);
    if (data.isEmpty) return;

    String getVal(List<String> keys) {
      for (final k in keys) {
        if (data.containsKey(k) &&
            data[k] != null &&
            data[k].toString().trim().isNotEmpty) {
          return data[k].toString().trim();
        }
      }
      return '';
    }

    final accName = getVal([
      'account_name',
      'account_holder_name',
      'bank_account_name',
      'holder_name',
      'name',
    ]);
    if (accName.isNotEmpty) _accountNameController.text = accName;

    final bankName = getVal(['bank_name', 'bank', 'bank_title']);
    if (bankName.isNotEmpty) _bankNameController.text = bankName;

    final branchName = getVal(['branch_name', 'branch', 'branch_title']);
    if (branchName.isNotEmpty) _branchNameController.text = branchName;

    final accType = getVal(['account_type', 'type']);
    if (accType.isNotEmpty) _accountTypeController.text = accType;

    final accNum = getVal([
      'account_number',
      'account_no',
      'acc_no',
      'account_num',
    ]);
    if (accNum.isNotEmpty) _accountNumberController.text = accNum;

    final swift = getVal(['swift_code', 'swift', 'swift_no']);
    if (swift.isNotEmpty) _swiftCodeController.text = swift;

    final ifsc = getVal(['ifsc_code', 'ifsc', 'ifsc_no']);
    if (ifsc.isNotEmpty) _ifscCodeController.text = ifsc;

    final paypalId = getVal(['paypal_id', 'paypal_email', 'paypal']);
    if (paypalId.isNotEmpty) _paypalIdController.text = paypalId;

    final paypalUrl = getVal(['paypal_url', 'paypal_link', 'paypal_me']);
    if (paypalUrl.isNotEmpty) _paypalUrlController.text = paypalUrl;

    final stripeId = getVal([
      'stripe_id',
      'stripe_acc_id',
      'stripe_account_id',
    ]);
    if (stripeId.isNotEmpty) _stripeIdController.text = stripeId;

    final zelleId = getVal(['zelle_id']);
    if (zelleId.isNotEmpty) _zelleIdController.text = zelleId;

    final stripeSecret = getVal([
      'stripe_secret_key',
      'stripe_secret',
      'secret_key',
    ]);
    if (stripeSecret.isNotEmpty) _stripeSecretKeyController.text = stripeSecret;

    final passbookUrl = getVal(['bank_passbook_url']);
    final passbook = passbookUrl.isNotEmpty
        ? passbookUrl
        : getVal([
            'bank_passbook',
            'passbook',
            'passbook_image',
          ]);
    if (passbook.isNotEmpty) _bankPassbookController.text = passbook;
  }

  Widget _buildInfoCard(
    String label,
    String value, {
    Color? backgroundColor,
    Gradient? gradient,
    bool isRequired = false,
  }) {
    final displayValue = value.isNotEmpty ? value : 'XXXXXXXXX';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? const Color(0xFFE6EFF7)) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.20),
            blurRadius: 4,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RichText(
            text: TextSpan(
              text: label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black,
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
          const SizedBox(height: 2),
          Text(
            displayValue,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF2D3748),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankPassbookCard() {
    final passbookUrl = _bankPassbookController.text.trim();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 18),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white, width: 1),
            gradient: AppTheme.userCardGradient,
            boxShadow: [
              AppTheme.userCardShadow,
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Text(
                  '(The File Size Must Be Less Than 10 MB Only)',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E2B37),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Preview',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E2B37),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF1E2B37),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _buildPassbookImage(passbookUrl),
                ),
              ),
              const SizedBox(height: 12),
              _buildInfoCard(
                'PayPal Id',
                _paypalIdController.text.isNotEmpty
                    ? _paypalIdController.text
                    : 'Service@Paypal.Com',
                backgroundColor: const Color(0xFFD5E5F4),
              ),
              const SizedBox(height: 8),
              _buildInfoCard(
                'PayPal URL',
                _paypalUrlController.text.isNotEmpty
                    ? _paypalUrlController.text
                    : 'XXXXXXXX',
                backgroundColor: const Color(0xFFD0E2F3),
              ),
              if (_zelleIdController.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildInfoCard(
                  'Zelle Id',
                  _zelleIdController.text,
                  backgroundColor: const Color(0xFFCBDFF1),
                ),
              ],
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1E2B37),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Text(
              'Bank Passbook',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPassbookImage(String url) {
    if (url.isNotEmpty) {
      final cleanBase = ApiConfig.baseUrl.endsWith('/')
          ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
          : ApiConfig.baseUrl;

      String fullUrl;
      if (url.startsWith('http://') || url.startsWith('https://')) {
        fullUrl = url;
      } else if (url.startsWith('/')) {
        fullUrl = '$cleanBase$url';
      } else if (url.startsWith('storage/') || url.startsWith('uploads/')) {
        fullUrl = '$cleanBase/$url';
      } else {
        fullUrl = '$cleanBase/storage/$url';
      }

      return Image.network(
        fullUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          if (!url.startsWith('http://') &&
              !url.startsWith('https://') &&
              !url.contains('/')) {
            final fallbackUrl = '$cleanBase/storage/uploads/$url';
            return Image.network(
              fallbackUrl,
              fit: BoxFit.contain,
              errorBuilder: (c, e, s) => _buildFallbackPassbookPreview(),
            );
          }
          return _buildFallbackPassbookPreview();
        },
      );
    }
    return _buildFallbackPassbookPreview();
  }

  Widget _buildFallbackPassbookPreview() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 6),
            Text(
              'No Passbook Available',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasData(Map<String, dynamic>? payload) {
    final data = _extractBankDataMap(payload);
    if (data.isEmpty) return false;
    return data.values.any((v) => v != null && v.toString().trim().isNotEmpty);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Record Not Found',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No bank details found for this user.',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userId == null) {
      return const Center(
        child: Text("Bank Details can only be viewed for existing users."),
      );
    }

    final asyncData = ref.watch(commonUserBankDetailsProvider(widget.userId!));

    return asyncData.when(
      data: (payload) {
        if (!_hasData(payload)) {
          return _buildEmptyState();
        }
        _prefillData(payload);
        return _buildTabContent(context);
      },
      loading: () => const BankFinancialsTabShimmer(),
      error: (e, st) {
        final errStr = e.toString().toLowerCase();
        final isNotFound =
            (e is ApiException &&
                (e.statusCode == 404 ||
                    e.message.toLowerCase().contains('not found') ||
                    e.message.contains('404'))) ||
            errStr.contains('not found') ||
            errStr.contains('404');

        if (isNotFound) {
          return _buildEmptyState();
        }
        return Center(child: Text('Error loading data: $e'));
      },
    );
  }

  Widget _buildTabContent(BuildContext context) {
    final bankDetailsContent = Column(
      children: [
        _buildInfoCard(
          'Account Name',
          _accountNameController.text.isNotEmpty
              ? _accountNameController.text
              : 'Bank Account Name',
          backgroundColor: const Color(0xFFF2F7FC),
          isRequired: true,
        ),
        const SizedBox(height: 8),
        _buildInfoCard(
          'Bank Name',
          _bankNameController.text.isNotEmpty
              ? _bankNameController.text
              : 'Bank Name',
          backgroundColor: const Color(0xFFEEF5FB),
          isRequired: true,
        ),
        const SizedBox(height: 8),
        _buildInfoCard(
          'Branch Name',
          _branchNameController.text.isNotEmpty
              ? _branchNameController.text
              : 'Bank Branch',
          backgroundColor: const Color(0xFFE9F2FA),
          isRequired: true,
        ),
        const SizedBox(height: 8),
        _buildInfoCard(
          'Account Type',
          _accountTypeController.text.isNotEmpty
              ? _accountTypeController.text
              : 'Saving',
          backgroundColor: const Color(0xFFE4EFF8),
          isRequired: true,
        ),
        const SizedBox(height: 8),
        _buildInfoCard(
          'Account Number',
          _accountNumberController.text.isNotEmpty
              ? _accountNumberController.text
              : 'Xxxxxxxxxxxxxx',
          backgroundColor: const Color(0xFFDFECF7),
          isRequired: true,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                'Swift Code',
                _swiftCodeController.text.isNotEmpty
                    ? _swiftCodeController.text
                    : 'XXXXXXXXX',
                backgroundColor: const Color(0xFFDAE8F5),
                isRequired: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                'IFSC Code',
                _ifscCodeController.text.isNotEmpty
                    ? _ifscCodeController.text
                    : 'XXXXXXXXX',
                backgroundColor: const Color(0xFFDAE8F5),
                isRequired: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildInfoCard(
                'Stripe ID',
                _stripeIdController.text.isNotEmpty
                    ? _stripeIdController.text
                    : 'XXXXXXXXX',
                backgroundColor: const Color(0xFFD5E5F4),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoCard(
                'Stripe Secret Key',
                _stripeSecretKeyController.text.isNotEmpty
                    ? _stripeSecretKeyController.text
                    : 'XXXXXXXXX',
                backgroundColor: const Color(0xFFD5E5F4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildBankPassbookCard(),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(10.0, 8.0, 10.0, 16.0),
      child: bankDetailsContent,
    );
  }
}
