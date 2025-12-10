import 'package:flutter/material.dart';
import '../models/tab_model.dart';
import '../services/database_service.dart';
import '../constants/colors.dart';
import '../constants/app_strings.dart';
import '../services/scraper_service.dart';
import 'playlist_utils.dart';

class SwipeablePlaylistCard extends StatefulWidget {
  final TabModel tab;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isLikedSongsPlaylist;
  final bool allowDelete;

  const SwipeablePlaylistCard({
    super.key,
    required this.tab,
    required this.onTap,
    required this.onDelete,
    this.isLikedSongsPlaylist = false,
    this.allowDelete = true,
  });

  @override
  State<SwipeablePlaylistCard> createState() => _SwipeablePlaylistCardState();
}

class _SwipeablePlaylistCardState extends State<SwipeablePlaylistCard> with SingleTickerProviderStateMixin {
  double _dragExtent = 0;
  bool _isSaved = false;
  bool _isLocked = false;
  int _swipeDirection = 0; // 0: neutral, 1: right (positive), -1: left (negative)
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _checkIfSaved();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkIfSaved() async {
    final savedTab = await DatabaseService.instance.getTab(widget.tab.id);
    if (mounted) {
      setState(() {
        _isSaved = savedTab != null && savedTab.isFavorite;
      });
    }
  }

  void _handleDragStart(DragStartDetails details) {
    // Initialize direction based on current state
    if (_dragExtent > 0) {
      _swipeDirection = 1;
    } else if (_dragExtent < 0) {
      _swipeDirection = -1;
    } else {
      _swipeDirection = 0;
    }
  }

  void _handleDragUpdate(DragUpdateDetails details, double maxWidth) {
    setState(() {
      final double delta = details.primaryDelta ?? 0;
      
      // Determine direction if currently neutral
      if (_swipeDirection == 0 && delta != 0) {
        _swipeDirection = delta > 0 ? 1 : -1;
      }
      
      double newExtent = _dragExtent + delta;
      
      // Enforce direction constraints
      if (_swipeDirection == 1) {
        // Swiping right (revealing left actions) - keep positive
        newExtent = newExtent.clamp(0.0, maxWidth * 0.4);
      } else if (_swipeDirection == -1) {
        // Swiping left (revealing right actions) - keep negative
        if (widget.allowDelete) {
          newExtent = newExtent.clamp(-maxWidth * 0.25, 0.0);
        } else {
          newExtent = 0.0;
        }
      }
      
      _dragExtent = newExtent;
      
      // Unlock if dragged back near zero
      if (_isLocked && _dragExtent.abs() < 5.0) {
        _isLocked = false;
      }
    });
  }

  void _handleDragEnd(DragEndDetails details, double maxWidth) {
    if (_dragExtent > maxWidth * 0.12) {
      // Lock at 35% for left actions
      _animateToPosition(maxWidth * 0.35);
      setState(() => _isLocked = true);
    } else if (_dragExtent < -maxWidth * 0.1 && widget.allowDelete) {
      // Lock at -20% for delete
      _animateToPosition(-maxWidth * 0.2);
      setState(() => _isLocked = true);
    } else {
      // Animate back to 0
      _animateToPosition(0);
      setState(() => _isLocked = false);
    }
  }

  void _animateToPosition(double target) {
    final start = _dragExtent;
    _animationController.reset();
    _animationController.forward();
    
    _animation.addListener(() {
      setState(() {
        _dragExtent = start + (_animation.value * (target - start));
      });
    });
  }

  void _resetSwipe() {
    _animateToPosition(0);
    setState(() => _isLocked = false);
  }

  void _handleDelete() {
    widget.onDelete();
    _resetSwipe();
  }



