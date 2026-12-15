import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BranchSportTabsSection extends StatelessWidget {
  final List<String> branches;
  final List<String> sports;
  final TabController branchController;
  final TabController sportController;
  final ValueChanged<int> onBranchTap;
  final ValueChanged<int> onSportTap;

  const BranchSportTabsSection({
    super.key,
    required this.branches,
    required this.sports,
    required this.branchController,
    required this.sportController,
    required this.onBranchTap,
    required this.onSportTap,
  });

  @override
  Widget build(BuildContext context) {
    if (branches.isEmpty) return const SizedBox.shrink();

    final selectedBranch =
    branches[branchController.index.clamp(0, branches.length - 1)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle("Select Branch"),
        const SizedBox(height: 8),

        Text(
          "Selected: $selectedBranch",
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),

        const SizedBox(height: 10),

        Container(
          decoration: _boxDecoration(),
          child: TabBar(
            controller: branchController,
            isScrollable: true,
            indicatorColor: const Color(0xFF1E40AF),
            labelColor: const Color(0xFF1E40AF),
            unselectedLabelColor: Colors.grey[600],
            labelStyle: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            onTap: onBranchTap,
            tabs: branches.map((b) => Tab(text: b)).toList(),
          ),
        ),

        const SizedBox(height: 22),

        if (sports.isNotEmpty) ...[
          _sectionTitle("Select Sport"),
          const SizedBox(height: 12),

          SizedBox(
            height: 115,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: sports.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final sportName = sports[index];
                final isSelected = sportController.index == index;

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    sportController.animateTo(index);
                    onSportTap(index);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 105,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFEFF6FF)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF1E40AF)
                            : Colors.grey.shade300,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _sportIcon(sportName),
                        const SizedBox(height: 10),
                        Text(
                          sportName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF1E40AF)
                                : Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: Colors.black87,
      ),
    );
  }

  Widget _sportIcon(String sportName) {
    final name = sportName.toLowerCase().trim();

    if (name.contains("basket")) {
      return const Text("🏀", style: TextStyle(fontSize: 34));
    } else if (name.contains("foot")) {
      return const Text("⚽", style: TextStyle(fontSize: 34));
    } else if (name.contains("tennis")) {
      return const Text("🎾", style: TextStyle(fontSize: 34));
    } else if (name.contains("cricket")) {
      return const Text("🏏", style: TextStyle(fontSize: 34));
    } else if (name.contains("badminton")) {
      return const Text("🏸", style: TextStyle(fontSize: 34));
    }

    // Default icon if sport name does not match
    return const Icon(
      Icons.sports,
      size: 34,
      color: Color(0xFF1E40AF),
    );
  }

  BoxDecoration _boxDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          blurRadius: 5,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}