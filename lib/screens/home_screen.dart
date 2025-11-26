import 'package:flutter/material.dart';
import '../widgets/common_search_bar.dart';
import '../models/tab_model.dart';
import '../models/playlist_model.dart';
import '../services/scraper_service.dart';
import '../services/database_service.dart';
import '../constants/colors.dart';
import 'tab_view_screen.dart';
import 'search_screen.dart';
import 'playlist_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScraperService _scraper = ScraperService();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  
  int _savedCount = 0;
  int _playlistCount = 0;
  
  Set<String> _favoriteIds = {};
  List<PlaylistModel> _playlists = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
    _loadFavorites();
    _loadPlaylists();
  }
  
  Future<void> _loadFavorites() async {
    final ids = await DatabaseService.instance.getFavoriteTabIds();
    if (mounted) {
      setState(() {
        _favoriteIds = ids;
      });
    }
  }

  Future<void> _loadPlaylists() async {
    final playlists = await DatabaseService.instance.getPlaylists();
    if (mounted) {
      setState(() {
        _playlists = playlists;
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    final savedTabs = await DatabaseService.instance.getSavedTabs();
    final playlists = await DatabaseService.instance.getPlaylists();
    
    if (mounted) {
      setState(() {
        _savedCount = savedTabs.length;
        _playlistCount = playlists.length;
      });
    }
  }

  Future<void> _showCreatePlaylistDialog() async {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text(
          'Create Playlist',
          style: TextStyle(color: Colors.white),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Playlist name',
            hintStyle: TextStyle(color: Colors.grey[600]),
            filled: true,
            fillColor: const Color(0xFF2C2C2C),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[400])),
          ),
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await DatabaseService.instance.createPlaylist(name);
                if (!mounted) return;
                Navigator.pop(context);
                _loadStats();
                _loadPlaylists();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Created "$name"'),
                    backgroundColor: Colors.black.withOpacity(0.8),
                    duration: const Duration(milliseconds: 800),
                  ),
                );
              }
            },
            child: const Text('Create', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E1E1E), Color(0xFF000000)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: CommonSearchBar(
                  controller: _searchController,
                  hintText: 'What do you want to play?',
                  readOnly: true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SearchScreen(),
                      ),
                    ).then((_) {
                      _loadStats();
                      _loadFavorites();
                      _loadPlaylists();
                    });
                  },
                ),
              ),
              Expanded(
                child: _buildPlaylistsList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylistsList() {
    // Always show "Liked Songs" as the first item
    final likedSongsPlaylist = PlaylistModel(
      id: -1,
      name: 'Liked Songs',
      songCount: _savedCount,
    );

    final allPlaylists = [likedSongsPlaylist, ..._playlists];

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: allPlaylists.length,
      itemBuilder: (context, index) {
        return _buildPlaylistItem(allPlaylists[index]);
      },
    );
  }

  Widget _buildPlaylistItem(PlaylistModel playlist) {
    final isLikedSongs = playlist.id == -1;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PlaylistDetailScreen(playlist: playlist),
            ),
          ).then((_) {
            _loadStats();
            _loadFavorites();
            _loadPlaylists();
          });
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isLikedSongs
                  ? [
                      AppColors.primary.withOpacity(0.3),
                      AppColors.primary.withOpacity(0.1),
                    ]
                  : [
                      const Color(0xFF0A0A0A),
                      const Color(0xFF15151F),
                    ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isLikedSongs
                      ? AppColors.primary.withOpacity(0.2)
                      : const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isLikedSongs ? Icons.favorite : Icons.playlist_play,
                  color: isLikedSongs ? AppColors.primary : Colors.purpleAccent,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      playlist.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${playlist.songCount} song${playlist.songCount == 1 ? '' : 's'}',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
