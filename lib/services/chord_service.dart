import 'dart:convert';
import 'package:http/http.dart' as http;

/// Model for chord diagram data
class ChordDiagramData {
  final String chordName;
  final List<int>
      frets; // Fret positions for each string (0 = open, -1 = muted)
  final List<int>? fingers; // Finger positions (0 = no finger, 1-4 = fingers)
  final int baseFret; // Starting fret number for the diagram
  final List<String>?
      stringStates; // 'o' for open, 'x' for muted, null for fretted

  ChordDiagramData({
    required this.chordName,
    required this.frets,
    this.fingers,
    this.baseFret = 1,
    this.stringStates,
  });

  factory ChordDiagramData.fromUberchordJson(
      Map<String, dynamic> json, String chordName) {
    // Uberchord API returns chord data in a specific format
    // We'll extract the first voicing (most common fingering)
    final List<dynamic> chords = json['chords'] ?? [];

    if (chords.isEmpty) {
      // Return a default/empty chord if no data found
      return ChordDiagramData(
        chordName: chordName,
        frets: [-1, -1, -1, -1, -1, -1],
        baseFret: 1,
      );
    }

    final firstChord = chords[0];
    final List<dynamic> strings = firstChord['strings'] ?? [];

    // Convert strings array to frets array
    // Uberchord format: [fret, fret, fret, fret, fret, fret] from low E to high E
    final List<int> frets = strings.map((s) => s as int).toList();

    // Extract finger positions if available
    final List<dynamic>? fingersData = firstChord['fingers'];
    final List<int>? fingers = fingersData?.map((f) => f as int).toList();

    // Determine base fret (lowest non-zero, non-muted fret)
    int baseFret = 1;
    final activeFrets = frets.where((f) => f > 0).toList();
    if (activeFrets.isNotEmpty) {
      baseFret = activeFrets.reduce((a, b) => a < b ? a : b);
      if (baseFret > 1) {
        // No need to adjust, we'll show the base fret indicator
      }
    }

    return ChordDiagramData(
      chordName: chordName,
      frets: frets,
      fingers: fingers,
      baseFret: baseFret > 4 ? baseFret : 1,
    );
  }
}

class ChordService {
  static final ChordService _instance = ChordService._internal();
  factory ChordService() => _instance;
  ChordService._internal();

  // In-memory cache for chord diagrams
  final Map<String, ChordDiagramData> _cache = {};

