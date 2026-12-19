import 'package:flutter/material.dart';
import 'package:smart_sports/core/images/images.dart';

/// Single unified widget that provides service icons based on service name or imageUrl.
class ServiceIconWidget extends StatelessWidget {
  final String serviceName;
  final String? imageUrl;
  final double size;

  const ServiceIconWidget({
    super.key,
    required this.serviceName,
    this.imageUrl,
    this.size = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    final search = serviceName.toLowerCase();
    String? assetPath;

    if (search.contains('forum')) {
      assetPath = Images.forumDiscussionIcon;
    } else if (search.contains('slack') || search.contains('notification')) {
      assetPath = Images.slackNotificationIcon;
    } else if (search.contains('event') || search.contains('tournament')) {
      assetPath = Images.eventTournamentIcon;
    } else if (search.contains('discount') ||
        search.contains('sponsership') ||
        search.contains('sponsor')) {
      assetPath = Images.discountSponsershipIcon;
    } else if (search.contains('priority') || search.contains('booking')) {
      assetPath = Images.priorityBookingIcon;
    } else if (search.contains('coach') || search.contains('rating')) {
      assetPath = Images.coachRatingsIcon;
    } else if (search.contains('access_clubs') ||
        search.contains('access clubs') ||
        search.contains('club')) {
      assetPath = Images.accessClubsIcon;
    } else if (search.contains('access_members') ||
        search.contains('access to members') ||
        search.contains('member')) {
      assetPath = Images.accessMembersIcon;
    } else if (search.contains('branches') || search.contains('branch')) {
      assetPath = Images.multipleBranchesIcon;
    } else if (search.contains('users') || search.contains('user')) {
      assetPath = Images.multipleUsersIcon;
    }

    if (assetPath != null) {
      return Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => Image.asset(
          Images.starIcon,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    }

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(
        imageUrl!,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => Image.asset(
          Images.starIcon,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    }

    return Image.asset(
      Images.starIcon,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
