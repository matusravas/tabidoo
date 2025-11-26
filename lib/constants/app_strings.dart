import '../services/localization_service.dart';

class AppStrings {
  // Snackbar Messages
  static String songSavedToLiked(String songTitle) => 
      LocalizationService.instance.getString('songSavedToLiked', args: {'songTitle': songTitle});
  
  static String songRemovedFromLiked(String songTitle) => 
      LocalizationService.instance.getString('songRemovedFromLiked', args: {'songTitle': songTitle});
  
  static String songAddedToPlaylist(String songTitle, String playlistName) => 
      LocalizationService.instance.getString('songAddedToPlaylist', args: {'songTitle': songTitle, 'playlistName': playlistName});
  
  static String songRemovedFromPlaylist(String songTitle, String playlistName) => 
      LocalizationService.instance.getString('songRemovedFromPlaylist', args: {'songTitle': songTitle, 'playlistName': playlistName});
  
  static String playlistRenamed(String newName) => 
      LocalizationService.instance.getString('playlistRenamed', args: {'newName': newName});
  
  static String playlistDeleted(String name) => 
      LocalizationService.instance.getString('playlistDeleted', args: {'name': name});
  
  static String error(String message) => 
      LocalizationService.instance.getString('error', args: {'message': message});
  
  // Dialog Titles & Actions
  static String get addToPlaylist => LocalizationService.instance.getString('addToPlaylist');
  static String get createNewPlaylist => LocalizationService.instance.getString('createNewPlaylist');
  static String get newPlaylist => LocalizationService.instance.getString('newPlaylist');
  static String get playlistNameHint => LocalizationService.instance.getString('playlistNameHint');
  static String get cancel => LocalizationService.instance.getString('cancel');
  static String get create => LocalizationService.instance.getString('create');
  static String get rename => LocalizationService.instance.getString('rename');
  static String get delete => LocalizationService.instance.getString('delete');
  static String get remove => LocalizationService.instance.getString('remove');
  static String get removeSongTitle => LocalizationService.instance.getString('removeSongTitle');
  
  static String removeSongFromLiked(String songTitle) => 
      LocalizationService.instance.getString('removeSongFromLiked', args: {'songTitle': songTitle});
  
  static String removeSongFromPlaylist(String songTitle) => 
      LocalizationService.instance.getString('removeSongFromPlaylist', args: {'songTitle': songTitle});
  
  // Search & Empty States
  static String get searchSongsHint => LocalizationService.instance.getString('searchSongsHint');
  static String get noResultsFound => LocalizationService.instance.getString('noResultsFound');
  static String get noSongsInPlaylist => LocalizationService.instance.getString('noSongsInPlaylist');
  static String get alreadyInAllPlaylists => LocalizationService.instance.getString('alreadyInAllPlaylists');
  static String get noPlaylistsCreated => LocalizationService.instance.getString('noPlaylistsCreated');

  // New strings
  static String downloadingForOffline(String songTitle) => 
      LocalizationService.instance.getString('downloadingForOffline', args: {'songTitle': songTitle});
  static String savedToLibrary(String songTitle) => 
      LocalizationService.instance.getString('savedToLibrary', args: {'songTitle': songTitle});
  static String removedFromLibrary(String songTitle) => 
      LocalizationService.instance.getString('removedFromLibrary', args: {'songTitle': songTitle});

  static String get searchHint => LocalizationService.instance.getString('searchHint');
  static String get findYourFavoriteSongs => LocalizationService.instance.getString('findYourFavoriteSongs');
  static String get searchDescription => LocalizationService.instance.getString('searchDescription');
  static String get tryDifferentKeywords => LocalizationService.instance.getString('tryDifferentKeywords');
}
