import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class CustomAddUserField extends FormField<String> {
  final String label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool obscureText;
  final bool readOnly;
  final Widget? suffixIcon;
  final Widget? prefixWidget;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool isViewMode;
  final String? errorText;

  CustomAddUserField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.readOnly = false,
    String? Function(String?)? validator,
    this.suffixIcon,
    this.prefixWidget,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.isViewMode = false,
    this.errorText,
    AutovalidateMode? autovalidateMode = AutovalidateMode.onUserInteraction,
  }) : super(
          validator: validator,
          autovalidateMode: autovalidateMode,
          initialValue: controller != null ? controller.text : '',
          builder: (FormFieldState<String> field) {
            final _CustomAddUserFieldState state =
                field as _CustomAddUserFieldState;
            final effectiveErrorText = errorText ?? field.errorText;
            final hasError =
                effectiveErrorText != null && effectiveErrorText.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: isViewMode ? Colors.transparent : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: hasError
                        ? Border.all(color: Colors.red, width: 1.5)
                        : (isViewMode
                            ? Border.all(color: Colors.white, width: 1)
                            : null),
                    boxShadow: [
                      if (!isViewMode && !hasError) AppTheme.addUserFieldShadow,
                      if (!isViewMode && hasError)
                        BoxShadow(
                          color: Colors.red.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                    ],
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RichText(
                        text: TextSpan(
                          text: label.contains('*')
                              ? label.replaceAll('*', '').trim()
                              : label,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.addUserFieldText,
                          ),
                          children: label.contains('*')
                              ? [
                                  TextSpan(
                                    text: ' *',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.red,
                                    ),
                                  ),
                                ]
                              : [],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (prefixWidget != null) ...[
                            prefixWidget,
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: TextField(
                              controller: state._effectiveController,
                              focusNode: focusNode,
                              obscureText: obscureText,
                              readOnly: readOnly || isViewMode,
                              keyboardType: keyboardType,
                              inputFormatters: inputFormatters,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: AppTheme.addUserFieldText,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                hintText: hint,
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: isViewMode
                                      ? AppTheme.viewUserFieldHint
                                      : AppTheme.addUserFieldHint,
                                  fontWeight: FontWeight.w500,
                                ),
                                filled: false,
                                isDense: true,
                                isCollapsed: true,
                                contentPadding: const EdgeInsets.only(
                                    top: 2, bottom: 2),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                errorBorder: InputBorder.none,
                                focusedErrorBorder: InputBorder.none,
                              ),
                            ),
                          ),
                          if (suffixIcon != null) suffixIcon,
                        ],
                      ),
                    ],
                  ),
                ),
                if (hasError) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      effectiveErrorText,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.red,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        );

  @override
  FormFieldState<String> createState() => _CustomAddUserFieldState();
}

class _CustomAddUserFieldState extends FormFieldState<String> {
  TextEditingController? _controller;

  TextEditingController? get _effectiveController =>
      widget.controller ?? _controller;

  @override
  CustomAddUserField get widget => super.widget as CustomAddUserField;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _controller = TextEditingController(text: widget.initialValue);
    } else {
      widget.controller!.addListener(_handleControllerChanged);
    }
  }

  @override
  void didUpdateWidget(CustomAddUserField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_handleControllerChanged);
      widget.controller?.addListener(_handleControllerChanged);

      if (oldWidget.controller != null && widget.controller == null) {
        _controller =
            TextEditingController.fromValue(oldWidget.controller!.value);
      }
      if (widget.controller != null) {
        setValue(widget.controller!.text);
        if (oldWidget.controller == null) {
          _controller = null;
        }
      }
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_handleControllerChanged);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void reset() {
    super.reset();
    setState(() {
      _effectiveController?.text = widget.initialValue ?? '';
    });
  }

  void _handleControllerChanged() {
    if (_effectiveController!.text != value) {
      didChange(_effectiveController!.text);
    }
  }
}

