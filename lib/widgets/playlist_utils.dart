import 'package:flutter/material.dart';
import '../models/tab_model.dart';
import '../services/database_service.dart';
import '../services/scraper_service.dart';
import '../constants/colors.dart';
import '../constants/app_strings.dart';

void showAddToPlaylistDialog(BuildContext context, TabModel tab) async {
  // Dismiss keyboard if open
  FocusManager.instance.primaryFocus?.unfocus();

  // Fetch playlists
  final allPlaylists = await DatabaseService.instance.getPlaylists();
  final containingPlaylistIds = await DatabaseService.instance.getPlaylistsContainingTab(tab.id);
  
  // Filter playlists
  final availablePlaylists = allPlaylists.where((p) => !containingPlaylistIds.contains(p.id)).toList();

  if (!context.mounted) return;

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
              AppStrings.addToPlaylist,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 16),
            if (availablePlaylists.isEmpty && allPlaylists.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(AppStrings.alreadyInAllPlaylists, style: const TextStyle(color: Colors.grey)),
              )
            else if (allPlaylists.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(AppStrings.noPlaylistsCreated, style: const TextStyle(color: Colors.grey)),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                itemCount: availablePlaylists.length,
                itemBuilder: (context, index) {
                  final playlist = availablePlaylists[index];
                  return ListTile(
                    leading: const Icon(Icons.playlist_add, color: Colors.white),
                    title: Text(playlist.name, style: const TextStyle(color: Colors.white)),
                    onTap: () async {
                      // Capture context before async gap
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      Navigator.pop(context); // Close dialog first

                      try {
                        TabModel tabToAdd = tab;
                        // Fetch content if missing
                        if (tab.content == null || tab.content!.isEmpty) {
                          final scraper = ScraperService();
                          final content = await scraper.fetchTabContent(tab.url);
                          if (content != null) {
                            tabToAdd = tab.copyWith(content: content);
                          }
                        }
                        
                        await DatabaseService.instance.addTabToPlaylist(playlist.id, tabToAdd);
                        
                        scaffoldMessenger.clearSnackBars();
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text(AppStrings.songAddedToPlaylist(tab.title, playlist.name)),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      } catch (e) {
                        scaffoldMessenger.clearSnackBars();
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                            content: Text(AppStrings.error(e.toString())),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    },
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.add, color: Colors.green),
              title: Text(AppStrings.createNewPlaylist, style: const TextStyle(color: Colors.green)),
              onTap: () {
                Navigator.pop(context);
                _showCreatePlaylistDialog(context, tab);
              },
            ),
          ],
        ),
      );
    },
  );
}

void _showCreatePlaylistDialog(BuildContext context, TabModel tab) {
  final controller = TextEditingController();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF2C2C2C),
      title: Text(AppStrings.newPlaylist, style: const TextStyle(color: Colors.white)),
      content: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: AppStrings.playlistNameHint,
          hintStyle: const TextStyle(color: Colors.grey),
          enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey)),
          focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(AppStrings.cancel),
        ),
        TextButton(
          onPressed: () async {
            if (controller.text.isNotEmpty) {
              // Capture context before async gap
              final scaffoldMessenger = ScaffoldMessenger.of(context);
              Navigator.pop(context); // Close dialog
              
              try {
                final id = await DatabaseService.instance.createPlaylist(controller.text);
                
                TabModel tabToAdd = tab;
                // Fetch content if missing
                if (tab.content == null || tab.content!.isEmpty) {
                  final scraper = ScraperService();
                  final content = await scraper.fetchTabContent(tab.url);
                  if (content != null) {
                    tabToAdd = tab.copyWith(content: content);
                  }
                }

                await DatabaseService.instance.addTabToPlaylist(id, tabToAdd);
                
                scaffoldMessenger.clearSnackBars();
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(AppStrings.songAddedToPlaylist(tab.title, controller.text)),
                    duration: const Duration(seconds: 3),
                  ),
                );
              } catch (e) {
                scaffoldMessenger.clearSnackBars();
                scaffoldMessenger.showSnackBar(
                  SnackBar(
                    content: Text(AppStrings.error(e.toString())),
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            }
          },
          child: Text(AppStrings.create, style: const TextStyle(color: AppColors.primary)),
        ),
      ],
    ),
  );
}
