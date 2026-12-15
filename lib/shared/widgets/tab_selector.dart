import 'package:flutter/material.dart';

class TabSelector extends StatelessWidget {
  const TabSelector({
    super.key,
    required this.items,
    required this.selectedItem,
    required this.onChanged,
    this.minTabs = 0,
    this.activeBgColor = const Color(0xFFEAF1F8),
    this.inactiveBottomBgColor = const Color(0xFF9FBFD8),
    this.isScrollable = false,
    this.padding = EdgeInsets.zero,
  });

  final List<String> items;
  final String selectedItem;
  final ValueChanged<String> onChanged;
  final int minTabs;
  final Color activeBgColor;
  final Color inactiveBottomBgColor;
  final bool isScrollable;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty && minTabs == 0) {
      return const SizedBox.shrink();
    }

    final int tabCount = items.length < minTabs ? minTabs : items.length;
    final int activeIndex = items.indexOf(selectedItem);

    BorderRadius radiusFor(int tabIndex) {
      const r = Radius.circular(16);
      if (tabIndex == activeIndex) {
        return const BorderRadius.only(topLeft: r, topRight: r);
      }

      const base = BorderRadius.zero;

      if (tabCount == 2) {
        if (activeIndex == 0 && tabIndex == 1) {
          return const BorderRadius.only(bottomLeft: r, bottomRight: r);
        }
        if (activeIndex == 1 && tabIndex == 0) {
          return const BorderRadius.only(bottomLeft: r, bottomRight: r);
        }
        return base;
      }

      switch (activeIndex) {
        case 0:
          if (tabIndex == 1) {
            return const BorderRadius.only(bottomLeft: r);
          }
          if (tabIndex == 2) {
            return base;
          }
          if (tabIndex == 3) {
            return const BorderRadius.only(bottomRight: r);
          }
          break;
        case 1:
          if (tabIndex == 0) {
            return const BorderRadius.only(bottomLeft: r, bottomRight: r);
          }
          if (tabIndex == 2) {
            return const BorderRadius.only(bottomLeft: r);
          }
          if (tabIndex == 3) {
            return const BorderRadius.only(bottomRight: r);
          }
          break;
        case 2:
          if (tabIndex == 0) {
            return const BorderRadius.only(bottomLeft: r);
          }
          if (tabIndex == 1) {
            return const BorderRadius.only(bottomRight: r);
          }
          if (tabIndex == 3) {
            return const BorderRadius.only(bottomLeft: r, bottomRight: r);
          }
          break;
        case 3:
          if (tabIndex == 0) {
            return const BorderRadius.only(bottomLeft: r);
          }
          if (tabIndex == 1) {
            return base;
          }
          if (tabIndex == 2) {
            return const BorderRadius.only(bottomRight: r);
          }
          break;
      }
      return base;
    }

    final List<Widget> tabWidgets = [];

    for (int i = 0; i < tabCount; i++) {
      final bool isRealItem = i < items.length;
      final String itemText = isRealItem ? items[i] : '-';
      final bool isSelected = isRealItem && (selectedItem == itemText);

      // Add general outer Row divider:
      if (i > 0) {
        final bool showDivider = (i != activeIndex) && ((i - 1) != activeIndex);

        if (showDivider) {
          tabWidgets.add(
            Center(
              child: Container(
                width: 1.2,
                height: 24,
                color: Colors.black.withOpacity(0.24),
              ),
            ),
          );
        }
      }

      final borderRadius = radiusFor(i);

      final Gradient tabGradient = isSelected
          ? LinearGradient(
              colors: [activeBgColor, activeBgColor],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            )
          : LinearGradient(
              colors: [const Color(0x00FFFFFF), inactiveBottomBgColor],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            );

      final List<BoxShadow>? tabShadows = isSelected
          ? [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 12,
                spreadRadius: 0,
                offset: const Offset(0, -4),
              ),
            ]
          : null;

      Widget tabContent = isRealItem
          ? GestureDetector(
              onTap: () => onChanged(itemText),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: EdgeInsets.zero,
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: isScrollable ? 16 : 8,
                ),
                decoration: BoxDecoration(
                  gradient: tabGradient,
                  borderRadius: borderRadius,
                  boxShadow: tabShadows,
                ),
                child: Text(
                  itemText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF475569),
                    fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                    fontSize: 12,
                    fontFamily: 'Montserrat',
                  ),
                ),
              ),
            )
          : Container(
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(
                vertical: 14,
                horizontal: isScrollable ? 16 : 8,
              ),
              decoration: BoxDecoration(
                gradient: tabGradient,
                borderRadius: borderRadius,
              ),
              child: Text(
                '-',
                style: TextStyle(
                  color: const Color(0xFF64748B).withOpacity(0.5),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  fontFamily: 'Montserrat',
                ),
              ),
            );

      if (isSelected) {
        tabContent = ClipRect(
          child: tabContent,
          clipper: const _TopAndSidesOnlyClipper(),
        );
      }

      if (isScrollable) {
        tabWidgets.add(tabContent);
      } else {
        tabWidgets.add(Expanded(child: tabContent));
      }
    }

    final rowWidget = IntrinsicHeight(
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: tabWidgets,
        ),
      ),
    );

    if (isScrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: rowWidget,
      );
    }

    return Container(
      width: double.infinity,
      color: Colors.transparent,
      padding: padding,
      child: rowWidget,
    );
  }
}

class _TopAndSidesOnlyClipper extends CustomClipper<Rect> {
  const _TopAndSidesOnlyClipper();

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(-20, -20, size.width + 20, size.height);
  }

  @override
  bool shouldReclip(CustomClipper<Rect> oldClipper) => false;
}

/// Backwards compatibility typedef for other files using [PremiumFolderSelector]
typedef PremiumFolderSelector = TabSelector;
