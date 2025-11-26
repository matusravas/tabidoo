import 'package:flutter/material.dart';
import 'common_search_bar.dart';

class PlaylistStickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double expandedHeight;
  final double collapsedHeight;
  final String title;
  final String stats;
  final VoidCallback? onSearchTap;
  final VoidCallback? onSortTap;
  final VoidCallback? onRenameTap;
  final VoidCallback? onDeleteTap;

  PlaylistStickyHeaderDelegate({
    required this.expandedHeight,
    required this.collapsedHeight,
    required this.title,
    required this.stats,
    this.onSearchTap,
    this.onSortTap,
    this.onRenameTap,
    this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final double shrinkPercentage = shrinkOffset / (maxExtent - minExtent);
    final double opacity = (1 - shrinkPercentage).clamp(0.0, 1.0);
    
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E1E1E), Color(0xFF000000)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Title and Stats (Centered vertically in expanded space)
            Positioned.fill(
              top: 70, // Start below search bar
              child: Opacity(
                opacity: opacity,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, -shrinkOffset * 0.5),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          stats,
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            // Search bar and Actions
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: onSearchTap,
                      child: AbsorbPointer(
                        absorbing: true,
                        child: CommonSearchBar(
                          hintText: 'Find in playlist',
                          readOnly: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.sort, color: Colors.white),
                    onPressed: onSortTap,
                    tooltip: 'Sort by',
                  ),
                  if (onRenameTap != null || onDeleteTap != null)
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.white),
                      color: const Color(0xFF2C2C2C),
                      onSelected: (value) {
                        if (value == 'rename') {
                          onRenameTap?.call();
                        } else if (value == 'delete') {
                          onDeleteTap?.call();
                        }
                      },
                      itemBuilder: (context) => [
                        if (onRenameTap != null)
                          const PopupMenuItem(
                            value: 'rename',
                            child: Row(
                              children: [
                                Icon(Icons.edit, color: Colors.white, size: 20),
                                SizedBox(width: 12),
                                Text('Rename', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        if (onDeleteTap != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red, size: 20),
                                SizedBox(width: 12),
                                Text('Delete', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  double get maxExtent => expandedHeight;

  @override
  double get minExtent => collapsedHeight;

  @override
  bool shouldRebuild(covariant PlaylistStickyHeaderDelegate oldDelegate) {
    return oldDelegate.title != title ||
        oldDelegate.stats != stats;
  }
}
