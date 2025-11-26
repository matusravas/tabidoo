import 'package:flutter/material.dart';
import '../models/tab_model.dart';
import '../models/playlist_model.dart';
import '../services/database_service.dart';
import '../constants/colors.dart';
import 'tab_view_screen.dart';
import '../widgets/swipeable_playlist_card.dart';
import '../constants/app_strings.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final PlaylistModel playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  List<TabModel> _songs = [];
  List<TabModel> _filteredSongs = [];
  bool _isLoading = true;
  String _sortBy = 'date';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSongs() async {
    setState(() => _isLoading = true);
    List<TabModel> songs;
    if (widget.playlist.id == -1) {
      songs = await DatabaseService.instance.getSavedTabs();
    } else {
      songs = await DatabaseService.instance.getTabsInPlaylist(widget.playlist.id);
    }
    
    if (mounted) {
      setState(() {
        _songs = _sortSongs(songs, _sortBy);
        _filteredSongs = _getFilteredList(_songs, _searchController.text);
        _isLoading = false;
      });
    }
  }

  List<TabModel> _sortSongs(List<TabModel> songs, String criteria) {
    final sortedSongs = List<TabModel>.from(songs);
    switch (criteria) {
      case 'title':
        sortedSongs.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'artist':
        sortedSongs.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        break;
      case 'rating':
        sortedSongs.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'votes':
        sortedSongs.sort((a, b) => b.votes.compareTo(a.votes));
        break;
      case 'date':
      default:
        sortedSongs.sort((a, b) {
          int cmp = b.createdAt.compareTo(a.createdAt);
          if (cmp == 0) {
            return a.title.toLowerCase().compareTo(b.title.toLowerCase());
          }
          return cmp;
        });
        break;
    }
    return sortedSongs;
  }

  List<TabModel> _getFilteredList(List<TabModel> source, String query) {
    if (query.isEmpty) return source;
    final lowerQuery = query.toLowerCase();
    return source.where((song) {
      return song.title.toLowerCase().contains(lowerQuery) ||
          song.artist.toLowerCase().contains(lowerQuery);
    }).toList();
  }

  void _filterSongs(String query) {
    setState(() {
      _filteredSongs = _getFilteredList(_songs, query);
    });
  }

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) {
        _searchController.clear();
        _filteredSongs = _songs;
      }
    });
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          Text('Sort By', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
          const SizedBox(height: 16),
          _buildSortOption('Date Added', 'date'),
          _buildSortOption('Title', 'title'),
          _buildSortOption('Artist', 'artist'),
          _buildSortOption('Rating', 'rating'),
          _buildSortOption('Votes', 'votes'),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSortOption(String label, String value) {
    return ListTile(
      title: Text(label, style: TextStyle(
        color: _sortBy == value ? Theme.of(context).primaryColor : Colors.white,
        fontWeight: _sortBy == value ? FontWeight.bold : FontWeight.normal,
      )),
      trailing: _sortBy == value ? Icon(Icons.check, color: Theme.of(context).primaryColor) : null,
      onTap: () {
        setState(() {
          _sortBy = value;
          _songs = _sortSongs(_songs, value);
          _filteredSongs = _getFilteredList(_songs, _searchController.text);
        });
        Navigator.pop(context);
      },
    );
  }

  void _showRenameDialog() {
    final controller = TextEditingController(text: widget.playlist.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text('Rename Playlist', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Playlist Name',
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty && controller.text != widget.playlist.name) {
                await DatabaseService.instance.renamePlaylist(widget.playlist.id, controller.text);
                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Go back to library screen
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Playlist renamed to "${controller.text}"')),
                  );
                }
              } else {
                Navigator.pop(context);
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _showDeletePlaylistDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text('Delete Playlist', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to delete "${widget.playlist.name}"? This action cannot be undone.',
          style: const TextStyle(color: Colors.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseService.instance.deletePlaylist(widget.playlist.id);
              if (context.mounted) {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Go back to home screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${widget.playlist.name}"'),
                    duration: const Duration(milliseconds: 800),
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        leading: _isSearching ? null : const BackButton(color: Colors.white),
        automaticallyImplyLeading: !_isSearching,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Search songs...',
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.only(left: 16),
                ),
                onChanged: _filterSongs,
              )
            : Text(widget.playlist.name, style: const TextStyle(color: Colors.white)),
        actions: [
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: _toggleSearch,
            )
          else ...[
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: _toggleSearch,
              tooltip: 'Search',
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              color: const Color(0xFF2C2C2C),
              onSelected: (value) {
                if (value == 'rename') {
                  _showRenameDialog();
                } else if (value == 'delete') {
                  _showDeletePlaylistDialog();
                } else if (value == 'sort') {
                  _showSortOptions();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'sort',
                  child: Row(
                    children: [
                      Icon(Icons.sort, color: Colors.white, size: 20),
                      SizedBox(width: 12),
                      Text('Sort by', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                if (widget.playlist.id != -1)
                  const PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: Colors.white, size: 20),
                        SizedBox(width: 12),
                        Text('Rename Playlist', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                if (widget.playlist.id != -1 && _songs.isEmpty)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.white, size: 20),
                        SizedBox(width: 12),
                        Text('Delete Playlist', style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1E1E), Color(0xFF000000)],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _filteredSongs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.music_note, size: 64, color: Colors.grey[800]),
                        const SizedBox(height: 16),
                        Text(
                          _isSearching ? 'No results found' : 'No songs in this playlist',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 80),
                    itemCount: _filteredSongs.length,
                    itemBuilder: (context, index) {
                      final tab = _filteredSongs[index];
                      return SwipeablePlaylistCard(
                        tab: tab,
                        isLikedSongsPlaylist: widget.playlist.id == -1,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TabViewScreen(tab: tab),
                            ),
                          ).then((_) => _loadSongs());
                        },
                        onDelete: () async {
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          if (widget.playlist.id == -1) {
                            await DatabaseService.instance.deleteTab(tab.id);
                            if (context.mounted) {
                              scaffoldMessenger.clearSnackBars();
                              scaffoldMessenger.showSnackBar(
                                SnackBar(
                                  content: Text(AppStrings.songRemovedFromLiked(tab.title)),
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                          } else {
                            await DatabaseService.instance.removeTabFromPlaylist(widget.playlist.id, tab.id);
                            if (context.mounted) {
                              scaffoldMessenger.clearSnackBars();
                              scaffoldMessenger.showSnackBar(
                                SnackBar(
                                  content: Text(AppStrings.songRemovedFromPlaylist(tab.title, widget.playlist.name)),
                                  duration: const Duration(seconds: 3),
                                ),
                              );
                            }
                          }
                          _loadSongs();
                        },
                      );
                    },
                  ),
      ),
    );
  }

}