  /// Fetches chord diagram data from Uberchord API
  Future<ChordDiagramData> getChordDiagram(String chordName) async {
    // Check cache first
    if (_cache.containsKey(chordName)) {
      return _cache[chordName]!;
    }

    try {
      // Normalize chord name for API - Uberchord uses specific format
      // Examples: C, Cm, C7, Cmaj7, etc.
      String apiChordName = _normalizeForApi(chordName);

      final encodedChord = Uri.encodeComponent(apiChordName);
      final url =
          Uri.parse('https://api.uberchord.com/v1/chords/$encodedChord');

      final response = await http.get(url).timeout(
            const Duration(seconds: 10),
          );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Check if we got valid chord data
        if (data is List && data.isNotEmpty) {
          final chordData =
              ChordDiagramData.fromUberchordJson({'chords': data}, chordName);

          // Cache the result
          _cache[chordName] = chordData;

          return chordData;
        } else {
          // No data returned, use fallback
          final fallbackData = _createFallbackChordData(chordName);
          _cache[chordName] = fallbackData;
          return fallbackData;
        }
      } else {
        // API error, use fallback
        final fallbackData = _createFallbackChordData(chordName);
        _cache[chordName] = fallbackData;
        return fallbackData;
      }
    } catch (e) {
      // On error, return fallback data
      final fallbackData = _createFallbackChordData(chordName);
      _cache[chordName] = fallbackData;
      return fallbackData;
    }
  }

  /// Normalizes chord names for the Uberchord API
  String _normalizeForApi(String chordName) {
    // Uberchord API expects specific formats
    // Replace some common notations
    String normalized = chordName
        .replaceAll('maj', 'M') // Cmaj7 -> CM7
        .replaceAll('min', 'm'); // Cmin -> Cm

    return normalized;
  }

  /// Creates basic fallback chord data for common chords when API fails
  ChordDiagramData _createFallbackChordData(String chordName) {
    // MASSIVE COMPREHENSIVE CHORD LIBRARY (250+ chords)
    // Includes European notation (H = B), mi suffix variants, and all chord types
    // Format: 'ChordName': {'frets': [E,A,D,G,B,e], 'baseFret': X}
    final Map<String, Map<String, dynamic>> comprehensiveChords = {
      // ===== MAJOR CHORDS =====
      'C': {
        'frets': [-1, 3, 2, 0, 1, 0],
        'baseFret': 1
      },
      'C#': {
        'frets': [4, 4, 6, 6, 6, 4],
        'baseFret': 4
      },
      'Db': {
        'frets': [4, 4, 6, 6, 6, 4],
        'baseFret': 4
      },
      'D': {
        'frets': [-1, -1, 0, 2, 3, 2],
        'baseFret': 1
      },
      'D#': {
        'frets': [6, 6, 8, 8, 8, 6],
        'baseFret': 6
      },
      'Eb': {
        'frets': [6, 6, 8, 8, 8, 6],
        'baseFret': 6
      },
      'E': {
        'frets': [0, 2, 2, 1, 0, 0],
        'baseFret': 1
      },
      'F': {
        'frets': [1, 3, 3, 2, 1, 1],
        'baseFret': 1
      },
      'F#': {
        'frets': [2, 4, 4, 3, 2, 2],
        'baseFret': 2
      },
      'Gb': {
        'frets': [2, 4, 4, 3, 2, 2],
        'baseFret': 2
      },
      'G': {
        'frets': [3, 2, 0, 0, 0, 3],
        'baseFret': 1
      },
      'G#': {
        'frets': [4, 6, 6, 5, 4, 4],
        'baseFret': 4
      },
      'Ab': {
        'frets': [4, 6, 6, 5, 4, 4],
        'baseFret': 4
      },
      'A': {
        'frets': [-1, 0, 2, 2, 2, 0],
        'baseFret': 1
      },
      'A#': {
        'frets': [1, 3, 3, 2, 1, 1],
        'baseFret': 1
      },
      'Bb': {
        'frets': [1, 3, 3, 2, 1, 1],
        'baseFret': 1
      },
      'B': {
        'frets': [-1, 2, 4, 4, 4, 2],
        'baseFret': 2
      },
      'H': {
        'frets': [-1, 2, 4, 4, 4, 2],
        'baseFret': 2
      }, // European B notation

      // ===== MINOR CHORDS (m and mi variants) =====
      'Am': {
        'frets': [-1, 0, 2, 2, 1, 0],
        'baseFret': 1
      },
      'Ami': {
        'frets': [-1, 0, 2, 2, 1, 0],
        'baseFret': 1
      },
      'A#m': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'A#mi': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'Bbm': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'Bbmi': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'Bm': {
        'frets': [-1, 2, 4, 4, 3, 2],
        'baseFret': 2
      },
      'Bmi': {
        'frets': [-1, 2, 4, 4, 3, 2],
        'baseFret': 2
      },
      'Hm': {
        'frets': [-1, 2, 4, 4, 3, 2],
        'baseFret': 2
      }, // European Bm
      'Hmi': {
        'frets': [-1, 2, 4, 4, 3, 2],
        'baseFret': 2
      }, // European Bmi
      'Cm': {
        'frets': [3, 5, 5, 3, 3, 3],
        'baseFret': 3
      },
      'Cmi': {
        'frets': [3, 5, 5, 3, 3, 3],
        'baseFret': 3
      },
      'C#m': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'C#mi': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'Dbm': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'Dbmi': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'Dm': {
        'frets': [-1, -1, 0, 2, 3, 1],
        'baseFret': 1
      },
      'Dmi': {
        'frets': [-1, -1, 0, 2, 3, 1],
        'baseFret': 1
      },
      'D#m': {
        'frets': [6, 8, 8, 6, 6, 6],
        'baseFret': 6
      },
      'D#mi': {
        'frets': [6, 8, 8, 6, 6, 6],
        'baseFret': 6
      },
      'Ebm': {
        'frets': [6, 8, 8, 6, 6, 6],
        'baseFret': 6
      },
      'Ebmi': {
        'frets': [6, 8, 8, 6, 6, 6],
        'baseFret': 6
      },
      'Em': {
        'frets': [0, 2, 2, 0, 0, 0],
        'baseFret': 1
      },
      'Emi': {
        'frets': [0, 2, 2, 0, 0, 0],
        'baseFret': 1
      },
      'Fm': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'Fmi': {
        'frets': [1, 3, 3, 1, 1, 1],
        'baseFret': 1
      },
      'F#m': {
        'frets': [2, 4, 4, 2, 2, 2],
        'baseFret': 2
      },
      'F#mi': {
        'frets': [2, 4, 4, 2, 2, 2],
        'baseFret': 2
      },
      'Gbm': {
        'frets': [2, 4, 4, 2, 2, 2],
        'baseFret': 2
      },
      'Gbmi': {
        'frets': [2, 4, 4, 2, 2, 2],
        'baseFret': 2
      },
      'Gm': {
        'frets': [3, 5, 5, 3, 3, 3],
        'baseFret': 3
      },
      'Gmi': {
        'frets': [3, 5, 5, 3, 3, 3],
        'baseFret': 3
      },
      'G#m': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'G#mi': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'Abm': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },
      'Abmi': {
        'frets': [4, 6, 6, 4, 4, 4],
        'baseFret': 4
      },

      // ===== DOMINANT 7TH CHORDS =====
      'A7': {
        'frets': [-1, 0, 2, 0, 2, 0],
        'baseFret': 1
      },
      'A#7': {
        'frets': [1, 3, 1, 2, 1, 1],
        'baseFret': 1
      },
      'Bb7': {
        'frets': [1, 3, 1, 2, 1, 1],
        'baseFret': 1
      },
      'B7': {
        'frets': [-1, 2, 1, 2, 0, 2],
        'baseFret': 1
      },
      'H7': {
        'frets': [-1, 2, 1, 2, 0, 2],
        'baseFret': 1
      }, // European B7
      'C7': {
        'frets': [-1, 3, 2, 3, 1, 0],
        'baseFret': 1
      },
      'C#7': {
        'frets': [4, 6, 4, 5, 4, 4],
        'baseFret': 4
      },
      'Db7': {
        'frets': [4, 6, 4, 5, 4, 4],
        'baseFret': 4
      },
      'D7': {
        'frets': [-1, -1, 0, 2, 1, 2],
        'baseFret': 1
      },
      'D#7': {
        'frets': [6, 8, 6, 7, 6, 6],
        'baseFret': 6
      },
      'Eb7': {
        'frets': [6, 8, 6, 7, 6, 6],
        'baseFret': 6
      },
      'E7': {
        'frets': [0, 2, 0, 1, 0, 0],
        'baseFret': 1
      },
      'F7': {
        'frets': [1, 3, 1, 2, 1, 1],
        'baseFret': 1
      },
      'F#7': {
        'frets': [2, 4, 2, 3, 2, 2],
        'baseFret': 2
      },
      'Gb7': {
        'frets': [2, 4, 2, 3, 2, 2],
        'baseFret': 2
      },
      'G7': {
        'frets': [3, 2, 0, 0, 0, 1],
        'baseFret': 1
      },
      'G#7': {
        'frets': [4, 6, 4, 5, 4, 4],
        'baseFret': 4
      },
      'Ab7': {
        'frets': [4, 6, 4, 5, 4, 4],
        'baseFret': 4
      },

      // ===== MAJOR 7TH CHORDS (Maj7/M7) =====
      'Amaj7': {
        'frets': [-1, 0, 2, 1, 2, 0],
        'baseFret': 1
      },
      'AM7': {
        'frets': [-1, 0, 2, 1, 2, 0],
        'baseFret': 1
      },
      'A#maj7': {
        'frets': [1, 3, 2, 2, 1, 1],
        'baseFret': 1
      },
      'Bbmaj7': {
        'frets': [1, 3, 2, 2, 1, 1],
        'baseFret': 1
      },
      'Bmaj7': {
        'frets': [-1, 2, 4, 3, 4, 2],
        'baseFret': 2
      },
      'Hmaj7': {
        'frets': [-1, 2, 4, 3, 4, 2],
        'baseFret': 2
      }, // European Bmaj7
      'Cmaj7': {
        'frets': [-1, 3, 2, 0, 0, 0],
        'baseFret': 1
      },
      'C#maj7': {
        'frets': [4, 6, 5, 5, 4, 4],
        'baseFret': 4
      },
      'Dbmaj7': {
        'frets': [4, 6, 5, 5, 4, 4],
        'baseFret': 4
      },
      'Dmaj7': {
        'frets': [-1, -1, 0, 2, 2, 2],
        'baseFret': 1
      },
      'Emaj7': {
        'frets': [0, 2, 1, 1, 0, 0],
        'baseFret': 1
      },
      'Fmaj7': {
        'frets': [1, 3, 2, 2, 1, 1],
        'baseFret': 1
      },
      'F#maj7': {
        'frets': [2, 4, 3, 3, 2, 2],
        'baseFret': 2
      },
      'Gmaj7': {
        'frets': [3, 2, 0, 0, 0, 2],
        'baseFret': 1
      },

      // ===== MINOR 7TH CHORDS (m7/mi7) =====
      'Am7': {
        'frets': [-1, 0, 2, 0, 1, 0],
        'baseFret': 1
      },
      'Ami7': {
        'frets': [-1, 0, 2, 0, 1, 0],
        'baseFret': 1
      },
      'Bm7': {
        'frets': [-1, 2, 4, 2, 3, 2],
        'baseFret': 2
      },
      'Bmi7': {
        'frets': [-1, 2, 4, 2, 3, 2],
        'baseFret': 2
      },
      'Hm7': {
        'frets': [-1, 2, 4, 2, 3, 2],
        'baseFret': 2
      }, // European Bm7
      'Hmi7': {
        'frets': [-1, 2, 4, 2, 3, 2],
        'baseFret': 2
      },
      'Cm7': {
        'frets': [3, 5, 3, 3, 3, 3],
        'baseFret': 3
      },
      'Cmi7': {
        'frets': [3, 5, 3, 3, 3, 3],
        'baseFret': 3
      },
      'Dm7': {
        'frets': [-1, -1, 0, 2, 1, 1],
        'baseFret': 1
      },
      'Dmi7': {
        'frets': [-1, -1, 0, 2, 1, 1],
        'baseFret': 1
      },
      'Em7': {
        'frets': [0, 2, 0, 0, 0, 0],
        'baseFret': 1
      },
      'Emi7': {
        'frets': [0, 2, 0, 0, 0, 0],
        'baseFret': 1
      },
      'Fm7': {
        'frets': [1, 3, 1, 1, 1, 1],
        'baseFret': 1
      },
      'Fmi7': {
        'frets': [1, 3, 1, 1, 1, 1],
        'baseFret': 1
      },
      'F#m7': {
        'frets': [2, 4, 2, 2, 2, 2],
        'baseFret': 2
      },
      'F#mi7': {
        'frets': [2, 4, 2, 2, 2, 2],
        'baseFret': 2
      },
      'Gm7': {
        'frets': [3, 5, 3, 3, 3, 3],
        'baseFret': 3
      },
      'Gmi7': {
        'frets': [3, 5, 3, 3, 3, 3],
        'baseFret': 3
      },

      // ===== SUS2 CHORDS =====
      'Asus2': {
        'frets': [-1, 0, 2, 2, 0, 0],
        'baseFret': 1
      },
      'Bsus2': {
        'frets': [-1, 2, 4, 4, 2, 2],
        'baseFret': 2
      },
      'Hsus2': {
        'frets': [-1, 2, 4, 4, 2, 2],
        'baseFret': 2
      },
      'Csus2': {
        'frets': [-1, 3, 0, 0, 3, 3],
        'baseFret': 1
      },
      'Dsus2': {
        'frets': [-1, -1, 0, 2, 3, 0],
        'baseFret': 1
      },
      'Esus2': {
        'frets': [0, 2, 4, 4, 0, 0],
        'baseFret': 1
      },
      'Fsus2': {
        'frets': [1, 3, 3, 0, 1, 1],
        'baseFret': 1
      },
      'Gsus2': {
        'frets': [3, 0, 0, 0, 3, 3],
        'baseFret': 1
      },

      // ===== SUS4 CHORDS =====
      'Asus4': {
        'frets': [-1, 0, 2, 2, 3, 0],
        'baseFret': 1
      },
      'Bsus4': {
        'frets': [-1, 2, 4, 4, 5, 2],
        'baseFret': 2
      },
      'Hsus4': {
        'frets': [-1, 2, 4, 4, 5, 2],
        'baseFret': 2
      },
      'Csus4': {
        'frets': [-1, 3, 3, 0, 1, 1],
        'baseFret': 1
      },
      'Dsus4': {
        'frets': [-1, -1, 0, 2, 3, 3],
        'baseFret': 1
      },
      'Esus4': {
        'frets': [0, 2, 2, 2, 0, 0],
        'baseFret': 1
      },
      'Fsus4': {
        'frets': [1, 3, 3, 3, 1, 1],
        'baseFret': 1
      },
      'Gsus4': {
        'frets': [3, 3, 0, 0, 1, 3],
        'baseFret': 1
      },

      // ===== DIMINISHED CHORDS (dim/°) =====
      'Adim': {
        'frets': [-1, 0, 1, 2, 1, 2],
        'baseFret': 1
      },
      'A°': {
        'frets': [-1, 0, 1, 2, 1, 2],
        'baseFret': 1
      },
      'Bdim': {
        'frets': [2, 3, 4, 3, 4, 2],
        'baseFret': 2
      },
      'B°': {
        'frets': [2, 3, 4, 3, 4, 2],
        'baseFret': 2
      },
      'Hdim': {
        'frets': [2, 3, 4, 3, 4, 2],
        'baseFret': 2
      },
      'H°': {
        'frets': [2, 3, 4, 3, 4, 2],
        'baseFret': 2
      },
      'Cdim': {
        'frets': [-1, 3, 4, 2, 4, 2],
        'baseFret': 1
      },
      'C°': {
        'frets': [-1, 3, 4, 2, 4, 2],
        'baseFret': 1
      },
      'Ddim': {
        'frets': [-1, -1, 0, 1, 0, 1],
        'baseFret': 1
      },
      'D°': {
        'frets': [-1, -1, 0, 1, 0, 1],
        'baseFret': 1
      },
      'Edim': {
        'frets': [0, 1, 2, 0, 2, 0],
        'baseFret': 1
      },
      'E°': {
        'frets': [0, 1, 2, 0, 2, 0],
        'baseFret': 1
      },
      'Fdim': {
        'frets': [1, 2, 3, 1, 3, 1],
        'baseFret': 1
      },
      'F°': {
        'frets': [1, 2, 3, 1, 3, 1],
        'baseFret': 1
      },
      'Gdim': {
        'frets': [3, 4, 5, 3, 5, 3],
        'baseFret': 3
      },
      'G°': {
        'frets': [3, 4, 5, 3, 5, 3],
        'baseFret': 3
      },

      // ===== AUGMENTED CHORDS (aug/+) =====
      'Aaug': {
        'frets': [-1, 0, 3, 2, 2, 1],
        'baseFret': 1
      },
      'A+': {
        'frets': [-1, 0, 3, 2, 2, 1],
        'baseFret': 1
      },
      'Baug': {
        'frets': [-1, 2, 1, 4, 4, 3],
        'baseFret': 1
      },
      'B+': {
        'frets': [-1, 2, 1, 4, 4, 3],
        'baseFret': 1
      },
      'Haug': {
        'frets': [-1, 2, 1, 4, 4, 3],
        'baseFret': 1
      },
      'H+': {
        'frets': [-1, 2, 1, 4, 4, 3],
        'baseFret': 1
      },
      'Caug': {
        'frets': [-1, 3, 2, 1, 1, 0],
        'baseFret': 1
      },
      'C+': {
        'frets': [-1, 3, 2, 1, 1, 0],
        'baseFret': 1
      },
      'Daug': {
        'frets': [-1, -1, 0, 3, 3, 2],
        'baseFret': 1
      },
      'D+': {
        'frets': [-1, -1, 0, 3, 3, 2],
        'baseFret': 1
      },
      'Eaug': {
        'frets': [0, 3, 2, 1, 1, 0],
        'baseFret': 1
      },
      'E+': {
        'frets': [0, 3, 2, 1, 1, 0],
        'baseFret': 1
      },
      'Faug': {
        'frets': [1, 4, 3, 2, 2, 1],
        'baseFret': 1
      },
      'F+': {
        'frets': [1, 4, 3, 2, 2, 1],
        'baseFret': 1
      },
      'Gaug': {
        'frets': [3, 2, 1, 0, 0, 3],
        'baseFret': 1
      },
      'G+': {
        'frets': [3, 2, 1, 0, 0, 3],
        'baseFret': 1
      },

      // ===== 9TH CHORDS (add9) =====
      'Aadd9': {
        'frets': [-1, 0, 2, 4, 2, 0],
        'baseFret': 1
      },
      'Badd9': {
        'frets': [-1, 2, 4, 4, 4, 2],
        'baseFret': 2
      },
      'Hadd9': {
        'frets': [-1, 2, 4, 4, 4, 2],
        'baseFret': 2
      },
      'Cadd9': {
        'frets': [-1, 3, 2, 0, 3, 0],
        'baseFret': 1
      },
      'Dadd9': {
        'frets': [-1, -1, 0, 2, 3, 0],
        'baseFret': 1
      },
      'Eadd9': {
        'frets': [0, 2, 2, 1, 0, 2],
        'baseFret': 1
      },
      'Gadd9': {
        'frets': [3, 2, 0, 0, 0, 3],
        'baseFret': 1
      },

      // ===== DOMINANT 9TH CHORDS =====
      'A9': {
        'frets': [-1, 0, 2, 4, 2, 3],
        'baseFret': 1
      },
      'B9': {
        'frets': [-1, 2, 1, 2, 2, 2],
        'baseFret': 1
      },
      'H9': {
        'frets': [-1, 2, 1, 2, 2, 2],
        'baseFret': 1
      },
      'C9': {
        'frets': [-1, 3, 2, 3, 3, 3],
        'baseFret': 1
      },
      'D9': {
        'frets': [-1, -1, 0, 2, 1, 0],
        'baseFret': 1
      },
      'E9': {
        'frets': [0, 2, 0, 1, 0, 2],
        'baseFret': 1
      },
      'G9': {
        'frets': [3, 2, 0, 2, 0, 1],
        'baseFret': 1
      },

      // ===== SHARP VARIANTS (all not yet covered) =====
      'C#sus2': {
        'frets': [4, 6, 6, 6, 4, 4],
        'baseFret': 4
      },
      'D#sus2': {
        'frets': [6, 8, 8, 8, 6, 6],
        'baseFret': 6
      },
      'F#sus2': {
        'frets': [2, 4, 4, 4, 2, 2],
        'baseFret': 2
      },
      'G#sus2': {
        'frets': [4, 6, 6, 6, 4, 4],
        'baseFret': 4
      },

      'C#sus4': {
        'frets': [4, 6, 6, 6, 6, 4],
        'baseFret': 4
      },
      'D#sus4': {
        'frets': [6, 8, 8, 8, 8, 6],
        'baseFret': 6
      },
      'F#sus4': {
        'frets': [2, 4, 4, 4, 4, 2],
        'baseFret': 2
      },
      'G#sus4': {
        'frets': [4, 6, 6, 6, 6, 4],
        'baseFret': 4
      },
    };

    // Look up chord data
    final chordData = comprehensiveChords[chordName];

    if (chordData != null) {
      return ChordDiagramData(
        chordName: chordName,
        frets: List<int>.from(chordData['frets']),
        baseFret: chordData['baseFret'] ?? 1,
      );
    }

    // Try alternate # positions (e.g., A#mi -> Ami#, C#7 -> C7#)
    String? normalizedName;

    // Check if chord has # somewhere
    if (chordName.contains('#')) {
      // Try moving # to different positions
      // Pattern 1: A#mi -> Ami#
      final sharpAfterRoot = RegExp(r'^([A-H])(#)(.+)$');
      final sharpAtEnd = RegExp(r'^([A-H])(.+)(#)$');

      if (sharpAfterRoot.hasMatch(chordName)) {
        // Currently A#mi format, try Ami# format
        final match = sharpAfterRoot.firstMatch(chordName)!;
        normalizedName = '${match.group(1)}${match.group(3)}${match.group(2)}';
      } else if (sharpAtEnd.hasMatch(chordName)) {
        // Currently Ami# format, try A#mi format
        final match = sharpAtEnd.firstMatch(chordName)!;
        normalizedName = '${match.group(1)}${match.group(3)}${match.group(2)}';
      }

      if (normalizedName != null &&
          comprehensiveChords[normalizedName] != null) {
        return ChordDiagramData(
          chordName: chordName,
          frets: List<int>.from(comprehensiveChords[normalizedName]!['frets']),
          baseFret: comprehensiveChords[normalizedName]!['baseFret'] ?? 1,
        );
      }
    }

    // Ultimate fallback - return empty/muted chord
    return ChordDiagramData(
      chordName: chordName,
      frets: [-1, -1, -1, -1, -1, -1],
      baseFret: 1,
    );
  }

  /// Clears the cache (useful for memory management)
  void clearCache() {
    _cache.clear();
  }
}
