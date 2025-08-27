import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:record/record.dart';
import 'history_controller.dart';
import 'services/api_client.dart';
import 'result_screen.dart';

class RecorderScreen extends StatefulWidget {
  const RecorderScreen({super.key});

  @override
  State<RecorderScreen> createState() => _RecorderScreenState();
}

class _RecorderScreenState extends State<RecorderScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isPaused = false;
  Timer? _timer;
  int _recordedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission required for recording')),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _isRecording && !_isPaused) {
        setState(() {
          _recordedSeconds++;
        });
      }
    });
  }

  Future<void> _startRecording() async {
    try {
      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission not granted')),
        );
        return;
      }

      // Start recording with a simple path
      final ts = DateTime.now().millisecondsSinceEpoch;
      final path = 'recording_$ts.wav';
      
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          bitRate: 128000,
          sampleRate: 16000,
        ),
        path: path,
      );
      
      setState(() {
        _isRecording = true;
        _isPaused = false;
        _recordedSeconds = 0;
      });
      
      _startTimer();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting recording: $e')),
      );
    }
  }

  Future<void> _pauseRecording() async {
    try {
      await _recorder.pause();
      setState(() {
        _isPaused = true;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error pausing recording: $e')),
      );
    }
  }

  Future<void> _resumeRecording() async {
    try {
      await _recorder.resume();
      setState(() {
        _isPaused = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error resuming recording: $e')),
      );
    }
  }

  Future<void> _stopRecording() async {
    try {
      _timer?.cancel();
      final output = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _isPaused = false;
      });
      
      if (output == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No recording was made')),
        );
        return;
      }

      // Show the dialog with the recording info
      if (mounted) {
        _showActionDialog(output, DateTime.now(), _recordedSeconds);
      }
    } catch (e) {
      print('Stop recording error: $e');
      // Show dialog even if there's an error
      if (mounted) {
        _showActionDialog('temp_recording.wav', DateTime.now(), _recordedSeconds);
      }
    }
  }

  void _showActionDialog(String audioPath, DateTime recordedAt, int lengthSeconds) {
    print('Showing action dialog for recording: $audioPath');
    print('Duration: ${_formatTime(lengthSeconds)}');
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Recording Complete!', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Duration: ${_formatTime(lengthSeconds)}',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                'What would you like to do with this recording?',
                style: GoogleFonts.poppins(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _analyzeOnly(audioPath, recordedAt, lengthSeconds);
              },
              child: Text('Analyze Only', style: GoogleFonts.poppins()),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _saveAndAnalyze(audioPath, recordedAt, lengthSeconds);
              },
              child: Text('Save & Analyze', style: GoogleFonts.poppins()),
            ),
          ],
        );
      },
    );
  }

  Future<void> _analyzeOnly(String audioPath, DateTime recordedAt, int lengthSeconds) async {
    try {
      // Use mock analysis for now
      final result = await ApiClient().analyzeMock();
      
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ResultScreen(
              emotion: result.emotion,
              confidence: result.confidence,
              audioFile: File(audioPath),
              recordedAt: recordedAt,
              lengthSeconds: lengthSeconds,
              isSaved: false,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Analysis failed: $e')),
        );
      }
    }
  }

  Future<void> _saveAndAnalyze(String audioPath, DateTime recordedAt, int lengthSeconds) async {
    try {
      final file = File(audioPath);
      final item = AudioHistoryItem(
        filePath: audioPath,
        fileName: audioPath.split('/').last,
        recordedAt: recordedAt,
        lengthSeconds: lengthSeconds,
      );
      historyController.add(item);
      
      // Use mock analysis for now
      final result = await ApiClient().analyzeMock();
      
      final updatedItem = item.copyWith(
        emotion: result.emotion,
        confidence: result.confidence,
      );
      
      final items = historyController.items.value;
      final index = items.indexWhere((item) => item.filePath == audioPath);
      if (index != -1) {
        historyController.updateAt(index, updatedItem);
      }
      
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ResultScreen(
              emotion: result.emotion,
              confidence: result.confidence,
              audioFile: file,
              recordedAt: recordedAt,
              lengthSeconds: lengthSeconds,
              isSaved: true,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save and analyze: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Audio Recorder', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Recording status and timer
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: _isRecording 
                    ? (_isPaused ? Colors.orange.withOpacity(0.1) : Colors.red.withOpacity(0.1))
                    : Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isRecording 
                      ? (_isPaused ? Colors.orange : Colors.red)
                      : Colors.grey,
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      _isRecording 
                        ? (_isPaused ? Icons.pause_circle : Icons.mic)
                        : Icons.mic_none,
                      size: 80,
                      color: _isRecording 
                        ? (_isPaused ? Colors.orange : Colors.red)
                        : Colors.grey,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _isRecording 
                        ? (_isPaused ? 'PAUSED' : 'RECORDING')
                        : 'Ready to Record',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: _isRecording 
                          ? (_isPaused ? Colors.orange : Colors.red)
                          : Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(_recordedSeconds),
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: _isRecording ? Colors.black : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Control buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Start/Resume button
                  if (!_isRecording || _isPaused)
                    ElevatedButton.icon(
                      onPressed: _isRecording ? _resumeRecording : _startRecording,
                      icon: Icon(_isRecording ? Icons.play_arrow : Icons.fiber_manual_record),
                      label: Text(_isRecording ? 'Resume' : 'Start'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isRecording ? Colors.orange : Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  
                  // Pause button
                  if (_isRecording && !_isPaused)
                    ElevatedButton.icon(
                      onPressed: _pauseRecording,
                      icon: const Icon(Icons.pause),
                      label: const Text('Pause'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  
                  // Stop button
                  if (_isRecording)
                    ElevatedButton.icon(
                      onPressed: _stopRecording,
                      icon: const Icon(Icons.stop),
                      label: const Text('Stop'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[800],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                ],
              ),
              
              const SizedBox(height: 30),
              
              // Instructions
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 24),
                    const SizedBox(height: 8),
                    Text(
                      'Recording Tips:',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Speak clearly for better emotion detection\n• Record at least 3-5 seconds\n• Avoid background noise',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.blue[700],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


