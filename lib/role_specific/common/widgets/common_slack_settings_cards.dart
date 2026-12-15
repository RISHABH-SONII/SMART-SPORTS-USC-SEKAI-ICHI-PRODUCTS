import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'common_finance_settings_cards.dart';

/// Custom Trash Icon matching the design screenshot
class CustomTrashIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CustomTrashIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF788896),
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.r,
      height: size.r,
      child: CustomPaint(
        size: Size(size.r, size.r),
        painter: _CustomTrashIconPainter(color: color),
      ),
    );
  }
}

class _CustomTrashIconPainter extends CustomPainter {
  final Color color;

  _CustomTrashIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bounds = Rect.fromLTWH(0, 0, w, h);
    canvas.saveLayer(bounds, Paint());

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // 1. Top Handle Loop (Arc)
    final handlePath = Path();
    handlePath.addArc(
      Rect.fromLTWH(w * 0.36, h * 0.05, w * 0.28, h * 0.32),
      3.14159,
      3.14159,
    );
    final handlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawPath(handlePath, handlePaint);

    // 2. Horizontal Lid Bar
    final lidRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.28, w * 0.84, h * 0.11),
      Radius.circular(w * 0.055),
    );
    canvas.drawRRect(lidRRect, paint);

    // 3. Bin Body (rounded bottom trapezoid)
    final bodyPath = Path();
    final topL = Offset(w * 0.17, h * 0.38);
    final topR = Offset(w * 0.83, h * 0.38);
    final botR = Offset(w * 0.74, h * 0.92);
    final botL = Offset(w * 0.26, h * 0.92);
    final radius = w * 0.11;

    bodyPath.moveTo(topL.dx, topL.dy);
    bodyPath.lineTo(topR.dx, topR.dy);
    bodyPath.lineTo(botR.dx, botR.dy - radius);
    bodyPath.quadraticBezierTo(botR.dx, botR.dy, botR.dx - radius, botR.dy);
    bodyPath.lineTo(botL.dx + radius, botL.dy);
    bodyPath.quadraticBezierTo(botL.dx, botL.dy, botL.dx, botL.dy - radius);
    bodyPath.lineTo(topL.dx, topL.dy);
    bodyPath.close();

    canvas.drawPath(bodyPath, paint);

    // 4. Two Vertical Cutout Slits (Pill Cutouts)
    final cutoutPaint = Paint()
      ..blendMode = BlendMode.clear
      ..isAntiAlias = true;

    final leftSlot = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.35, h * 0.48, w * 0.095, h * 0.30),
      Radius.circular(w * 0.0475),
    );
    final rightSlot = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.555, h * 0.48, w * 0.095, h * 0.30),
      Radius.circular(w * 0.0475),
    );

    canvas.drawRRect(leftSlot, cutoutPaint);
    canvas.drawRRect(rightSlot, cutoutPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CustomTrashIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Custom Animated Toggle Switch matching Slack Integration design specifications
class CustomSlackToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const CustomSlackToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final width = 38.w;
    final height = 20.h;

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: CustomPaint(
        painter: _InnerShadowTrackPainter(trackColor: const Color(0xFFE2E8F0)),
        child: SizedBox(
          width: width,
          height: height,
          child: Padding(
            padding: EdgeInsets.all(1.5.r),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 17.r,
                height: 17.r,
                decoration: BoxDecoration(
                  color: value
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFEF4444),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.18),
                      blurRadius: 3,
                      offset: const Offset(0, 1.5),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    value ? Icons.check_rounded : Icons.close_rounded,
                    size: 11.5.r,
                    color: Colors.white,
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

class _InnerShadowTrackPainter extends CustomPainter {
  final Color trackColor;

  _InnerShadowTrackPainter({required this.trackColor});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );

    // 1. Base track color fill
    final basePaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawRRect(rrect, basePaint);

    // 2. Top-only Inner Shadow Effect
    canvas.save();
    canvas.clipRRect(rrect);

    final topShadowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.50],
        colors: [Colors.black.withOpacity(0.28), Colors.transparent],
      ).createShader(rect)
      ..isAntiAlias = true;

    canvas.drawRRect(rrect, topShadowPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InnerShadowTrackPainter oldDelegate) {
    return oldDelegate.trackColor != trackColor;
  }
}

