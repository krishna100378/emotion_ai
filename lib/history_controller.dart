import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth/auth_service.dart';
import 'services/firebase_storage_service.dart';
import 'dart:io';

class AudioHistoryItem {
  final String filePath;
  final String fileName;
  final DateTime recordedAt;
  final int lengthSeconds;
  final String? emotion;
  final double? confidence;
  final String? firebaseId;
  final String? downloadUrl;
  final bool isCloudStored;

  const AudioHistoryItem({
    required this.filePath,
    required this.fileName,
    required this.recordedAt,
    required this.lengthSeconds,
    this.emotion,
    this.confidence,
    this.firebaseId,
    this.downloadUrl,
    this.isCloudStored = false,
  });

  AudioHistoryItem copyWith({
    String? emotion,
    double? confidence,
    String? firebaseId,
    String? downloadUrl,
    bool? isCloudStored,
  }) => AudioHistoryItem(
        filePath: filePath,
        fileName: fileName,
        recordedAt: recordedAt,
        lengthSeconds: lengthSeconds,
        emotion: emotion ?? this.emotion,
        confidence: confidence ?? this.confidence,
        firebaseId: firebaseId ?? this.firebaseId,
        downloadUrl: downloadUrl ?? this.downloadUrl,
        isCloudStored: isCloudStored ?? this.isCloudStored,
      );

  Map<String, dynamic> toJson() => {
        'filePath': filePath,
        'fileName': fileName,
        'recordedAt': recordedAt.toIso8601String(),
        'lengthSeconds': lengthSeconds,
        'emotion': emotion,
        'confidence': confidence,
        'firebaseId': firebaseId,
        'downloadUrl': downloadUrl,
        'isCloudStored': isCloudStored,
      };

  factory AudioHistoryItem.fromJson(Map<String, dynamic> json) => AudioHistoryItem(
        filePath: json['filePath'] as String,
        fileName: json['fileName'] as String,
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        lengthSeconds: (json['lengthSeconds'] as num).toInt(),
        emotion: json['emotion'] as String?,
        confidence: (json['confidence'] as num?)?.toDouble(),
        firebaseId: json['firebaseId'] as String?,
        downloadUrl: json['downloadUrl'] as String?,
        isCloudStored: json['isCloudStored'] as bool? ?? false,
      );
}

class HistoryController {
  final ValueNotifier<List<AudioHistoryItem>> _items = ValueNotifier<List<AudioHistoryItem>>(<AudioHistoryItem>[]);
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  ValueListenable<List<AudioHistoryItem>> get items => _items;

  void add(AudioHistoryItem item) {
    final updated = List<AudioHistoryItem>.from(_items.value)..add(item);
    _items.value = updated;
    _persist();
  }

  void updateAt(int index, AudioHistoryItem item) {
    final updated = List<AudioHistoryItem>.from(_items.value);
    updated[index] = item;
    _items.value = updated;
    _persist();
  }

  void clear() {
    _items.value = <AudioHistoryItem>[];
    _persist();
  }

  Future<void> load() async {
    await _loadLocal();
    await _syncWithFirebase();
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('audio_history');
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map((m) => AudioHistoryItem.fromJson(m))
          .toList();
      _items.value = list;
    } catch (_) {
      // ignore corrupt state
    }
  }

  Future<void> _syncWithFirebase() async {
    try {
      final user = authService.currentUser;
      if (user == null) return;

      // Get cloud data
      final cloudFiles = await firebaseStorageService.getUserAudioFiles();
      
      // Merge local and cloud data
      final localItems = List<AudioHistoryItem>.from(_items.value);
      final mergedItems = <AudioHistoryItem>[];

      // Add cloud items
      for (final cloudFile in cloudFiles) {
        final existingLocal = localItems.where((item) => 
          item.firebaseId == cloudFile['id'] || 
          item.fileName == cloudFile['fileName']
        ).firstOrNull;

        if (existingLocal != null) {
          // Update existing item with cloud data
          mergedItems.add(existingLocal.copyWith(
            emotion: cloudFile['emotion'] as String?,
            confidence: (cloudFile['confidence'] as num?)?.toDouble(),
            firebaseId: cloudFile['id'] as String,
            downloadUrl: cloudFile['downloadUrl'] as String,
            isCloudStored: true,
          ));
          localItems.remove(existingLocal);
        } else {
          // Add new cloud item
          mergedItems.add(AudioHistoryItem(
            filePath: cloudFile['filePath'] as String,
            fileName: cloudFile['fileName'] as String,
            recordedAt: (cloudFile['uploadedAt'] as Timestamp).toDate(),
            lengthSeconds: -1, // Will be updated when accessed
            emotion: cloudFile['emotion'] as String?,
            confidence: (cloudFile['confidence'] as num?)?.toDouble(),
            firebaseId: cloudFile['id'] as String,
            downloadUrl: cloudFile['downloadUrl'] as String,
            isCloudStored: true,
          ));
        }
      }

      // Add remaining local items
      mergedItems.addAll(localItems);

      // Sort by date
      mergedItems.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

      _items.value = mergedItems;
      _persist();
    } catch (e) {
      print('Error syncing with Firebase: $e');
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _items.value.map((e) => e.toJson()).toList();
    await prefs.setString('audio_history', jsonEncode(list));
  }

  /// Upload local item to Firebase
  Future<void> uploadToFirebase(AudioHistoryItem item) async {
    try {
      final file = File(item.filePath);
      if (!await file.exists()) return;

      final downloadUrl = await firebaseStorageService.uploadAudioFile(file, item.fileName);
      
      // Update item with Firebase data
      final index = _items.value.indexWhere((i) => i.filePath == item.filePath);
      if (index != -1) {
        final updatedItem = item.copyWith(
          downloadUrl: downloadUrl,
          isCloudStored: true,
        );
        updateAt(index, updatedItem);
      }
    } catch (e) {
      print('Error uploading to Firebase: $e');
    }
  }

  /// Update analysis results in Firebase
  Future<void> updateAnalysisInFirebase(AudioHistoryItem item) async {
    if (item.firebaseId != null && item.emotion != null) {
      try {
        await firebaseStorageService.updateAudioAnalysis(
          item.firebaseId!,
          item.emotion!,
          item.confidence ?? 0.0,
        );
      } catch (e) {
        print('Error updating analysis in Firebase: $e');
      }
    }
  }
}

final HistoryController historyController = HistoryController();


