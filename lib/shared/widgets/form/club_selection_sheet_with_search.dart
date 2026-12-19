import 'package:flutter/material.dart';
import 'package:smart_sports/common/models/api_models.dart';

/// Bottom sheet for selecting clubs from an API list, with search.
/// Used in membership plan flows (e.g. Member Priority Booking, Merchandiser Access Clubs).
class ClubSelectionSheetWithSearch extends StatefulWidget {
  final List<Club> clubs;
  final Set<int> initialSelectedIds;
  final void Function(Set<int> selectedIds) onDone;

  const ClubSelectionSheetWithSearch({
    super.key,
    required this.clubs,
    required this.initialSelectedIds,
    required this.onDone,
  });

  @override
  State<ClubSelectionSheetWithSearch> createState() =>
      _ClubSelectionSheetWithSearchState();
}

class _ClubSelectionSheetWithSearchState
    extends State<ClubSelectionSheetWithSearch> {
  late Set<int> _selectedIds;
  late TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<int>.from(widget.initialSelectedIds);
    _searchController = TextEditingController();
    _searchController.addListener(() {
      setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Club> get _filteredClubs {
    final baseList = _searchQuery.isEmpty
        ? widget.clubs
        : widget.clubs
            .where((c) => c.clubName.toLowerCase().contains(_searchQuery))
            .toList();

    if (_searchQuery.isEmpty) {
      final selected = <Club>[];
      final unselected = <Club>[];
      for (final club in baseList) {
        if (club.matchesAny(_selectedIds)) {
          selected.add(club);
        } else {
          unselected.add(club);
        }
      }
      return [...selected, ...unselected];
    }

    return baseList;
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount =
        widget.clubs.where((c) => c.matchesAny(_selectedIds)).length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Clubs',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF22284F),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search clubs...',
                hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 22,
                  color: Color(0xFF475569),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.clear,
                          size: 18,
                          color: Colors.grey,
                        ),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF22284F),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                isDense: true,
                fillColor: Colors.grey[50],
                filled: true,
              ),
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _filteredClubs.isEmpty
                  ? Center(
                      child: Text(
                        _searchQuery.isEmpty
                            ? 'No clubs available'
                            : 'No clubs match "$_searchQuery"',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredClubs.length,
                      itemBuilder: (context, index) {
                        final club = _filteredClubs[index];
                        final isSelected = club.matchesAny(_selectedIds);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF22284F).withValues(
                                    alpha: 0.06,
                                  )
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF22284F)
                                  : Colors.grey.shade200,
                              width: 1,
                            ),
                          ),
                          child: CheckboxListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            title: Text(
                              club.clubName,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFF22284F)
                                    : const Color(0xFF1E293B),
                              ),
                            ),
                            value: isSelected,
                            activeColor: const Color(0xFF22284F),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedIds.add(club.id);
                                } else {
                                  _selectedIds.remove(club.id);
                                  for (final bId in club.branchIds) {
                                    _selectedIds.remove(bId);
                                  }
                                }
                              });
                            },
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                widget.onDone(_selectedIds);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF22284F),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Done${selectedCount == 0 ? '' : ' ($selectedCount selected)'}',
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
