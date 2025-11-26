import 'package:flutter/material.dart';
import '../models/tab_model.dart';
import '../models/playlist_model.dart';
import '../services/scraper_service.dart';
import '../services/database_service.dart';
import '../widgets/tab_content_widget.dart';

class TabViewScreen extends StatefulWidget {
  final TabModel tab;

  const TabViewScreen({super.key, required this.tab});

  @override
  State<TabViewScreen> createState() => _TabViewScreenState();
}

class _TabViewScreenState extends State<TabViewScreen> {
  String? _content;
  bool _isLoading = true;
  bool _isSaved = false;
  double _fontSize = 14.0;

  @override
  void initState() {
    super.initState();
    _checkIfSaved(); // This will load from DB first, then network if needed
  }

  Future<void> _checkIfSaved() async {
    final savedTab = await DatabaseService.instance.getTab(widget.tab.id);
    if (mounted) {
      setState(() {
        _isSaved = savedTab != null && savedTab.isFavorite;
        if (savedTab?.content != null) {
          _content = savedTab!.content;
          _isLoading = false;
        }
      });
    }
    
    // Record that this tab was played/opened
    await DatabaseService.instance.recordTabPlay(widget.tab.id);
    
    // If we have content from DB, don't try to fetch from network
    if (_content != null) {
      return;
    }
    
    // If no content in DB, try to fetch from network
    await _loadContent();
  }

  Future<void> _loadContent() async {
    // If content is already loaded (from DB), skip network fetch
    if (_content != null) return;

    try {
      final content = await ScraperService().fetchTabContent(widget.tab.url);
      if (mounted) {
        setState(() {
          _content = content;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading content: $e')),
        );
      }
    }
  }

  Future<void> _toggleSave() async {
    if (_isSaved) {
      await DatabaseService.instance.deleteTab(widget.tab.id);
      setState(() => _isSaved = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from saved songs')),
        );
      }
    } else {
      // If content is still loading, wait for it
      if (_isLoading) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please wait for the tab to load...')),
        );
        return;
      }
      
      // If content failed to load, try loading it again
      if (_content == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Loading tab content...')),
        );
        await _loadContent();
        
