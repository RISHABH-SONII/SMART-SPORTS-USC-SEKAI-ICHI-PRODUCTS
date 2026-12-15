import 'package:flutter/material.dart';

import 'package:smart_sports/core/theme/app_theme.dart';

class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final String? label;
  final bool isRequired;
  final String? Function(String?)? validator;
  final bool enabled;
  final double fontSize;
  final TextInputAction? textInputAction;

  const PasswordField({
    super.key,
    required this.controller,
    required this.hint,
    this.label,
    this.isRequired = false,
    this.validator,
    this.enabled = true,
    this.fontSize = 12.0,
    this.textInputAction = TextInputAction.next,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.controller.text,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (fieldState) {
        final hasError = fieldState.hasError;
        final errorText = fieldState.errorText;

        final field = ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.controller,
          builder: (context, value, child) {
            final isTextEmpty = value.text.isEmpty;
            return TextField(
              controller: widget.controller,
              obscureText: !isTextEmpty && _obscure,
              obscuringCharacter: '*',
              textInputAction: widget.textInputAction,
              enabled: widget.enabled,
              onChanged: (val) {
                fieldState.didChange(val);
              },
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
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Image.asset(
                    _obscure
                        ? 'assets/icons/closeEye.png'
                        : 'assets/icons/openEye.png',
                    width: 20,
                    height: 20,
                  ),
                ),
                filled: true,
                fillColor: widget.enabled
                    ? Colors.white.withValues(alpha: 0.5)
                    : Colors.grey.shade100.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError ? Colors.red : AppTheme.white,
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError ? Colors.red : AppTheme.white,
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: hasError ? Colors.red : AppTheme.white,
                    width: 2.0,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                contentPadding: const EdgeInsets.only(
                  left: 0,
                  right: 6,
                  top: 10,
                  bottom: 10,
                ),
                prefixIcon: const SizedBox(width: 12),
                prefixIconConstraints: const BoxConstraints(
                  minWidth: 12,
                  maxWidth: 12,
                ),
              ),
            );
          },
        );

        final fieldWidget = Padding(
          padding: const EdgeInsets.only(top: 16),
          child: field,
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
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
