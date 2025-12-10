import 'package:flutter/material.dart';
import '../services/chord_service.dart';
import 'chord_diagram_widget.dart';

/// Bottom sheet that displays a chord diagram
class ChordDiagramBottomSheet extends StatefulWidget {
  final String chordName;

  const ChordDiagramBottomSheet({
    super.key,
    required this.chordName,
  });

  @override
  State<ChordDiagramBottomSheet> createState() =>
      _ChordDiagramBottomSheetState();
}

class _ChordDiagramBottomSheetState extends State<ChordDiagramBottomSheet> {
  bool _isLoading = true;
  ChordDiagramData? _chordData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadChordDiagram();
  }

  Future<void> _loadChordDiagram() async {
    try {
      final chordService = ChordService();
      final data = await chordService.getChordDiagram(widget.chordName);

      if (mounted) {
        setState(() {
          _chordData = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load chord diagram';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey[600],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Chord name
          Text(
            widget.chordName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 24),

          // Content
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: CircularProgressIndicator(),
            )
          else if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(40.0),
              child: Column(
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else if (_chordData != null)
            ChordDiagramWidget(
              chordName: _chordData!.chordName,
              frets: _chordData!.frets,
              fingers: _chordData!.fingers,
              baseFret: _chordData!.baseFret,
              size: 220,
            )
          else
            const Padding(
              padding: EdgeInsets.all(40.0),
              child: Text(
                'No chord data available',
                style: TextStyle(color: Colors.grey),
              ),
            ),

          const SizedBox(height: 24),

          // Close button
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(fontSize: 16),
            ),
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
