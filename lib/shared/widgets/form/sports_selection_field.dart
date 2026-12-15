import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class SportsSelectionField extends StatelessWidget {
  final String label;
  final bool isRequired;
  final List<String> selectedSports;
  final bool isReadOnly;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onTap;
  final ValueChanged<String>? onRemoveSport;
  final String placeholder;

  const SportsSelectionField({
    super.key,
    this.label = 'Sports',
    this.isRequired = true,
    required this.selectedSports,
    this.isReadOnly = false,
    this.isLoading = false,
    this.hasError = false,
    this.onTap,
    this.onRemoveSport,
    this.placeholder = 'Select sports',
  });

  Widget _buildSportChip(String sport) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, right: 4),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.0),
            ),
            child: Text(
              sport,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          if (!isReadOnly && onRemoveSport != null)
            Positioned(
              top: -4,
              right: -4,
              child: GestureDetector(
                onTap: () => onRemoveSport!(sport),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E2E3D),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 8, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: InkWell(
            onTap: (isLoading || isReadOnly) ? null : onTap,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: hasError ? Colors.red : AppTheme.white,
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: isLoading
                        ? const Text(
                            'Loading sports...',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          )
                        : Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: selectedSports.isEmpty
                                ? [
                                    Text(
                                      placeholder,
                                      style: TextStyle(
                                        color: Colors.grey.shade400,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ]
                                : selectedSports.map(_buildSportChip).toList(),
                          ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.black,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: hasError ? Colors.red : Colors.white,
                width: 1.0,
              ),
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
                text: label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.onboardingActiveNavy,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
                children: [
                  if (isRequired)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
