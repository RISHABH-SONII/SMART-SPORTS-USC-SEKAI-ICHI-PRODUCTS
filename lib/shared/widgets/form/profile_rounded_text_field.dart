import 'package:flutter/material.dart';
import 'package:flutter/services.dart';



class ProfileRoundedTextField extends StatefulWidget {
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
  final TextInputAction? textInputAction;

  const ProfileRoundedTextField({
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
    this.fontSize = 15.0,
    this.fieldKey,
    this.prefixIcon,
    this.prefixIconConstraints,
    this.textInputAction = TextInputAction.next,
  });

  @override
  State<ProfileRoundedTextField> createState() => _ProfileRoundedTextFieldState();
}

class _ProfileRoundedTextFieldState extends State<ProfileRoundedTextField> {
  bool _obscureText = true;

  // Collapses the word-selection Flutter auto-applies on a single tap,
  // so the user gets a cursor at the tap position instead of selected text.
  void _onTap() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = widget.controller;
      if (ctrl.selection.isValid && !ctrl.selection.isCollapsed) {
        ctrl.selection = TextSelection.collapsed(offset: ctrl.selection.extentOffset);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final field = TextFormField(
      key: widget.fieldKey,
      controller: widget.controller,
      focusNode: widget.focusNode,
      onTap: _onTap,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      obscureText: widget.isPassword && _obscureText,
      style: TextStyle(
        fontSize: widget.fontSize,
        fontWeight: FontWeight.w500,
        color: widget.enabled ? Colors.black : Colors.grey.shade600,
      ),
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: TextStyle(
          color: Colors.grey.shade400,
          fontSize: widget.fontSize,
          fontWeight: FontWeight.w400,
        ),
        errorStyle: TextStyle(color: Colors.red.shade700, fontSize: 8),
        errorMaxLines: 2,
        suffixIcon: widget.isPassword
            ? IconButton(
                onPressed: () => setState(() => _obscureText = !_obscureText),
                icon: Image.asset(
                  _obscureText ? 'assets/icons/closeEye.png' : 'assets/icons/openEye.png',
                  width: 20,
                  height: 20,
                ),
              )
            : widget.suffix,
        filled: true,
        fillColor: widget.enabled ? Colors.grey.shade50 : Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        contentPadding: const EdgeInsets.only(
          left: 8,
          right: 16,
          top: 14,
          bottom: 14,
        ),
        prefixIcon: widget.prefixIcon,
        prefixIconConstraints: widget.prefixIconConstraints,
      ),
    );

    if (widget.label == null || widget.label!.isEmpty) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: widget.label!,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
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
        const SizedBox(height: 8),
        field,
      ],
    );
  }
}
