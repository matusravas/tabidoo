import 'package:flutter/material.dart';

/// A custom widget that renders a guitar chord diagram
class ChordDiagramWidget extends StatelessWidget {
  final String chordName;
  final List<int>
      frets; // Fret positions for each string (0 = open, -1 = muted)
  final List<int>? fingers; // Optional finger positions
  final int baseFret; // Starting fret number
  final double size; // Overall size of the diagram

  const ChordDiagramWidget({
    super.key,
    required this.chordName,
    required this.frets,
    this.fingers,
    this.baseFret = 1,
    this.size = 200,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 1.3),
      painter: _ChordDiagramPainter(
        chordName: chordName,
        frets: frets,
        fingers: fingers,
        baseFret: baseFret,
      ),
    );
  }
}

class _ChordDiagramPainter extends CustomPainter {
  final String chordName;
  final List<int> frets;
  final List<int>? fingers;
  final int baseFret;

  _ChordDiagramPainter({
    required this.chordName,
    required this.frets,
    this.fingers,
    required this.baseFret,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final double width = size.width;
    final double height = size.height;
    final double topMargin = 40; // Space for open/muted indicators
    final double leftMargin = 40; // Space for fret numbers
    final double fretboardWidth = width - leftMargin - 20;
    final double fretboardHeight = height - topMargin - 20;

    final int numFrets = 5;
    final int numStrings = 6;

    final double stringSpacing = fretboardWidth / (numStrings - 1);
    final double fretSpacing = fretboardHeight / numFrets;

    // Draw fret numbers on the left
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    // Draw base fret indicator if not starting at fret 1
    if (baseFret > 1) {
      textPainter.text = TextSpan(
        text: '${baseFret}fr',
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(0, topMargin + fretSpacing / 2 - textPainter.height / 2),
      );
    }

    // Draw strings (vertical lines)
    for (int i = 0; i < numStrings; i++) {
      final x = leftMargin + i * stringSpacing;
      canvas.drawLine(
        Offset(x, topMargin),
        Offset(x, topMargin + fretboardHeight),
        paint,
      );
    }

    // Draw frets (horizontal lines)
    for (int i = 0; i <= numFrets; i++) {
      final y = topMargin + i * fretSpacing;
      final fretPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = i == 0 && baseFret == 1 ? 4 : 2 // Thicker nut
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(leftMargin, y),
        Offset(leftMargin + fretboardWidth, y),
        fretPaint,
      );
    }

    // Draw finger positions and open/muted indicators
    for (int stringIndex = 0;
        stringIndex < frets.length && stringIndex < numStrings;
        stringIndex++) {
      final x = leftMargin + stringIndex * stringSpacing;
      final fret = frets[stringIndex];

      if (fret == -1) {
        // Muted string - draw X above
        final xSize = 12.0;
        canvas.drawLine(
          Offset(x - xSize / 2, topMargin - 25 - xSize / 2),
          Offset(x + xSize / 2, topMargin - 25 + xSize / 2),
          Paint()
            ..color = Colors.red
            ..strokeWidth = 2.5,
        );
        canvas.drawLine(
          Offset(x - xSize / 2, topMargin - 25 + xSize / 2),
          Offset(x + xSize / 2, topMargin - 25 - xSize / 2),
          Paint()
            ..color = Colors.red
            ..strokeWidth = 2.5,
        );
      } else if (fret == 0) {
        // Open string - draw O above
        canvas.drawCircle(
          Offset(x, topMargin - 25),
          8,
          Paint()
            ..color = Colors.green
            ..strokeWidth = 2.5
            ..style = PaintingStyle.stroke,
        );
      } else {
        // Fretted note - draw filled circle on fretboard
        // Adjust fret position based on baseFret
        final displayFret = baseFret > 1 ? (fret - baseFret + 1) : fret;

        if (displayFret >= 0 && displayFret <= numFrets) {
          final y = topMargin + (displayFret - 0.5) * fretSpacing;

          // Draw the finger position circle
          canvas.drawCircle(
            Offset(x, y),
            12,
            fillPaint,
          );

          // Draw finger number if available
          if (fingers != null && stringIndex < fingers!.length) {
            final finger = fingers![stringIndex];
            if (finger > 0 && finger <= 4) {
              textPainter.text = TextSpan(
                text: finger.toString(),
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              );
              textPainter.layout();
              textPainter.paint(
                canvas,
                Offset(x - textPainter.width / 2, y - textPainter.height / 2),
              );
            }
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
