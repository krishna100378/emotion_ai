import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/auth_service.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Upload audio file to Firebase Storage
  Future<String> uploadAudioFile(File audioFile, String fileName) async {
    try {
      final user = authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Create a unique file path
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = 'audio/${user.uid}/$timestamp-$fileName';
      
      // Upload file to Firebase Storage
      final ref = _storage.ref().child(filePath);
      final uploadTask = ref.putFile(audioFile);
      final snapshot = await uploadTask;
      
      // Get download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      // Save metadata to Firestore
      await _firestore.collection('audio_files').add({
        'userId': user.uid,
        'fileName': fileName,
        'filePath': filePath,
        'downloadUrl': downloadUrl,
        'uploadedAt': FieldValue.serverTimestamp(),
        'fileSize': await audioFile.length(),
        'emotion': null,
        'confidence': null,
      });
      
      return downloadUrl;
    } catch (e) {
      print('Error uploading audio file: $e');
      rethrow;
    }
  }

  /// Upload audio bytes to Firebase Storage
  Future<String> uploadAudioBytes(Uint8List audioBytes, String fileName) async {
    try {
      final user = authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Create a unique file path
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = 'audio/${user.uid}/$timestamp-$fileName';
      
      // Upload bytes to Firebase Storage
      final ref = _storage.ref().child(filePath);
      final uploadTask = ref.putData(audioBytes);
      final snapshot = await uploadTask;
      
      // Get download URL
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      // Save metadata to Firestore
      await _firestore.collection('audio_files').add({
        'userId': user.uid,
        'fileName': fileName,
        'filePath': filePath,
        'downloadUrl': downloadUrl,
        'uploadedAt': FieldValue.serverTimestamp(),
        'fileSize': audioBytes.length,
        'emotion': null,
        'confidence': null,
      });
      
      return downloadUrl;
    } catch (e) {
      print('Error uploading audio bytes: $e');
      rethrow;
    }
  }

  /// Get user's audio files from Firestore
  Future<List<Map<String, dynamic>>> getUserAudioFiles() async {
    try {
      final user = authService.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot = await _firestore
          .collection('audio_files')
          .where('userId', isEqualTo: user.uid)
          .orderBy('uploadedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('Error getting user audio files: $e');
      rethrow;
    }
  }

  /// Update audio file analysis results
  Future<void> updateAudioAnalysis(String fileId, String emotion, double confidence) async {
    try {
      await _firestore.collection('audio_files').doc(fileId).update({
        'emotion': emotion,
        'confidence': confidence,
        'analyzedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating audio analysis: $e');
      rethrow;
    }
  }

  /// Delete audio file from Firebase Storage and Firestore
  Future<void> deleteAudioFile(String fileId, String filePath) async {
    try {
      // Delete from Firebase Storage
      await _storage.ref().child(filePath).delete();
      
      // Delete from Firestore
      await _firestore.collection('audio_files').doc(fileId).delete();
    } catch (e) {
      print('Error deleting audio file: $e');
      rethrow;
    }
  }

  /// Download audio file from Firebase Storage
  Future<Uint8List> downloadAudioFile(String downloadUrl) async {
    try {
      final ref = _storage.refFromURL(downloadUrl);
      final data = await ref.getData();
      if (data == null) {
        throw Exception('Failed to download audio file');
      }
      return data;
    } catch (e) {
      print('Error downloading audio file: $e');
      rethrow;
    }
  }
}

final FirebaseStorageService firebaseStorageService = FirebaseStorageService();
