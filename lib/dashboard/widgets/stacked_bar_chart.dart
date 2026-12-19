import 'package:flutter/material.dart';

class StackedBarChart extends StatelessWidget {
  final List<String> labels;
  final List<Map<String, int>> dataPoints;
  final List<String> activeRoles; // The keys of the roles currently active
  final Map<String, Color> roleColors;
  final double maxY;

  const StackedBarChart({
    super.key,
    required this.labels,
    required this.dataPoints,
    required this.activeRoles,
    required this.roleColors,
    required this.maxY,
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty || dataPoints.isEmpty) {
      return const Center(child: Text('No data available'));
    }

    final double effectiveMaxY = maxY > 0 ? maxY : 500.0;
    // Calculate Y axis steps (e.g. 50, 100, 150... up to max)
    final int step = (effectiveMaxY / 10).ceil();
    final List<int> yAxisLabels = List.generate(
      11,
      (index) => index * step,
    ).reversed.toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartHeight = constraints.maxHeight - 90; // Leave room for X labels (80px + spacing)

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Y Axis
            SizedBox(
              width: 40,
              height: chartHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: yAxisLabels
                    .map(
                      (label) => Text(
                        label.toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(width: 10),
            // Chart Area
            Expanded(
              child: SizedBox(
                height: constraints.maxHeight,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: labels.length,
                  itemBuilder: (context, index) {
                    final label = labels[index];
                    final data = dataPoints[index];
                    
                    // Filter data by active roles
                    final filteredData = <String, int>{};
                    for (final role in activeRoles) {
                      filteredData[role] = data[role] ?? 0;
                    }
                    
                    final totalValue = filteredData.values.fold(0, (sum, val) => sum + val);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Bar stack
                          SizedBox(
                            height: chartHeight,
                            width: 24,
                            child: Stack(
                              alignment: Alignment.bottomCenter,
                              children: [
                                // Background pill (full height)
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.15),
                                        Colors.white.withValues(alpha: 0.5),
                                      ],
                                      stops: const [0.0, 0.15],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                // Data segments
                                if (totalValue > 0)
                                  _buildBarStack(
                                    filteredData,
                                    totalValue,
                                    chartHeight,
                                    effectiveMaxY,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          // X Axis Label (Rotated)
                          SizedBox(
                            height: 80,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBarStack(
    Map<String, int> data,
    int totalValue,
    double chartHeight,
    double maxY,
  ) {
    // Height of the entire stack based on totalValue relative to maxY
    double stackHeight = (totalValue / maxY) * chartHeight;
    if (stackHeight > chartHeight) stackHeight = chartHeight;

    final List<Widget> segments = [];
    
    // Reverse to build from bottom up (since Column is top-down, we actually build top-down but the visual is bottom-up if we reverse)
    // Actually Column goes top to bottom. If we want players at bottom, they should be last in the Column.
    // The activeRoles list defines the order (e.g. merchandisers top, players bottom).
    final reversedRoles = activeRoles.reversed.toList();
    
    for (int i = 0; i < reversedRoles.length; i++) {
      final role = reversedRoles[i];
      final value = data[role] ?? 0;
      if (value > 0) {
        final flex = value; // We will use flex if we want proportionate within the stack height
        
        segments.add(
          Expanded(
            flex: flex,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: roleColors[role] ?? Colors.grey,
                // Only top segment gets top border radius, only bottom gets bottom (if we wanted strict clipping).
                // Actually, the whole stack can just be clipped.
              ),
              child: Center(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxHeight < 4) return const SizedBox.shrink();
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value.toString(),
                        style: const TextStyle(
                          fontSize: 8,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }
                ),
              ),
            ),
          ),
        );
      }
    }

    return SizedBox(
      height: stackHeight,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Column(
            children: segments,
          ),
          // Total Label at top (black rectangle)
          Positioned(
            top: -12,
            left: -4,
            right: -4,
            child: Container(
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                totalValue.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