  Future<void> _toggleSave() async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    if (_isSaved) {
      await DatabaseService.instance.deleteTab(widget.tab.id);
      setState(() => _isSaved = false);
      if (mounted) {
        scaffoldMessenger.clearSnackBars();
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(AppStrings.songRemovedFromLiked(widget.tab.title)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else {
      // Check if we need to download content
      TabModel tabToSave = widget.tab;
      
      if (widget.tab.content == null || widget.tab.content!.isEmpty) {
        // Show downloading message
        if (mounted) {
          scaffoldMessenger.clearSnackBars();
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text(AppStrings.downloadingForOffline(widget.tab.title)),
              duration: const Duration(seconds: 3),
            ),
          );
        }
        
        try {
          // Fetch content based on source
          final scraper = ScraperService();
          final content = widget.tab.source == 'supermusic'
              ? await scraper.fetchSupermusicContent(widget.tab.url)
              : await scraper.fetchTabContent(widget.tab.url);
          
          if (content == null) {
            throw Exception("Content not found");
          }
          
          // Create tab with content
          tabToSave = widget.tab.copyWith(content: content);
        } catch (e) {
          if (mounted) {
            scaffoldMessenger.clearSnackBars();
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(AppStrings.error(e.toString())),
                backgroundColor: Colors.red.withOpacity(0.8),
                duration: const Duration(seconds: 3),
              ),
            );
          }
          _resetSwipe();
          return;
        }
      }
      
      await DatabaseService.instance.saveTab(tabToSave);
      setState(() => _isSaved = true);
      if (mounted) {
        scaffoldMessenger.clearSnackBars();
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text(AppStrings.songSavedToLiked(widget.tab.title)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
    
    _resetSwipe();
  }

  void _addToPlaylist() {
    showAddToPlaylistDialog(context, widget.tab);
    _resetSwipe();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        
        return GestureDetector(
          onHorizontalDragStart: _handleDragStart,
          onHorizontalDragUpdate: (details) => _handleDragUpdate(details, maxWidth),
          onHorizontalDragEnd: (details) => _handleDragEnd(details, maxWidth),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Stack(
              children: [
                // Left background (revealed on right swipe) - Actions
                if (_dragExtent > 0)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF1B4332), // Dark forest green
                            const Color(0xFF2D6A4F), // Medium green tint
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            // Save/Favorite button
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _isLocked ? _toggleSave : null,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _isSaved ? Icons.favorite : Icons.favorite_border,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                            // Subtle divider
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 12),
                              width: 1,
                              height: 30,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.white.withOpacity(0.0),
                                    Colors.white.withOpacity(0.2),
                                    Colors.white.withOpacity(0.0),
                                  ],
                                ),
                              ),
                            ),
                            // Add to Playlist button
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _isLocked ? _addToPlaylist : null,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.playlist_add,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                
                // Right background (revealed on left swipe) - Delete
                if (_dragExtent < 0 && widget.allowDelete)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF5C1919), // Dark crimson
                            const Color(0xFF8B2E2D), // Deep red
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _isLocked ? _handleDelete : null,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                
                // The card itself
                Transform.translate(
                  offset: Offset(_dragExtent, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF12121A), // Darker indigo-black
                          Color(0xFF1E1E2C), // Dark indigo
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          if (_isLocked) {
                            _resetSwipe();
                          } else {
                            widget.onTap();
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              // Album art / Icon
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Theme.of(context).primaryColor.withOpacity(0.8),
                                      Theme.of(context).primaryColor.withOpacity(0.4),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.music_note,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Song info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.tab.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                        fontSize: 15,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${widget.tab.type} • ${widget.tab.artist}',
                                      style: TextStyle(
                                        color: Colors.grey[400],
                                        fontSize: 13,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.star,
                                          size: 12,
                                          color: Colors.amber[700],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${widget.tab.rating}',
                                          style: TextStyle(
                                            color: Colors.grey[400],
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        const Icon(
                                          Icons.how_to_vote,
                                          size: 12,
                                          color: Colors.blue,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${widget.tab.votes}',
                                          style: TextStyle(
                                            color: Colors.grey[400],
                                            fontSize: 11,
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
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
