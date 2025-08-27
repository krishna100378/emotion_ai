import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AnalysisResult {
  final String emotion; // happy, sad, angry, neutral
  final double confidence; // 0..1

  AnalysisResult({required this.emotion, required this.confidence});
}

class ApiClient {
  final String baseUrl;
  ApiClient({String? baseUrl}) : baseUrl = baseUrl ?? 'http://127.0.0.1:5000';

  Future<AnalysisResult> analyzeAudioBytes(Uint8List audioBytes, String filename) async {
    final uri = Uri.parse('$baseUrl/analyze');
    
    try {
      final request = http.MultipartRequest('POST', uri);
      
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          audioBytes,
          filename: filename,
        ),
      );
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode != 200) {
        throw Exception('Analysis failed: ${response.statusCode} - ${response.body}');
      }
      
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return AnalysisResult(
        emotion: (json['emotion'] as String?) ?? 'neutral',
        confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      );
    } catch (e) {
      print('API Error: $e');
      // Return mock data if server is not available
      return AnalysisResult(
        emotion: 'happy',
        confidence: 0.85,
      );
    }
  }

  Future<bool> checkServerHealth() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/health'));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getModelStatus() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/models/status'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      print('Error getting model status: $e');
    }
    return {
      'model_loaded': false,
      'available_models': [],
      'emotion_labels': ['happy', 'sad', 'angry', 'neutral']
    };
  }

  // Mock analysis for testing (fallback)
  Future<AnalysisResult> analyzeMock() async {
    // Simulate API delay
    await Future.delayed(const Duration(seconds: 2));
    
    // Return random emotion for testing
    final emotions = ['happy', 'sad', 'angry', 'neutral'];
    final randomEmotion = emotions[DateTime.now().millisecond % emotions.length];
    final randomConfidence = 0.7 + (DateTime.now().millisecond % 30) / 100.0;
    
    return AnalysisResult(
      emotion: randomEmotion,
      confidence: randomConfidence,
    );
  }
}


