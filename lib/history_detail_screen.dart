import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HistoryDetailScreen extends StatefulWidget {
  final String filePath;
  final String title;
  final String subtitle;

  const HistoryDetailScreen({
    super.key,
    required this.filePath,
    required this.title,
    required this.subtitle,
  });

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      setState(() => _playing = false);
    } else {
      await _player.play(DeviceFileSource(widget.filePath));
      setState(() => _playing = true);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Audio Detail', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(Icons.audiotrack),
              title: Text(widget.title, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              subtitle: Text(widget.subtitle, style: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 24),
            Center(
              child: ElevatedButton.icon(
                onPressed: _toggle,
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                label: Text(_playing ? 'Pause' : 'Play'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