        // Check if it loaded successfully
        if (_content == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load tab content. Please try again.'),
              backgroundColor: Colors.black.withOpacity(0.8),
            ),
          );
          return;
        }
      }
      
      // Now save with content
      final tabToSave = TabModel(
        id: widget.tab.id,
        title: widget.tab.title,
        artist: widget.tab.artist,
        url: widget.tab.url,
        type: widget.tab.type,
        rating: widget.tab.rating,
        votes: widget.tab.votes,
        content: _content,
      );
      
      await DatabaseService.instance.saveTab(tabToSave);
      setState(() => _isSaved = true);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.tab.title} saved to Liked songs'),
            backgroundColor: Colors.black.withOpacity(0.8),
          ),
        );
      }
    }
  }

  void _addToPlaylist() async {
    // First, ensure the tab is saved to the database with content
    // Ensure content is loaded before adding to playlist
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please wait for the tab to load...'),
          backgroundColor: Colors.black.withOpacity(0.8),
        ),
      );
      return;
    }
    
    if (_content == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: Tab content not available'),
          backgroundColor: Colors.black.withOpacity(0.8),
        ),
      );
      return;
    }

    // Create a tab model with content to pass to addTabToPlaylist
    final tabWithContent = TabModel(
      id: widget.tab.id,
      title: widget.tab.title,
      artist: widget.tab.artist,
      url: widget.tab.url,
      type: widget.tab.type,
      rating: widget.tab.rating,
      votes: widget.tab.votes,
      content: _content,
      isFavorite: _isSaved,
    );

    final playlists = await DatabaseService.instance.getPlaylists();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add to Playlist',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              if (playlists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('No playlists created yet.', style: TextStyle(color: Colors.grey)),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  itemCount: playlists.length,
                  itemBuilder: (context, index) {
                    final playlist = playlists[index];
                    return ListTile(
                      leading: const Icon(Icons.playlist_add, color: Colors.white),
                      title: Text(playlist.name, style: const TextStyle(color: Colors.white)),
                      onTap: () async {
                        await DatabaseService.instance.addTabToPlaylist(playlist.id, tabWithContent);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('${widget.tab.title} added to ${playlist.name}')),
                          );
                        }
                      },
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.add, color: Colors.green),
                title: const Text('Create New Playlist', style: TextStyle(color: Colors.green)),
                onTap: () {
                  Navigator.pop(context);
                  _showCreatePlaylistDialog();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCreatePlaylistDialog() async {
    // Ensure the tab is saved first
    // Ensure content is loaded
    if (_isLoading) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please wait for the tab to load...'),
          backgroundColor: Colors.black.withOpacity(0.8),
        ),
      );
      return;
    }
    
    if (_content == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: Tab content not available'),
          backgroundColor: Colors.black.withOpacity(0.8),
        ),
      );
      return;
    }

    // Create a tab model with content
    final tabWithContent = TabModel(
      id: widget.tab.id,
      title: widget.tab.title,
      artist: widget.tab.artist,
      url: widget.tab.url,
      type: widget.tab.type,
      rating: widget.tab.rating,
      votes: widget.tab.votes,
      content: _content,
      isFavorite: _isSaved,
    );

    final controller = TextEditingController();
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text('New Playlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Playlist Name',
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                print('Creating playlist: ${controller.text}');
                final id = await DatabaseService.instance.createPlaylist(controller.text);
                print('Playlist created with id: $id');
                
                // Add a small delay to ensure the playlist is fully committed
                await Future.delayed(const Duration(milliseconds: 100));
                
                print('Adding tab ${widget.tab.id} to playlist $id');
                await DatabaseService.instance.addTabToPlaylist(id, tabWithContent);
                print('Tab added to playlist');
                
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Created "${controller.text}" and added song'),
                      backgroundColor: Colors.black.withOpacity(0.8),
                    ),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF121212), Color(0xFF000000)],
          ),
        ),
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              backgroundColor: const Color(0xFF121212),
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: true,
                titlePadding: const EdgeInsets.only(bottom: 16),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      widget.tab.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.tab.artist,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        shadows: const [Shadow(color: Colors.black, blurRadius: 10)],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
                background: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Theme.of(context).primaryColor.withOpacity(0.3),
                            const Color(0xFF121212),
                          ],
                        ),
                      ),
                    ),
                    Center(
                      child: Icon(Icons.music_note, size: 80, color: Colors.white.withOpacity(0.1)),
                    ),
                  ],
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(_isSaved ? Icons.favorite : Icons.favorite_border),
                  color: _isSaved ? Theme.of(context).primaryColor : Colors.white,
                  onPressed: _toggleSave,
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  color: const Color(0xFF2C2C2C),
                  onSelected: (value) async {
                    if (value == 'add_playlist') {
                      _addToPlaylist();
                    } else if (value == 'remove_library') {
                      if (_isSaved) {
                        await DatabaseService.instance.deleteTab(widget.tab.id);
                        setState(() => _isSaved = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Removed from library')),
                          );
                        }
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'add_playlist',
                      child: Row(
                        children: [
                          Icon(Icons.playlist_add, color: Colors.white, size: 20),
                          SizedBox(width: 12),
                          Text('Add to playlist', style: TextStyle(color: Colors.white)),
                        ],
                      ),
                    ),
                    if (_isSaved)
                      const PopupMenuItem(
                        value: 'remove_library',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red, size: 20),
                            SizedBox(width: 12),
                            Text('Remove from library', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Type: ${widget.tab.type}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star, color: Colors.amber, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${widget.tab.rating} (${widget.tab.votes})',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(color: Colors.grey),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, color: Colors.white),
                            onPressed: () => setState(() => _fontSize = (_fontSize - 1).clamp(10.0, 30.0)),
                          ),
                          Text('Size: ${_fontSize.toInt()}', style: const TextStyle(color: Colors.white)),
                          IconButton(
                            icon: const Icon(Icons.add, color: Colors.white),
                            onPressed: () => setState(() => _fontSize = (_fontSize + 1).clamp(10.0, 30.0)),
                          ),
                        ],
                      ),
                      if (_content != null)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E1E),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TabContentWidget(
                            content: _content!,
                            fontSize: _fontSize,
                          ),
                        )
                      else
                        const Center(child: Text('Failed to load tab content')),
                      const SizedBox(height: 50),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

