import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'common_search_bar.dart';

class HomeStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double expandedHeight;
  final double collapsedHeight;
  final TextEditingController searchController;
  final Function(String) onSearchChanged;
  final VoidCallback? onClearSearch;
  final VoidCallback? onSearchTap;
  final Widget statsWidget;
  final Widget toggleWidget;
  final bool showStats;

  HomeStickyHeaderDelegate({
    required this.expandedHeight,
    required this.collapsedHeight,
    required this.searchController,
    required this.onSearchChanged,
    this.onClearSearch,
    this.onSearchTap,
    required this.statsWidget,
    required this.toggleWidget,
    required this.showStats,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final double shrinkPercentage = shrinkOffset / (maxExtent - minExtent);
    final double opacity = (1 - shrinkPercentage).clamp(0.0, 1.0);
    final double backgroundOpacity = 1.0 - (shrinkPercentage * 0.7);
    
    return Container(
      color: const Color(0xFF000000),
      child: SafeArea(
        bottom: false,
        child: Container(
          decoration: BoxDecoration(
            color: Color(0xFF0A0A0A).withOpacity(backgroundOpacity),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24 * (1 - shrinkPercentage * 0.5)),
              bottomRight: Radius.circular(24 * (1 - shrinkPercentage * 0.5)),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Stats and toggle section (Centered vertically)
              if (showStats)
                Positioned.fill(
                  top: 80, // Start below search bar
                  child: Opacity(
                    opacity: opacity,
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(0, -shrinkOffset * 0.5),
                        child: statsWidget,
                      ),
                    ),
                  ),
                ),
              
              // Search bar - tappable
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: GestureDetector(
                  onTap: onSearchTap,
                  child: AbsorbPointer(
                    absorbing: true, // Always absorb since we navigate on tap
                    child: CommonSearchBar(
                      hintText: 'What do you want to play?',
                      readOnly: true,
                      onClear: () {}, // Dummy callback
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  double get maxExtent => showStats ? expandedHeight : collapsedHeight;

  @override
  double get minExtent => collapsedHeight;

  @override
  bool shouldRebuild(covariant HomeStickyHeaderDelegate oldDelegate) {
    return oldDelegate.showStats != showStats ||
        oldDelegate.expandedHeight != expandedHeight ||
        oldDelegate.searchController != searchController;
  }

  @override
  OverScrollHeaderStretchConfiguration get stretchConfiguration =>
      OverScrollHeaderStretchConfiguration();
}
