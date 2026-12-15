import 'dart:async';
import 'package:flutter/material.dart';

class UsersAdvancedFilterBar extends StatefulWidget {
  final TextEditingController usernameController;
  final TextEditingController companyController;
  final TextEditingController departmentController;
  final TextEditingController designationController;
  final TextEditingController roleController;
  final TextEditingController mobileController;
  final TextEditingController emailController;
  final String currentOrderBy;
  final VoidCallback onFilterChanged;
  final ValueChanged<String> onSortChanged;
  final VoidCallback? onClearAll;

  const UsersAdvancedFilterBar({
    super.key,
    required this.usernameController,
    required this.companyController,
    required this.departmentController,
    required this.designationController,
    required this.roleController,
    required this.mobileController,
    required this.emailController,
    this.currentOrderBy = 'id|DESC',
    required this.onFilterChanged,
    required this.onSortChanged,
    this.onClearAll,
  });

  @override
  State<UsersAdvancedFilterBar> createState() => _UsersAdvancedFilterBarState();
}

class _UsersAdvancedFilterBarState extends State<UsersAdvancedFilterBar> {
  Timer? _debounce;
  final ScrollController _filterScrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = true;

  @override
  void initState() {
    super.initState();
    _filterScrollController.addListener(_onFilterScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkScroll();
      }
    });
  }

  void _onFilterScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final currentScroll = _filterScrollController.offset;
    final canLeft = currentScroll > 5;
    final canRight = currentScroll < (maxScroll - 5);

    if (canLeft != _canScrollLeft || canRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canLeft;
        _canScrollRight = canRight;
      });
    }
  }

  void _checkScroll() {
    if (!_filterScrollController.hasClients) return;
    final maxScroll = _filterScrollController.position.maxScrollExtent;
    final canRight = maxScroll > 5;
    if (canRight != _canScrollRight) {
      setState(() => _canScrollRight = canRight);
    }
  }

  void _scrollFilter(bool forward) {
    if (!_filterScrollController.hasClients) return;
    final target = forward
        ? (_filterScrollController.offset + 140)
        : (_filterScrollController.offset - 140);
    _filterScrollController.animateTo(
      target.clamp(0.0, _filterScrollController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
    );
  }

  void _debounceFilter() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        widget.onFilterChanged();
      }
    });
  }

  @override
  void dispose() {
    _filterScrollController.removeListener(_onFilterScroll);
    _filterScrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  bool get _hasAnyFilter =>
      widget.usernameController.text.isNotEmpty ||
      widget.companyController.text.isNotEmpty ||
      widget.departmentController.text.isNotEmpty ||
      widget.designationController.text.isNotEmpty ||
      widget.roleController.text.isNotEmpty ||
      widget.mobileController.text.isNotEmpty ||
      widget.emailController.text.isNotEmpty;

  void _clearAll() {
    widget.usernameController.clear();
    widget.companyController.clear();
    widget.departmentController.clear();
    widget.designationController.clear();
    widget.roleController.clear();
    widget.mobileController.clear();
    widget.emailController.clear();
    setState(() {});
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    widget.onClearAll?.call();
    widget.onFilterChanged();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2843),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.15),
              width: 0.8,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_canScrollLeft)
                Padding(
                  padding: const EdgeInsets.only(right: 3),
                  child: _buildScrollArrowButton(
                    isRight: false,
                    onTap: () => _scrollFilter(false),
                  ),
                ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    _onFilterScroll();
                    return false;
                  },
                  child: SingleChildScrollView(
                    controller: _filterScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildFilterColumn(
                            title: 'User Name',
                            controller: widget.usernameController,
                            sortField: 'username',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Company Name',
                            controller: widget.companyController,
                            sortField: 'company_name',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Department',
                            controller: widget.departmentController,
                            sortField: 'department',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Designation',
                            controller: widget.designationController,
                            sortField: 'designation',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Role',
                            controller: widget.roleController,
                            sortField: 'rolename',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Mobile',
                            controller: widget.mobileController,
                            sortField: 'mobile_no',
                          ),
                          _buildColumnDivider(),
                          _buildFilterColumn(
                            title: 'Email',
                            controller: widget.emailController,
                            sortField: 'email',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_canScrollRight)
                Padding(
                  padding: const EdgeInsets.only(left: 3),
                  child: _buildScrollArrowButton(
                    isRight: true,
                    onTap: () => _scrollFilter(true),
                  ),
                ),
            ],
          ),
        ),
        // Clear All button — only visible when any filter is active
        // if (_hasAnyFilter)
        //   Row(
        //     mainAxisAlignment: MainAxisAlignment.end,
        //     children: [
        //       Padding(
        //         padding: const EdgeInsets.only(top: 4),
        //         child: GestureDetector(
        //           onTap: _clearAll,
        //           child: Container(
        //             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        //             decoration: BoxDecoration(
        //               color: Colors.redAccent.withOpacity(0.12),
        //               borderRadius: BorderRadius.circular(20),
        //               border: Border.all(
        //                 color: Colors.redAccent.withOpacity(0.4),
        //                 width: 0.8,
        //               ),
        //             ),
        //             child: Row(
        //               mainAxisSize: MainAxisSize.min,
        //               children: [
        //                 Icon(
        //                   Icons.close,
        //                   size: 11,
        //                   color: Colors.redAccent.shade100,
        //                 ),
        //                 const SizedBox(width: 4),
        //                 Text(
        //                   'Clear',
        //                   style: TextStyle(
        //                     fontFamily: 'Montserrat',
        //                     fontSize: 10,
        //                     fontWeight: FontWeight.w600,
        //                     color: Colors.redAccent.shade100,
        //                   ),
        //                 ),
        //               ],
        //             ),
        //           ),
        //         ),
        //       ),
        //     ],
        //   ),
      ],
    );
  }

  Widget _buildScrollArrowButton({
    required bool isRight,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 16,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(
            width: 16,
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                'Filter',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 16,
              height: 28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(6),
              ),
              alignment: Alignment.center,
              child: Icon(
                isRight
                    ? Icons.chevron_right_rounded
                    : Icons.chevron_left_rounded,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnDivider() {
    return Container(
      width: 1,
      color: Colors.white.withOpacity(0.2),
    );
  }

  Widget _buildFilterColumn({
    required String title,
    required TextEditingController controller,
    required String sortField,
  }) {
    final bool isCurrentSort = widget.currentOrderBy.startsWith('$sortField|');
    final bool isAsc = widget.currentOrderBy == '$sortField|ASC';
    final bool isDesc = widget.currentOrderBy == '$sortField|DESC';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 7.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Search Input Box
              Container(
                width: 105,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      size: 14,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        style: const TextStyle(
                          fontFamily: 'Montserrat',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                        decoration: const InputDecoration(
                          hintText: 'search',
                          hintStyle: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 10,
                            color: Color(0xFFBDBDBD),
                            fontWeight: FontWeight.normal,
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
                        onChanged: (val) {
                          setState(() {});
                          _debounceFilter();
                        },
                        onSubmitted: (_) {
                          if (_debounce?.isActive ?? false) _debounce!.cancel();
                          widget.onFilterChanged();
                        },
                      ),
                    ),
                    if (controller.text.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          controller.clear();
                          if (_debounce?.isActive ?? false) _debounce!.cancel();
                          widget.onFilterChanged();
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2),
                          child: Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              // Filter / Sort Menu Button
              PopupMenuButton<String>(
                tooltip: 'Sort by $title',
                offset: const Offset(0, 32),
                color: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                onSelected: (val) {
                  widget.onSortChanged(val);
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: '$sortField|ASC',
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_upward,
                          size: 15,
                          color: isAsc
                              ? const Color(0xFF1E2843)
                              : Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Ascending (A-Z)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isAsc ? FontWeight.bold : FontWeight.w500,
                            color: isAsc
                                ? const Color(0xFF1E2843)
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: '$sortField|DESC',
                    height: 36,
                    child: Row(
                      children: [
                        Icon(
                          Icons.arrow_downward,
                          size: 15,
                          color: isDesc
                              ? const Color(0xFF1E2843)
                              : Colors.grey.shade600,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Descending (Z-A)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                isDesc ? FontWeight.bold : FontWeight.w500,
                            color: isDesc
                                ? const Color(0xFF1E2843)
                                : const Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isCurrentSort)
                    const PopupMenuItem(
                      value: 'id|DESC',
                      height: 36,
                      child: Row(
                        children: [
                          Icon(Icons.refresh, size: 15, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'Default Order',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.0),
                  child: Icon(
                    Icons.filter_list,
                    size: 18,
                    color:
                        isCurrentSort ? const Color(0xFF60A5FA) : Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
