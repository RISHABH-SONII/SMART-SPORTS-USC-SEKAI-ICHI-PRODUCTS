import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';
import 'package:smart_sports/role_specific/common/widgets/common_general_settings_cards.dart';
import 'package:smart_sports/role_specific/common/widgets/common_finance_settings_cards.dart';
// import 'package:smart_sports/role_specific/common/widgets/common_slack_settings_cards.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/payment_settings_service.dart';

class CorporateSettingsPage extends ConsumerStatefulWidget {
  const CorporateSettingsPage({super.key});

  @override
  ConsumerState<CorporateSettingsPage> createState() => _CorporateSettingsPageState();
}

class _CorporateSettingsPageState extends ConsumerState<CorporateSettingsPage>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late TabController _tabController;

  // General Settings
  final TextEditingController _consumptionTaxController =
      TextEditingController();
  final TextEditingController _taxRegistrationController =
      TextEditingController();
  String _selectedCurrency = 'USD';
  bool _feedbackPublish = false; // false = UNPUBLISH, true = PUBLISH
  bool _isSettingsInitialized = false;
  String _selectedSidebarColor = 'gradient'; // 'gradient', '#232534', '#414384'

  // Utilization Settings
  Color _bgColor1 = const Color(0xFFEA4335); // Red < 50%
  Color _textColor1 = const Color(0xFFEA4335);

  Color _bgColor2 = const Color(0xFFFFEB3B); // Yellow 50% To 75%
  Color _textColor2 = const Color(0xFFFFEB3B);

  Color _bgColor3 = const Color(0xFF34A853); // Green > 75%
  Color _textColor3 = const Color(0xFF34A853);

  // Finance & Audit Settings
  String _startMonth = 'January';
  String _endMonth = 'December';

  // Slack Integration Settings (Commented out)
  // final List<Map<String, dynamic>> _slackWebhooks = [
  //   {
  //     'url': 'https://hooks.slack.com/services/T00000000/B00000000/XXXXXXXXXXXXXXXXXXXXXXXX',
  //     'modules': [
  //       {
  //         'name': 'SMART PLANNER 1',
  //         'channel': 'SMART PLANNER 1',
  //         'enabled': true,
  //       },
  //       {
  //         'name': 'SMART PLANNER 1',
  //         'channel': 'SMART PLANNER 1',
  //         'enabled': false,
  //       },
  //     ],
  //   },
  // ];

  final List<String> _currencies = ['USD', 'EUR', 'GBP', 'JPY', 'CAD'];
  final List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  String _getTabTitle(int index) {
    switch (index) {
      case 0:
        return 'GENERAL SETTING';
      case 1:
        return 'FINANCE & AUDIT';
      // case 2:
      //   return 'SLACK INTEGRATION';
      default:
        return 'GENERAL SETTING';
    }
  }

  void _applySiteSettings(SiteSettingData settings) {
    if (settings.japanConsumptionTax != null) {
      _consumptionTaxController.text = settings.japanConsumptionTax!;
    }
    if (settings.japanTaxRegistrationNumber != null) {
      _taxRegistrationController.text = settings.japanTaxRegistrationNumber!;
    }
    if (settings.applicableCurrency != null &&
        settings.applicableCurrency!.isNotEmpty) {
      if (!_currencies.contains(settings.applicableCurrency)) {
        _currencies.add(settings.applicableCurrency!);
      }
      _selectedCurrency = settings.applicableCurrency!;
    }
    if (settings.isFeedbackReview != null) {
      _feedbackPublish = settings.isFeedbackReview == 1;
    }

    // Financial Year months
    if (settings.financialYearStart != null) {
      final startNum = int.tryParse(settings.financialYearStart!) ?? -1;
      if (startNum >= 1 && startNum <= 12) {
        _startMonth = _months[startNum - 1];
      }
    }
    if (settings.financialYearEnd != null) {
      final endNum = int.tryParse(settings.financialYearEnd!) ?? -1;
      if (endNum >= 1 && endNum <= 12) {
        _endMonth = _months[endNum - 1];
      }
    }
    _isSettingsInitialized = true;
  }

  @override
  void initState() {
    super.initState();
    // _tabController = TabController(length: 3, vsync: this);
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });

    final initialSettings = ref.read(paymentSettingsServiceProvider).value;
    if (initialSettings != null) {
      _applySiteSettings(initialSettings);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _consumptionTaxController.dispose();
    _taxRegistrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SiteSettingData?>>(
      paymentSettingsServiceProvider,
      (prev, next) {
        final settings = next.value;
        if (settings != null && !_isSettingsInitialized) {
          setState(() {
            _applySiteSettings(settings);
          });
        }
      },
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.pageBackground,
      drawer: Drawer(
        elevation: 0,
        child: SafeArea(
          child: RoleSidebar(
            role: UserRole.corporate,
            selectedIndex: 10, // Settings is index 10
            edgeToEdge: true,
            onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
              context,
              UserRole.corporate,
              i,
            ),
            onProfileTap: () => RoleNavigationManager.navigateToProfile(
              context,
              UserRole.corporate,
            ),
            onSignOut: () => AuthUtils.handleLogout(context, ref),
          ),
        ),
      ),
      appBar: CustomAppBar(
        title: _getTabTitle(_tabController.index),
        role: UserRole.corporate,
        actionText: 'Save',
        actionWidth: 45.w,
        actionHeight: 30.h,
        actionGradient: AppTheme.darkNavyGradient,
        onActionTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Settings saved successfully!',
                style: GoogleFonts.montserrat(),
              ),
              backgroundColor: Colors.green,
            ),
          );
        },
        onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 768) {
              // Mobile layout - TabBarView
              const tabNames = [
                'General',
                'Finance & Audit',
                // 'Slack Integration',
              ];
              final currentTab =
                  tabNames[_tabController.index.clamp(0, tabNames.length - 1)];
              return Column(
                children: [
                  Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                    child: TabSelector(
                      minTabs: tabNames.length,
                      items: tabNames,
                      selectedItem: currentTab,
                      onChanged: (selected) {
                        final idx = tabNames.indexOf(selected);
                        if (idx != -1) {
                          _tabController.animateTo(idx);
                          setState(() {});
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGeneralTab(),
                        _buildFinanceAuditTab(),
                        // _buildSlackIntegrationTab(),
                      ],
                    ),
                  ),
                ],
              );
            } else {
              // Desktop layout - Side by side
              return Row(
                children: [
                  // Sidebar
                  Container(
                    width: 200,
                    color: Colors.grey[200],
                    child: Column(
                      children: [
                        const SizedBox(height: 20),
                        _buildSidebarItem('General', 0, Icons.settings),
                        _buildSidebarItem(
                          'Finance & Audit',
                          1,
                          Icons.account_balance,
                        ),
                        // _buildSidebarItem(
                        //   'Slack Integration',
                        //   2,
                        //   Icons.integration_instructions,
                        // ),
                      ],
                    ),
                  ),
                  // Main content
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildGeneralTab(),
                        _buildFinanceAuditTab(),
                        // _buildSlackIntegrationTab(),
                      ],
                    ),
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildSidebarItem(String title, int index, IconData icon) {
    final isSelected = _tabController.index == index;
    return InkWell(
      onTap: () {
        setState(() {
          _tabController.animateTo(index);
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue[100] : Colors.transparent,
          border: isSelected
              ? const Border(left: BorderSide(color: Colors.blue, width: 3))
              : null,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue[700] : Colors.grey[600],
              size: 20,
            ),
            const SizedBox(width: 12),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.blue[700] : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneralTab() {
    return RefreshIndicator(
      onRefresh: () async {
        final refreshed = await ref
            .read(paymentSettingsServiceProvider.notifier)
            .refreshSettings();
        if (refreshed != null && mounted) {
          setState(() {
            _applySiteSettings(refreshed);
          });
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        child: Center(
          child: CommonGeneralSettingsTabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonGeneralParametersCard(
                  consumptionTaxController: _consumptionTaxController,
                  taxRegistrationController: _taxRegistrationController,
                  selectedCurrency: _selectedCurrency,
                  currencies: _currencies,
                  onCurrencyChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedCurrency = value;
                      });
                    }
                  },
                  feedbackPublish: _feedbackPublish,
                  onFeedbackPublishChanged: (val) {
                    setState(() {
                      _feedbackPublish = val;
                    });
                  },
                ),
                SizedBox(height: 10.h),
                CommonRoleUtilizationCard(
                  title: 'Corporate Utilization',
                  bgColor1: _bgColor1,
                  textColor1: _textColor1,
                  onBg1Changed: (c) => setState(() => _bgColor1 = c),
                  onText1Changed: (c) => setState(() => _textColor1 = c),
                  bgColor2: _bgColor2,
                  textColor2: _textColor2,
                  onBg2Changed: (c) => setState(() => _bgColor2 = c),
                  onText2Changed: (c) => setState(() => _textColor2 = c),
                  bgColor3: _bgColor3,
                  textColor3: _textColor3,
                  onBg3Changed: (c) => setState(() => _bgColor3 = c),
                  onText3Changed: (c) => setState(() => _textColor3 = c),
                ),
                SizedBox(height: 10.h),
                _buildSidebarColorSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarColorSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF232534), // Dark gray background
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with circular color swatch
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [const Color(0xFF232534), const Color(0xFF414384)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Sidebar Color/Corporate',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Color options
          Padding(
            padding: const EdgeInsets.only(left: 32),
            child: Column(
              children: [
                // Linear Gradient option
                _buildColorOption(
                  'Linear Gradient',
                  'gradient',
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF232534),
                          const Color(0xFF414384),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // #232534 option
                _buildColorOption(
                  '#232534',
                  '#232534',
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: const Color(0xFF232534),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // #414384 option
                _buildColorOption(
                  '#414384',
                  '#414384',
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: const Color(0xFF414384),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorOption(String label, String value, Widget colorSwatch) {
    final isSelected = _selectedSidebarColor == value;
    // Linear Gradient shows in lighter gray, hex codes in white
    final textColor = label == 'Linear Gradient'
        ? Colors.grey[400]
        : Colors.white;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedSidebarColor = value;
        });
      },
      child: Row(
        children: [
          colorSwatch,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
          if (isSelected)
            const Icon(Icons.check, color: Colors.white, size: 18),
        ],
      ),
    );
  }

  Widget _buildFinanceAuditTab() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommonFinanceAuditCard(
            startMonth: _startMonth,
            endMonth: _endMonth,
            months: _months,
            onStartMonthChanged: (value) {
              if (value != null) {
                setState(() => _startMonth = value);
              }
            },
            onEndMonthChanged: (value) {
              if (value != null) {
                setState(() => _endMonth = value);
              }
            },
            onAddPaymentMethodTap: () {
              // Add Payment Method action
            },
          ),
        ],
      ),
    );
  }

  /*
  Widget _buildSlackIntegrationTab() {
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
      child: CommonSlackIntegrationCard(
        webhooks: _slackWebhooks,
        onAddWebhookTap: () {
          _showAddSlackWebhookDialog();
        },
        onAddModuleTap: (webhookIndex) {
          _showAddModuleDialog(webhookIndex);
        },
        onDeleteWebhookTap: (webhookIndex) {
          setState(() {
            _slackWebhooks.removeAt(webhookIndex);
          });
        },
        onDeleteModuleTap: (webhookIndex, moduleIndex) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'].removeAt(moduleIndex);
          });
        },
        onToggleModule: (webhookIndex, moduleIndex, enabled) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'][moduleIndex]['enabled'] =
                enabled;
          });
        },
        onUrlChanged: (webhookIndex, newUrl) {
          _slackWebhooks[webhookIndex]['url'] = newUrl;
        },
        onModuleNameChanged: (webhookIndex, moduleIndex, newName) {
          _slackWebhooks[webhookIndex]['modules'][moduleIndex]['name'] = newName;
        },
        onSlackChannelChanged: (webhookIndex, moduleIndex, newChannel) {
          _slackWebhooks[webhookIndex]['modules'][moduleIndex]['channel'] =
              newChannel;
        },
      ),
    );
  }

  void _showAddSlackWebhookDialog() {
    showDialog(
      context: context,
      builder: (context) => CommonAddSlackWebhookDialog(
        onAdd: (url, moduleName, channel) {
          setState(() {
            _slackWebhooks.add({
              'url': url,
              'modules': [
                {
                  'name': moduleName,
                  'channel': channel,
                  'enabled': true,
                },
              ],
            });
          });
        },
      ),
    );
  }

  void _showAddModuleDialog(int webhookIndex) {
    showDialog(
      context: context,
      builder: (context) => CommonAddModuleDialog(
        initialWebhookUrl: _slackWebhooks[webhookIndex]['url'],
        onAdd: (moduleName, channel) {
          setState(() {
            _slackWebhooks[webhookIndex]['modules'].add({
              'name': moduleName,
              'channel': channel,
              'enabled': true,
            });
          });
        },
      ),
    );
  }
  */
}
