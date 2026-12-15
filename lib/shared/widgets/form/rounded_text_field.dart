import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'package:smart_sports/core/theme/app_theme.dart';

class RoundedTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final String? label;
  final bool isRequired;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final List<TextInputFormatter>? inputFormatters;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool readOnly;
  final FocusNode? focusNode;
  final bool isPassword;
  final double fontSize;
  final Key? fieldKey;
  final Widget? prefixIcon;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;
  final TextInputAction? textInputAction;
  final Color? borderColor;
  final bool hasShadow;
  final List<BoxShadow>? boxShadow;

  const RoundedTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.label,
    this.isRequired = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.inputFormatters,
    this.suffix,
    this.onChanged,
    this.enabled = true,
    this.readOnly = false,
    this.focusNode,
    this.isPassword = false,
    this.fontSize = 12.0,
    this.fieldKey,
    this.prefixIcon,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
    this.textInputAction = TextInputAction.next,
    this.borderColor,
    this.hasShadow = false,
    this.boxShadow,
  });

  @override
  State<RoundedTextField> createState() => _RoundedTextFieldState();
}

class _RoundedTextFieldState extends State<RoundedTextField> {
  bool _obscureText = true;
  final GlobalKey<FormFieldState<String>> _internalFieldKey =
      GlobalKey<FormFieldState<String>>();

  Key get _effectiveFieldKey => widget.fieldKey ?? _internalFieldKey;

  FormFieldState<dynamic>? get _currentFieldState {
    final key = widget.fieldKey ?? _internalFieldKey;
    if (key is GlobalKey) {
      final state = key.currentState;
      if (state is FormFieldState) {
        return state;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(RoundedTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    void update() {
      final fieldState = _currentFieldState;
      if (fieldState != null && fieldState.value != widget.controller.text) {
        fieldState.didChange(widget.controller.text);
      }
    }

    if (WidgetsBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) update();
      });
    } else {
      update();
    }
  }

  // Collapses the word-selection Flutter auto-applies on a single tap,
  // so the user gets a cursor at the tap position instead of selected text.
  void _onTap() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = widget.controller;
      if (ctrl.selection.isValid && !ctrl.selection.isCollapsed) {
        ctrl.selection = TextSelection.collapsed(
          offset: ctrl.selection.extentOffset,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final borderSideColor = widget.borderColor ?? AppTheme.white;

    return FormField<String>(
      key: _effectiveFieldKey,
      initialValue: widget.controller.text,
      validator: (v) => widget.validator?.call(widget.controller.text),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        if (fieldState.value != widget.controller.text) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && fieldState.value != widget.controller.text) {
              fieldState.didChange(widget.controller.text);
            }
          });
        }

        final validationError =
            widget.validator?.call(widget.controller.text);
        final hasError = fieldState.hasError && validationError != null;
        final errorText =
            hasError ? (fieldState.errorText ?? validationError) : null;

        final textField = TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          onTap: _onTap,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          inputFormatters: widget.inputFormatters,
          onChanged: (val) {
            fieldState.didChange(val);
            if (widget.onChanged != null) {
              widget.onChanged!(val);
            }
          },
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          obscureText: widget.isPassword && _obscureText,
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w500,
            color: widget.enabled ? Colors.black : Colors.grey.shade600,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: widget.hint,
            hintStyle: TextStyle(
              color: Colors.grey.shade400,
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w400,
            ),
            errorStyle: const TextStyle(height: 0, fontSize: 0),
            suffixIcon: widget.isPassword
                ? IconButton(
                    onPressed: () =>
                        setState(() => _obscureText = !_obscureText),
                    icon: Image.asset(
                      _obscureText
                          ? 'assets/icons/closeEye.png'
                          : 'assets/icons/openEye.png',
                      width: 20,
                      height: 20,
                    ),
                  )
                : widget.suffix,
            filled: true,
            fillColor: widget.enabled
                ? Colors.white.withValues(alpha: 0.75)
                : Colors.grey.shade100.withValues(alpha: 0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: hasError ? Colors.red : borderSideColor,
                width: hasError ? 1.5 : 1,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: hasError ? Colors.red : borderSideColor,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: hasError ? Colors.red : borderSideColor,
                width: hasError ? 1.5 : 1,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            contentPadding: const EdgeInsets.only(
              left: 0,
              right: 10,
              top: 12,
              bottom: 12,
            ),
            prefixIcon: widget.prefixIcon ?? const SizedBox(width: 12),
            prefixIconConstraints:
                widget.prefixIconConstraints ??
                (widget.prefixIcon != null
                    ? const BoxConstraints(minWidth: 0, minHeight: 0)
                    : const BoxConstraints(minWidth: 12, maxWidth: 12)),
            suffixIconConstraints:
                widget.suffixIconConstraints ??
                (widget.suffix != null
                    ? const BoxConstraints(
                        minWidth: 28,
                        minHeight: 18,
                        maxHeight: 20,
                      )
                    : null),
          ),
        );

        final textFieldWidget = (widget.hasShadow || widget.boxShadow != null)
            ? Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: widget.boxShadow ??
                      [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 8,
                          spreadRadius: 0.5,
                          offset: const Offset(0, 3),
                        ),
                      ],
                ),
                child: textField,
              )
            : textField;

        final fieldWidget = Padding(
          padding: const EdgeInsets.only(top: 16),
          child: textFieldWidget,
        );

        Widget mainWidget;
        if (widget.label == null || widget.label!.isEmpty) {
          mainWidget = fieldWidget;
        } else {
          mainWidget = Stack(
            clipBehavior: Clip.none,
            children: [
              fieldWidget,
              Positioned(
                top: 0,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppTheme.collapseArrowGradient,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: RichText(
                    text: TextSpan(
                      text: widget.label!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppTheme.onboardingActiveNavy,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.2,
                      ),
                      children: [
                        if (widget.isRequired)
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
                ),
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            mainWidget,
            if (hasError && errorText != null && errorText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2),
                child: Text(
                  errorText,
                  style: TextStyle(color: Colors.red.shade700, fontSize: 8),
                ),
              ),
          ],
        );
      },
    );
  }
}
