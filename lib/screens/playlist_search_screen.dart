import 'package:flutter/material.dart';
import '../models/tab_model.dart';
import '../models/playlist_model.dart';
import '../widgets/common_search_bar.dart';
import 'tab_view_screen.dart';
import '../constants/colors.dart';

class PlaylistSearchScreen extends StatefulWidget {
  final PlaylistModel playlist;
  final List<TabModel> songs;

  const PlaylistSearchScreen({
    super.key,
    required this.playlist,
    required this.songs,
  });

  @override
  State<PlaylistSearchScreen> createState() => _PlaylistSearchScreenState();
}

class _PlaylistSearchScreenState extends State<PlaylistSearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<TabModel> _filteredSongs = [];

  @override
  void initState() {
    super.initState();
    _filteredSongs = widget.songs;
  }

  void _filterSongs(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredSongs = widget.songs;
      });
      return;
    }

    final lowerQuery = query.toLowerCase();
    setState(() {
      _filteredSongs = widget.songs.where((song) {
        return song.title.toLowerCase().contains(lowerQuery) ||
            song.artist.toLowerCase().contains(lowerQuery);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  autofocus: true,
                  hintText: 'Find in ${widget.playlist.name}',
                  onChanged: _filterSongs,
                  alwaysShowClear: true,
                  onClear: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredSongs.length,
                  itemBuilder: (context, index) {
                    final tab = _filteredSongs[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0A0A0A),
                            Color(0xFF15151F),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: Container(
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
                          child: const Icon(Icons.music_note, color: Colors.white),
                        ),
                        title: Text(tab.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tab.artist, style: const TextStyle(color: Colors.grey)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.star, size: 14, color: Colors.amber[700]),
                                const SizedBox(width: 4),
                                Text('${tab.rating}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                const SizedBox(width: 12),
                                const Icon(Icons.how_to_vote, size: 14, color: AppColors.info),
                                const SizedBox(width: 4),
                                Text('${tab.votes}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TabViewScreen(tab: tab),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
