import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/tab_model.dart';
import '../models/playlist_model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tabs_v5.db'); // Updated with source field
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE tabs (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        url TEXT NOT NULL,
        type TEXT NOT NULL,
        rating REAL,
        votes INTEGER,
        content TEXT,
        is_favorite INTEGER DEFAULT 0,
        created_at INTEGER NOT NULL,
        source TEXT DEFAULT 'ultimate'
      )
    ''');
    
    await db.execute('''
      CREATE TABLE playlists (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE playlist_songs (
        playlist_id INTEGER,
        tab_id TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (playlist_id) REFERENCES playlists (id),
        FOREIGN KEY (tab_id) REFERENCES tabs (id),
        PRIMARY KEY (playlist_id, tab_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE tab_plays (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tab_id TEXT NOT NULL,
        played_at INTEGER NOT NULL,
        FOREIGN KEY (tab_id) REFERENCES tabs (id)
      )
    ''');
  }

  Future<void> saveTab(TabModel tab) async {
    final db = await instance.database;
    // Set is_favorite to 1 when saving explicitly
    final map = tab.toMap();
    map['is_favorite'] = 1;
    map['created_at'] = DateTime.now().millisecondsSinceEpoch;
    await db.insert('tabs', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<TabModel?> getTab(String id) async {
    final db = await instance.database;
    final maps = await db.query(
      'tabs',
      columns: null,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      return TabModel.fromMap(maps.first);
    } else {
      return null;
    }
  }

  Future<List<TabModel>> getSavedTabs() async {
    final db = await instance.database;
    // Only return tabs that are explicitly marked as favorites, ordered by date added (newest first)
    final result = await db.query('tabs', where: 'is_favorite = 1', orderBy: 'created_at DESC');
    return result.map((json) => TabModel.fromMap(json)).toList();
  }

  Future<Set<String>> getFavoriteTabIds() async {
    final db = await instance.database;
    final result = await db.query(
      'tabs',
      columns: ['id'],
      where: 'is_favorite = 1',
    );
    return result.map((row) => row['id'] as String).toSet();
  }
  
  Future<void> deleteTab(String id) async {
    final db = await instance.database;
    // If it's in a playlist, just unmark as favorite, otherwise delete
    final inPlaylist = await db.rawQuery('SELECT COUNT(*) as count FROM playlist_songs WHERE tab_id = ?', [id]);
    final count = Sqflite.firstIntValue(inPlaylist) ?? 0;
    
    if (count > 0) {
      await db.update('tabs', {'is_favorite': 0}, where: 'id = ?', whereArgs: [id]);
    } else {
      await db.delete('tabs', where: 'id = ?', whereArgs: [id]);
    }
  }

  // Playlist Methods

  Future<int> createPlaylist(String name) async {
    final db = await instance.database;
    return await db.insert('playlists', {
      'name': name,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<void> deletePlaylist(int id) async {
    final db = await instance.database;
    await db.delete('playlists', where: 'id = ?', whereArgs: [id]);
    await db.delete('playlist_songs', where: 'playlist_id = ?', whereArgs: [id]);
    
    // Cleanup tabs that are not favorites and not in any other playlist
    // This is a bit complex, so for now we'll leave them as cached
  }

  Future<void> renamePlaylist(int id, String newName) async {
    final db = await instance.database;
    await db.update('playlists', {'name': newName}, where: 'id = ?', whereArgs: [id]);
  }

  Future<List<PlaylistModel>> getPlaylists() async {
    final db = await instance.database;
    // Query with a subquery to count songs
    final result = await db.rawQuery('''
      SELECT p.*, (SELECT COUNT(*) FROM playlist_songs ps WHERE ps.playlist_id = p.id) as song_count 
      FROM playlists p
      ORDER BY p.created_at DESC
    ''');
    return result.map((json) => PlaylistModel.fromMap(json)).toList();
  }

  Future<void> addTabToPlaylist(int playlistId, TabModel tab) async {
    final db = await instance.database;
    print('Adding tab ${tab.id} to playlist $playlistId');
    
    // Ensure tab is in DB (cached for offline)
    final existing = await getTab(tab.id);
    if (existing == null) {
      // Insert as non-favorite
      final map = tab.toMap();
      map['is_favorite'] = 0;
      map['created_at'] = DateTime.now().millisecondsSinceEpoch;
      await db.insert('tabs', map);
    } else if (existing.content == null && tab.content != null) {
      // Update content if we have it now
      await db.update('tabs', {'content': tab.content}, where: 'id = ?', whereArgs: [tab.id]);
    }
    
    await db.insert('playlist_songs', {
      'playlist_id': playlistId,
      'tab_id': tab.id,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    print('Tab added successfully');
  }

  Future<void> removeTabFromPlaylist(int playlistId, String tabId) async {
    final db = await instance.database;
    await db.delete('playlist_songs', 
      where: 'playlist_id = ? AND tab_id = ?', 
      whereArgs: [playlistId, tabId]);
      
    // Optional: Cleanup tab if not favorite and not in other playlists
  }

  Future<List<TabModel>> getTabsInPlaylist(int playlistId) async {
    final db = await instance.database;
    print('Getting tabs for playlist $playlistId');
    final result = await db.rawQuery('''
      SELECT t.*, ps.created_at as created_at FROM tabs t
      INNER JOIN playlist_songs ps ON t.id = ps.tab_id
      WHERE ps.playlist_id = ?
      ORDER BY ps.created_at DESC
    ''', [playlistId]);
    print('Found ${result.length} tabs in playlist');
    return result.map((json) => TabModel.fromMap(json)).toList();
  }

  Future<List<int>> getPlaylistsContainingTab(String tabId) async {
    final db = await instance.database;
    final result = await db.query(
      'playlist_songs',
      columns: ['playlist_id'],
      where: 'tab_id = ?',
      whereArgs: [tabId],
    );
    return result.map((row) => row['playlist_id'] as int).toList();
  }

  // Tab Play Tracking
  Future<void> recordTabPlay(String tabId) async {
    final db = await instance.database;
    await db.insert('tab_plays', {
      'tab_id': tabId,
      'played_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<List<TabModel>> getMostPlayedTabs({int limit = 5, int? daysAgo}) async {
    final db = await instance.database;
    
    String whereClause = '';
    List<dynamic> whereArgs = [];
    
    if (daysAgo != null) {
      final cutoffTime = DateTime.now().subtract(Duration(days: daysAgo)).millisecondsSinceEpoch;
      whereClause = 'WHERE tp.played_at >= ?';
      whereArgs.add(cutoffTime);
    }
    
    final result = await db.rawQuery('''
      SELECT t.*, COUNT(tp.id) as play_count
      FROM tabs t
      INNER JOIN tab_plays tp ON t.id = tp.tab_id
      $whereClause
      GROUP BY t.id
      ORDER BY play_count DESC, tp.played_at DESC
      LIMIT ?
    ''', [...whereArgs, limit]);
    
    return result.map((json) => TabModel.fromMap(json)).toList();
  }
}