/// Common Slack Integration Card Component matching standardized UI
class CommonSlackIntegrationCard extends StatelessWidget {
  final List<Map<String, dynamic>> webhooks;
  final VoidCallback onAddWebhookTap;
  final Function(int webhookIndex) onAddModuleTap;
  final Function(int webhookIndex) onDeleteWebhookTap;
  final Function(int webhookIndex, int moduleIndex) onDeleteModuleTap;
  final Function(int webhookIndex, int moduleIndex, bool enabled)
  onToggleModule;
  final Function(int webhookIndex, String newUrl)? onUrlChanged;
  final Function(int webhookIndex, int moduleIndex, String newName)?
  onModuleNameChanged;
  final Function(int webhookIndex, int moduleIndex, String newChannel)?
  onSlackChannelChanged;

  const CommonSlackIntegrationCard({
    super.key,
    required this.webhooks,
    required this.onAddWebhookTap,
    required this.onAddModuleTap,
    required this.onDeleteWebhookTap,
    required this.onDeleteModuleTap,
    required this.onToggleModule,
    this.onUrlChanged,
    this.onModuleNameChanged,
    this.onSlackChannelChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(left: 6.w, right: 6.w, top: 8.h, bottom: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.35),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: Colors.white, width: 1.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          gradient: AppTheme.userCardGradient,
          borderRadius: BorderRadius.circular(15.r),
          border: Border.all(color: Colors.white, width: 1.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.14),
              blurRadius: 8,
              spreadRadius: 1,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Add New Slack Webhook URL Button
            InkWell(
              onTap: onAddWebhookTap,
              borderRadius: BorderRadius.circular(24.r),
              child: Container(
                height: 27.h,
                padding: EdgeInsets.fromLTRB(10.w, 6.h, 10.w, 6.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MultiColorAddIcon(size: 14),
                    SizedBox(width: 8.w),
                    Text(
                      'Add New Slack Webhook URL',
                      style: GoogleFonts.montserrat(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF3D4043),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (webhooks.isNotEmpty) SizedBox(height: 16.h),

            // Slack Webhooks Sections
            ...webhooks.asMap().entries.map((entry) {
              int webhookIndex = entry.key;
              Map<String, dynamic> webhook = entry.value;
              return _buildWebhookSection(
                context,
                webhook: webhook,
                webhookIndex: webhookIndex,
                isLast: webhookIndex == webhooks.length - 1,
              );
            }).toList(),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildWebhookSection(
    BuildContext context, {
    required Map<String, dynamic> webhook,
    required int webhookIndex,
    required bool isLast,
  }) {
    List<dynamic> modules = webhook['modules'] ?? [];
    String url = webhook['url'] ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Slack Web Hook Url Label
        Text(
          'Slack Web Hook Url',
          style: GoogleFonts.montserrat(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1E283B),
          ),
        ),
        SizedBox(height: 6.h),

        // Slack Web Hook Url Input Box
        Container(
          width: double.infinity,
          height: 31.h,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(5.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextFormField(
            initialValue: url.isEmpty
                ? 'https://hooks.slack.com/services/T00000000/B00000000/XXXXXXXXXXXXXXXXXXXXXXXX'
                : url,
            onChanged: (val) {
              if (onUrlChanged != null) {
                onUrlChanged!(webhookIndex, val);
              } else {
                webhook['url'] = val;
              }
            },
            style: GoogleFonts.poppins(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0x99333333),
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              fillColor: Colors.transparent,
              hintText: 'https://hooks.slack.com/services/...',
              hintStyle: GoogleFonts.poppins(
                fontSize: 10.sp,
                color: Colors.grey.shade400,
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
        SizedBox(height: 8.h),

        // Action Buttons Row (Add Module & Delete Webhook)
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Add Module Button
            InkWell(
              onTap: () => onAddModuleTap(webhookIndex),
              borderRadius: BorderRadius.circular(12.r),
              child: Container(
                height: 25.h,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MultiColorAddIcon(size: 13),
                    SizedBox(width: 6.w),
                    Text(
                      'Add Module',
                      style: GoogleFonts.montserrat(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF3D4043),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 8.w),

            // Delete Webhook Icon
            InkWell(
              onTap: () => onDeleteWebhookTap(webhookIndex),
              borderRadius: BorderRadius.circular(6.r),
              child: SizedBox(
                height: 25.h,
                child: Center(
                  child: CustomTrashIcon(
                    size: 15.r,
                    color: const Color(0xFF788896),
                  ),
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: 12.h),

        // List of Modules
        ...modules.asMap().entries.map((entry) {
          int moduleIndex = entry.key;
          Map<String, dynamic> module = Map<String, dynamic>.from(entry.value);
          return _buildModuleRow(
            webhookIndex: webhookIndex,
            moduleIndex: moduleIndex,
            module: module,
          );
        }).toList(),

        if (!isLast) SizedBox(height: 16.h),
      ],
    );
  }

  Widget _buildModuleRow({
    required int webhookIndex,
    required int moduleIndex,
    required Map<String, dynamic> module,
  }) {
    String moduleName = module['name'] ?? '';
    String channel = module['channel'] ?? '';
    bool enabled = module['enabled'] ?? false;

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Module Name Input Field
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Module Name ${moduleIndex + 1}',
                  style: GoogleFonts.montserrat(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E283B),
                  ),
                ),
                SizedBox(height: 4.h),
                Container(
                  height: 28.h,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(5.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    initialValue: moduleName,
                    onChanged: (val) {
                      if (onModuleNameChanged != null) {
                        onModuleNameChanged!(webhookIndex, moduleIndex, val);
                      } else {
                        module['name'] = val;
                      }
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(0x99333333),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 8.w),

          // Slack Channel Input Field
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Slack Channel',
                  style: GoogleFonts.montserrat(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E283B),
                  ),
                ),
                SizedBox(height: 4.h),
                Container(
                  height: 28.h,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(5.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextFormField(
                    initialValue: channel,
                    onChanged: (val) {
                      if (onSlackChannelChanged != null) {
                        onSlackChannelChanged!(webhookIndex, moduleIndex, val);
                      } else {
                        module['channel'] = val;
                      }
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(0x99333333),
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      filled: false,
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 5.h),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(width: 10.w),

          // Toggle Switch and Delete Module Icon
          SizedBox(
            height: 28.h,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CustomSlackToggle(
                  value: enabled,
                  onChanged: (val) {
                    onToggleModule(webhookIndex, moduleIndex, val);
                  },
                ),
                SizedBox(width: 6.w),
                InkWell(
                  onTap: () => onDeleteModuleTap(webhookIndex, moduleIndex),
                  borderRadius: BorderRadius.circular(6.r),
                  child: Center(
                    child: CustomTrashIcon(
                      size: 15.r,
                      color: const Color(0xFF788896),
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
}

/// Common Dialog for Adding a New Slack Webhook URL
class CommonAddSlackWebhookDialog extends StatefulWidget {
  final Function(String url, String moduleName, String channel) onAdd;

  const CommonAddSlackWebhookDialog({super.key, required this.onAdd});

  @override
  State<CommonAddSlackWebhookDialog> createState() =>
      _CommonAddSlackWebhookDialogState();
}

class _CommonAddSlackWebhookDialogState
    extends State<CommonAddSlackWebhookDialog> {
  final _urlController = TextEditingController();
  final _nameController = TextEditingController();
  final _channelController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    _nameController.dispose();
    _channelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Container(
        width: 360.w,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Bar
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2842),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add New Slack Webhook URL',
                    style: GoogleFonts.montserrat(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: EdgeInsets.all(2.r),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14.r,
                        color: const Color(0xFF1E2842),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Dialog Content Body
            Padding(
              padding: EdgeInsets.all(16.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogFormField(
                    label: 'Slack Webhook URL',
                    controller: _urlController,
                    hintText:
                        'Enter Webhook URL (e.g. https://hooks.slack.com/...)',
                  ),
                  SizedBox(height: 12.h),
                  _buildDialogFormField(
                    label: 'Module Name',
                    controller: _nameController,
                    hintText: 'Enter Module Name (e.g. Smart Planner)',
                  ),
                  SizedBox(height: 12.h),
                  _buildDialogFormField(
                    label: 'Slack Channel',
                    controller: _channelController,
                    hintText: 'Enter Channel Name (e.g. #general)',
                  ),
                  SizedBox(height: 20.h),

                  // Action Buttons Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Cancel Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20.r),
                        child: Container(
                          width: 100.w,
                          height: 36.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFFFFF), Color(0xFF96B4D6)],
                            ),
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5.r,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.montserrat(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF3D4043),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 14.w),

                      // Add Button
                      InkWell(
                        onTap: () {
                          widget.onAdd(
                            _urlController.text,
                            _nameController.text,
                            _channelController.text,
                          );
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(20.r),
                        child: Container(
                          width: 100.w,
                          height: 36.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E2842),
                            borderRadius: BorderRadius.circular(20.r),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Add',
                            style: GoogleFonts.montserrat(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogFormField({
    required String label,
    required TextEditingController controller,
    required String hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF333333),
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(5.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            style: GoogleFonts.poppins(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0x99333333),
              height: 1.0,
              letterSpacing: 0.0,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hintText,
              hintStyle: GoogleFonts.poppins(
                fontSize: 10.sp,
                fontWeight: FontWeight.w400,
                color: const Color(0x66333333),
                height: 1.0,
                letterSpacing: 0.0,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10.w,
                vertical: 8.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFF2563EB)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Common Dialog for Adding a Module
class CommonAddModuleDialog extends StatefulWidget {
  final String? initialWebhookUrl;
  final Function(String moduleName, String channel) onAdd;

  const CommonAddModuleDialog({
    super.key,
    this.initialWebhookUrl,
    required this.onAdd,
  });

  @override
  State<CommonAddModuleDialog> createState() => _CommonAddModuleDialogState();
}

class _CommonAddModuleDialogState extends State<CommonAddModuleDialog> {
  late final TextEditingController _urlController;
  final _nameController = TextEditingController();
  final _channelController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(
      text: widget.initialWebhookUrl ?? '',
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _nameController.dispose();
    _channelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
      child: Container(
        width: 360.w,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE0F2FE), Color(0xFFBAE6FD)],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header Bar
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFF1E2842),
                borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add New Module',
                    style: GoogleFonts.montserrat(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: EdgeInsets.all(2.r),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14.r,
                        color: const Color(0xFF1E2842),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Dialog Content Body
            Padding(
              padding: EdgeInsets.all(16.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDialogFormField(
                    label: 'Slack Webhook URL',
                    controller: _urlController,
                    hintText:
                        'Enter Webhook URL (e.g. https://hooks.slack.com/...)',
                  ),
                  SizedBox(height: 12.h),
                  _buildDialogFormField(
                    label: 'Module Name',
                    controller: _nameController,
                    hintText: 'Enter Module Name (e.g. Smart Planner)',
                  ),
                  SizedBox(height: 12.h),
                  _buildDialogFormField(
                    label: 'Slack Channel',
                    controller: _channelController,
                    hintText: 'Enter Channel Name (e.g. #general)',
                  ),
                  SizedBox(height: 20.h),

                  // Action Buttons Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Cancel Button
                      InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(20.r),
                        child: Container(
                          width: 100.w,
                          height: 36.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFFFFFFFF), Color(0xFF96B4D6)],
                            ),
                            borderRadius: BorderRadius.circular(20.r),
                            border: Border.all(
                              color: Colors.white,
                              width: 1.5.r,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.08),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.montserrat(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF3D4043),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 14.w),

                      // Add Button
                      InkWell(
                        onTap: () {
                          widget.onAdd(
                            _nameController.text,
                            _channelController.text,
                          );
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(20.r),
                        child: Container(
                          width: 100.w,
                          height: 36.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E2842),
                            borderRadius: BorderRadius.circular(20.r),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.12),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            'Add',
                            style: GoogleFonts.montserrat(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogFormField({
    required String label,
    required TextEditingController controller,
    required String hintText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.montserrat(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF333333),
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(5.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            style: GoogleFonts.poppins(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0x99333333),
              height: 1.0,
              letterSpacing: 0.0,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hintText,
              hintStyle: GoogleFonts.poppins(
                fontSize: 10.sp,
                fontWeight: FontWeight.w400,
                color: const Color(0x66333333),
                height: 1.0,
                letterSpacing: 0.0,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 10.w,
                vertical: 8.h,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(5.r),
                borderSide: const BorderSide(color: Color(0xFF2563EB)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
