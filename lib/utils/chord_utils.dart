class ChordUtils {
  // Strict chord pattern for validation
  // Updated to support 'mi' variant and 'H' (European B notation)
  static final RegExp _strictChordPattern = RegExp(
      r'^[A-H](?:#|b)?(?:mi|m|maj|min|dim|aug|sus|add|M|m7)?(?:[0-9]{1,2})?(?:/[A-H](?:#|b)?)?$');

  // Chord pattern for finding potential chords in text
  // Updated to support 'mi' variant and 'H' (European B notation)
  static final RegExp _chordPattern = RegExp(
      r'\b[A-H](?:#|b)?(?:mi|m|maj|min|dim|aug|sus|add|M)?(?:[0-9]{1,2})?(?:/[A-H](?:#|b)?)?\b');

  // Regex for inline chords in brackets like [C] or [Am7]
  static final RegExp _inlineChordPattern = RegExp(r'\[([^\]]+)\]');

  /// Validates if a string is a valid chord name
  static bool isValidChord(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    // Check against strict pattern
    return _strictChordPattern.hasMatch(trimmed);
  }

  /// Extracts unique chords from tab content in order of first appearance
  static List<String> extractChords(String content) {
    final Set<String> seenChords = {};
    final List<String> orderedChords = [];

    final lines = content.split('\n');

    for (var line in lines) {
      // First check for inline chords in brackets
      final inlineMatches = _inlineChordPattern.allMatches(line);
      for (var match in inlineMatches) {
        final chord = match.group(1)?.trim();
        if (chord != null && chord.isNotEmpty) {
          // Validate that it's actually a chord
          if (isValidChord(chord) && !seenChords.contains(chord)) {
            seenChords.add(chord);
            orderedChords.add(chord);
          }
        }
      }

      // Also check for standalone chord lines (chords not in brackets)
      if (_isChordLine(line)) {
        final chordMatches = _chordPattern.allMatches(line);
        for (var match in chordMatches) {
          final chord = match.group(0);
          if (chord != null &&
              isValidChord(chord) &&
              !seenChords.contains(chord)) {
            seenChords.add(chord);
            orderedChords.add(chord);
          }
        }
      }
    }

    return orderedChords;
  }

  /// Checks if a line is primarily a chord line
  static bool _isChordLine(String line) {
    if (line.trim().isEmpty) return false;

    // Skip lines with inline chords in brackets
    if (line.contains(_inlineChordPattern)) return false;

    final matches = _chordPattern.allMatches(line);

    // Must have at least one match
    if (matches.isEmpty) return false;

    // Calculate what portion of the line are chord characters
    int chordChars = 0;
    int validChordCount = 0;
    for (var match in matches) {
      final potentialChord = match.group(0);
      if (potentialChord != null && isValidChord(potentialChord)) {
        chordChars += match.end - match.start;
        validChordCount++;
      }
    }

    // Must have at least one valid chord
    if (validChordCount == 0) return false;

    final nonSpaceChars = line.replaceAll(RegExp(r'\s'), '').length;

    if (nonSpaceChars == 0) return false;

    // If more than 50% of non-space characters are part of valid chords, it's a chord line
    return (chordChars / nonSpaceChars) > 0.5;
  }

  /// Normalizes chord name for API calls
  static String normalizeChordName(String chord) {
    return chord.trim();
  }
}
