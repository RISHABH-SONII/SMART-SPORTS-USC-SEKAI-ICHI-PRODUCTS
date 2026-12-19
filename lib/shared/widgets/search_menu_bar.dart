import 'package:flutter/material.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class SearchMenuBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSearch;
  final bool showFilter;
  final bool isFilterActive;
  final VoidCallback? onFilterTap;
  final String hintText;
  final bool showMenuIcon;
  final VoidCallback? onMenuTap;
  final FocusNode? focusNode;
  final VoidCallback? onTap;
  final EdgeInsets scrollPadding;
  final Widget? middleWidget;

  const SearchMenuBar({
    super.key,
    required this.controller,
    this.onChanged,
    this.onSearch,
    this.showFilter = false,
    this.isFilterActive = false,
    this.onFilterTap,
    this.hintText = 'Search Here',
    this.showMenuIcon = true,
    this.onMenuTap,
    this.focusNode,
    this.onTap,
    this.scrollPadding = const EdgeInsets.all(20.0),
    this.middleWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showMenuIcon) ...[
          // Drawer Menu Button
          Builder(
            builder: (ctx) => InkWell(
              onTap: () {
                if (onMenuTap != null) {
                  onMenuTap!();
                  return;
                }
                try {
                  final scaffold = Scaffold.maybeOf(ctx);
                  if (scaffold != null && scaffold.hasDrawer) {
                    scaffold.openDrawer();
                    return;
                  }
                  bool opened = false;
                  ctx.visitAncestorElements((element) {
                    if (element.widget is Scaffold) {
                      final state = (element as StatefulElement).state;
                      if (state is ScaffoldState && state.hasDrawer) {
                        state.openDrawer();
                        opened = true;
                        return false;
                      }
                    }
                    return true;
                  });
                  if (!opened && scaffold != null) {
                    scaffold.openDrawer();
                  }
                } catch (_) {}
              },
              child: Image.asset(
                'assets/images/custom_menu_icon.png',
                width: 34,
                height: 34,
                color: AppTheme.reviewsBorderDark,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],

        if (middleWidget != null) ...[middleWidget!, const SizedBox(width: 8)],

        // Search Pill
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFF1E2E43),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      focusNode?.requestFocus();
                      onTap?.call();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 2, top: 2, bottom: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          inputDecorationTheme: const InputDecorationTheme(
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                          ),
                        ),
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          onTap: onTap,
                          onChanged: onChanged,
                          scrollPadding: scrollPadding,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                            fontFamily: 'Montserrat',
                          ),
                          decoration: InputDecoration(
                            hintText: hintText,
                            hintStyle: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                              fontFamily: 'Montserrat',
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onSearch,
                  child: Container(
                    width: 42,
                    height: 34,
                    alignment: Alignment.center,
                    child: Image.asset(
                      'assets/images/custom_search_icon.png',
                      width: 18,
                      height: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Filter Button
        if (showFilter) ...[
          const SizedBox(width: 8),
          IconButton(
            onPressed: onFilterTap,
            icon: Icon(
              isFilterActive ? Icons.filter_list_off : Icons.filter_list,
              color: AppTheme.reviewsBorderDark,
            ),
            tooltip: isFilterActive ? 'Hide Filters' : 'Show Filters',
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ],
    );
  }
}
