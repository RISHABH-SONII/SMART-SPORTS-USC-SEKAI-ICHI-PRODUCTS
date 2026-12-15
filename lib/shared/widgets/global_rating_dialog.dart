import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/onboarding/providers/landing_provider.dart';

class GlobalRatingDialog extends ConsumerStatefulWidget {
  final String targetName;
  final String roleType;
  final int roleId;

  const GlobalRatingDialog({
    super.key,
    required this.targetName,
    required this.roleType,
    required this.roleId,
  });

  static void show({
    required BuildContext context,
    required String targetName,
    required String roleType,
    required int roleId,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => GlobalRatingDialog(
        targetName: targetName,
        roleType: roleType,
        roleId: roleId,
      ),
    );
  }

  @override
  ConsumerState<GlobalRatingDialog> createState() => _GlobalRatingDialogState();
}

class _GlobalRatingDialogState extends ConsumerState<GlobalRatingDialog> {
  final _reviewController = TextEditingController();
  double _selectedRating = 0.0;
  bool _isSubmitting = false;
  String? _ratingError;
  String? _reviewError;

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 24,
              offset: const Offset(0, 8),
            )
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Write a Review',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(context),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  )
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'How was your experience with ${widget.targetName}?',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
              // Star Ratings
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starVal = index + 1.0;
                    final isHighlighted = _selectedRating > 0 && starVal <= _selectedRating;
                    return GestureDetector(
                      onTap: _isSubmitting
                          ? null
                          : () => setState(() {
                                _selectedRating = starVal;
                                _ratingError = null;
                              }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        curve: Curves.easeInOut,
                        child: Icon(
                          isHighlighted ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 42,
                          color: isHighlighted ? const Color(0xFFFFB300) : const Color(0xFFCBD5E1),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              if (_ratingError != null) ...[
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _ratingError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _reviewError != null ? Colors.redAccent : const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: _reviewController,
                  enabled: !_isSubmitting,
                  maxLines: 4,
                  onChanged: (_) {
                    if (_reviewError != null) {
                      setState(() => _reviewError = null);
                    }
                  },
                  style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B), fontWeight: FontWeight.w500),
                  decoration: const InputDecoration(
                    hintText: 'Share details of your experience...',
                    hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                ),
              ),
              if (_reviewError != null) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Text(
                    _reviewError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF30BE4C),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () async {
                          if (_selectedRating <= 0.0) {
                            setState(() => _ratingError = 'Please select a star rating');
                            return;
                          }

                          final review = _reviewController.text.trim();
                          if (review.isEmpty) {
                            setState(() => _reviewError = 'Please write a brief review');
                            return;
                          }

                          setState(() => _isSubmitting = true);
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);

                          try {
                            final success = await ref.read(landingRepositoryProvider).submitRatingReview(
                              roleType: widget.roleType,
                              roleId: widget.roleId,
                              rating: _selectedRating,
                              review: review,
                            );
                            if (mounted) {
                              navigator.pop();
                              if (success) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: const Row(
                                      children: [
                                        Icon(Icons.check_circle, color: Colors.white),
                                        SizedBox(width: 8),
                                        Text('Review submitted! Thank you.'),
                                      ],
                                    ),
                                    backgroundColor: const Color(0xFF30BE4C),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() => _isSubmitting = false);
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          }
                        },
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Submit Review',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
