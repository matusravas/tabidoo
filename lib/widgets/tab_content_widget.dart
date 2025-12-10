import 'package:flutter/material.dart';
import '../utils/chord_utils.dart';
import 'chord_bar_widget.dart';

class TabContentWidget extends StatefulWidget {
  final String content;
  final double fontSize;
  final bool showChordBar;

  const TabContentWidget({
    super.key,
    required this.content,
    this.fontSize = 14,
    this.showChordBar = true,
  });

  @override
  State<TabContentWidget> createState() => _TabContentWidgetState();
}

class _TabContentWidgetState extends State<TabContentWidget> {
  List<String> _chords = [];

  @override
  void initState() {
    super.initState();
    _extractChords();
  }

  @override
  void didUpdateWidget(TabContentWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) {
      _extractChords();
    }
  }

  void _extractChords() {
    setState(() {
      _chords = ChordUtils.extractChords(widget.content);
    });
  }

  bool _isChordLine(String line) {
    if (line.trim().isEmpty) return false;

    // Common chord patterns
    final chordPattern = RegExp(
        r'\b[A-G](?:#|b)?(?:m|maj|min|dim|aug|sus|add|M)?(?:[0-9]{1,2})?(?:/[A-G](?:#|b)?)?\b');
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

  List<TextSpan> _parseLineWithInlineChords(String line, Color chordColor) {
    final spans = <TextSpan>[];
    final chordRegex = RegExp(r'\[([^\]]+)\]');
    int lastEnd = 0;

    for (final match in chordRegex.allMatches(line)) {
      // Add text before chord
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: line.substring(lastEnd, match.start),
          style: TextStyle(
            fontFamily: 'Courier',
            fontSize: widget.fontSize,
            height: 1.5,
            color: Colors.white,
          ),
        ));
      }

      // Add chord in brackets
      spans.add(TextSpan(
        text: '[${match.group(1)}]',
        style: TextStyle(
          fontFamily: 'Courier',
          fontSize: widget.fontSize,
          height: 1.5,
          fontWeight: FontWeight.bold,
          color: chordColor,
        ),
      ));

      lastEnd = match.end;
    }

    // Add remaining text
    if (lastEnd < line.length) {
      spans.add(TextSpan(
        text: line.substring(lastEnd),
        style: TextStyle(
          fontFamily: 'Courier',
          fontSize: widget.fontSize,
          height: 1.5,
          color: Colors.white,
        ),
      ));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.content.split('\n');
    final chordColor = Theme.of(context).primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Chord bar at the top (only if showChordBar is true)
        if (widget.showChordBar && _chords.isNotEmpty)
          ChordBarWidget(chords: _chords),

        // Tab content - horizontally scrollable to preserve chord alignment
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: lines.map((line) {
              // Check if line contains inline chords [...]
              final hasInlineChords = line.contains(RegExp(r'\[[^\]]+\]'));

              if (hasInlineChords) {
                // Render with colored inline chords
                return RichText(
                  text: TextSpan(
                    children: _parseLineWithInlineChords(line, chordColor),
                  ),
                );
              } else {
                // Use old logic for chord-only lines
                final isChord = _isChordLine(line);
                return Text(
                  line,
                  style: TextStyle(
                    fontFamily: 'Courier',
                    fontSize: widget.fontSize,
                    height: 1.5,
                    fontWeight: isChord ? FontWeight.bold : FontWeight.normal,
                    color: isChord ? chordColor : Colors.white,
                  ),
                );
              }
            }).toList(),
          ),
        ),
      ],
    );
  }
}
