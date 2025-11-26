import 'package:flutter/material.dart';

class TabContentWidget extends StatelessWidget {
  final String content;
  final double fontSize;

  const TabContentWidget({
    super.key,
    required this.content,
    this.fontSize = 14,
  });

  bool _isChordLine(String line) {
    if (line.trim().isEmpty) return false;
    
    // Common chord patterns
    final chordPattern = RegExp(r'\b[A-G](?:#|b)?(?:m|maj|min|dim|aug|sus|add|M)?(?:[0-9]{1,2})?(?:/[A-G](?:#|b)?)?\b');
    final matches = chordPattern.allMatches(line);
    
    // If matches cover a significant portion of the non-whitespace characters
    // or if the line is mostly whitespace with some chord-like words
    int chordChars = 0;
    for (var match in matches) {
      chordChars += match.end - match.start;
    }
    
    final nonSpaceChars = line.replaceAll(RegExp(r'\s'), '').length;
    
    if (nonSpaceChars == 0) return false;
    
    // If more than 50% of non-space characters are part of chords, it's a chord line
    return (chordChars / nonSpaceChars) > 0.5;
  }

  @override
  Widget build(BuildContext context) {
    final lines = content.split('\n');
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        final isChord = _isChordLine(line);
        return Text(
          line,
          style: TextStyle(
            fontFamily: 'Courier', // Monospace is crucial for alignment
            fontSize: fontSize,
            height: 1.5,
            fontWeight: isChord ? FontWeight.bold : FontWeight.normal,
            color: isChord ? Theme.of(context).primaryColor : Colors.white,
          ),
        );
      }).toList(),
    );
  }
}
