import 'package:flutter/material.dart';

class MobileSportSelector extends StatefulWidget {
  final List<String> sports;
  final String selectedSport;
  final ValueChanged<String> onSportSelected;
  final double horizontalPadding;
  final double verticalPadding;

  const MobileSportSelector({
    super.key,
    required this.sports,
    required this.selectedSport,
    required this.onSportSelected,
    this.horizontalPadding = 16,
    this.verticalPadding = 8,
  });

  @override
  State<MobileSportSelector> createState() => _MobileSportSelectorState();
}

class _MobileSportSelectorState extends State<MobileSportSelector> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _itemKeys = {};

  @override
  void initState() {
    super.initState();
    _scrollToSelected();
  }

  @override
  void didUpdateWidget(covariant MobileSportSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sports.length != widget.sports.length) {
      _itemKeys.clear();
    }
    if (oldWidget.selectedSport.toLowerCase() !=
            widget.selectedSport.toLowerCase() ||
        oldWidget.sports != widget.sports) {
      _scrollToSelected();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSelected({int retryCount = 0}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final selectedIndex = widget.sports.indexWhere(
        (s) => s.toLowerCase() == widget.selectedSport.toLowerCase(),
      );
      if (selectedIndex != -1) {
        final key = _itemKeys[selectedIndex];
        final ctx = key?.currentContext;
        if (ctx != null) {
          final renderObject = ctx.findRenderObject();
          if (renderObject != null && _scrollController.hasClients) {
            _scrollController.position.ensureVisible(
              renderObject,
              alignment: 0.3,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOut,
            );
          }
        } else if (retryCount < 3) {
          Future.delayed(const Duration(milliseconds: 50), () {
            if (mounted) _scrollToSelected(retryCount: retryCount + 1);
          });
        }
      }
    });
  }

  String _getSportEmoji(String sportName) {
    final name = sportName.toLowerCase();
    if (name.contains('football') || name.contains('soccer')) return '⚽';
    if (name.contains('tennis')) return '🎾';
    if (name.contains('basketball')) return '🏀';
    if (name.contains('rugby') || name.contains('football american')) return '🏈';
    if (name.contains('baseball')) return '⚾';
    if (name.contains('cricket')) return '🏏';
    if (name.contains('badminton')) return '🏸';
    if (name.contains('volleyball')) return '🏐';
    if (name.contains('ping pong') || name.contains('table tennis')) return '🏓';
    if (name.contains('hockey')) return '🏑';
    if (name.contains('golf')) return '⛳';
    if (name.contains('boxing')) return '🥊';
    if (name.contains('swimming')) return '🏊';
    return '🏆'; // Fallback
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: widget.horizontalPadding,
        vertical: widget.verticalPadding,
      ),
      child: SingleChildScrollView(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: widget.sports.asMap().entries.map((entry) {
            final index = entry.key;
            final sport = entry.value;
            final itemKey = _itemKeys.putIfAbsent(index, () => GlobalKey());
            final isSelected =
                widget.selectedSport.toLowerCase() == sport.toLowerCase();
            return Padding(
              key: itemKey,
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                onTap: () {
                  widget.onSportSelected(sport);
                },
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: isSelected
                      ? BoxDecoration(
                          color: const Color(0xFF1E293B), // Dark slate navy
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.12),
                              blurRadius: 6,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        )
                      : BoxDecoration(
                          color: const Color(0xFFCFE2FE)
                              .withOpacity(0.6), // Light blue glassmorphic
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: const Color(0xFFB9D5F0).withOpacity(0.5),
                            width: 1,
                          ),
                        ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getSportEmoji(sport),
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        sport,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF1E293B),
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
