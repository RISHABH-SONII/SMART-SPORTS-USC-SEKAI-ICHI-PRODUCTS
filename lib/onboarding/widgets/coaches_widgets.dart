import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/onboarding/models/landing_data_model.dart';
import 'package:smart_sports/shared/widgets/global_rating_dialog.dart';

class CoachesWidgets extends StatelessWidget {
  final List<Coaches>? coaches;
  final bool isAuthenticated;
  final VoidCallback onGoToLogin;

  const CoachesWidgets({
    super.key,
    required this.coaches,
    required this.isAuthenticated,
    required this.onGoToLogin,
  });

  @override
  Widget build(BuildContext context) {
    if (coaches == null || coaches!.isEmpty) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 280,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: coaches!.length,
        itemBuilder: (context, index) {
          final coach = coaches![index];
          final String id = 'coach_${coach.coachId}';
          String name = coach.coachName ?? 'Coach';
          name = name
              .split(' ')
              .map(
                (w) => w.isNotEmpty
                    ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
                    : '',
              )
              .join(' ');
          final String category = coach.sportType?.join(', ') ?? 'Match Strategy';
          final String sport = coach.sportType?.firstOrNull ?? 'Sport';
          final String price =
              '${coach.currency ?? '\$'}${coach.hourlySessionRate ?? '25'}/HOUR';
          final double ratingValue = (coach.rating as num?)?.toDouble() ?? 0.0;
          final String ratingStr = ratingValue.toStringAsFixed(1);

          return Padding(
            padding: const EdgeInsets.all(8),
            child: Container(
              width: 156,
              decoration: BoxDecoration(
                gradient: AppTheme.onboardingCardGradient,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Coach Image with Heart
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: coach.companyLogo != null
                              ? Image.network(
                                  coach.companyLogo ?? "",
                                  height: 110,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Image.asset(
                                  'assets/images/pngtree-a-large-cricket-stadium-green-field-empty-picture-image_15985507.jpg',
                                  height: 110,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Match Strategy',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      category,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      price,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          if (!isAuthenticated) {
                            onGoToLogin();
                          } else {
                            GlobalRatingDialog.show(
                              context: context,
                              targetName: name,
                              roleType: 'coach',
                              roleId: coach.coachId ?? 0,
                            );
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 2.0,
                            horizontal: 4.0,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                ratingStr,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Row(
                                children: List.generate(5, (starIndex) {
                                  final isFilled = starIndex < ratingValue.round();
                                  return Icon(
                                    isFilled
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 12,
                                    color: isFilled ? Colors.amber : Colors.black45,
                                  );
                                }),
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
          );
        },
      ),
    );
  }
}
