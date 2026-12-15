import 'package:flutter/material.dart';

class PlayerAvatarRow extends StatelessWidget {
  final List<dynamic> players;
  final int maxVisible;
  final double avatarSize;

  const PlayerAvatarRow({
    super.key,
    required this.players,
    this.maxVisible = 4,
    this.avatarSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    if (players.isEmpty) {
      return const SizedBox.shrink();
    }

    final visiblePlayers = players.take(maxVisible).toList();
    final remainingCount = players.length - maxVisible;
    final int totalAvatars = visiblePlayers.length + (remainingCount > 0 ? 1 : 0);
    final double totalWidth = totalAvatars * (avatarSize * 0.75) + (avatarSize * 0.25);

    return SizedBox(
      width: totalWidth,
      height: avatarSize + 4, // Add space for shadow/border
      child: Stack(
        children: [
          ...visiblePlayers.asMap().entries.map((entry) {
            final index = entry.key;
            final player = entry.value;
            String name = '';
            String? imageUrl;
            try {
              name = player.name ?? '';
              imageUrl = player.imageUrl;
            } catch (_) {
              try {
                name = player['name'] ?? '';
                imageUrl = player['image_url'] ?? player['imageUrl'];
              } catch (_) {}
            }
            final displayImageUrl = (imageUrl != null && imageUrl.isNotEmpty)
                ? imageUrl
                : 'https://i.pravatar.cc/100?img=${(name.hashCode.abs() % 70) + 1}';

            return Positioned(
              left: index * (avatarSize * 0.75), // Overlap by 25%
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: avatarSize / 2,
                  backgroundColor: Colors.white, // Border color
                  child: CircleAvatar(
                    radius: (avatarSize / 2) - 2, // Inner avatar
                    backgroundImage: NetworkImage(displayImageUrl),
                    backgroundColor: Colors.grey.shade300,
                  ),
                ),
              ),
            );
          }),
          if (remainingCount > 0)
            Positioned(
              left: visiblePlayers.length * (avatarSize * 0.75),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: CircleAvatar(
                  radius: avatarSize / 2,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: (avatarSize / 2) - 2,
                    backgroundColor: Colors.grey.shade400,
                    child: Text(
                      '+$remainingCount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: avatarSize * 0.35,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
