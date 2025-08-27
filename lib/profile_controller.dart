import 'dart:typed_data';
import 'package:flutter/material.dart';

class UserProfile {
  final String displayName;
  final Uint8List? avatarBytes;
  final String? email;
  final bool notificationsEnabled;
  final bool isPrivate;
  final String languageCode; // e.g., 'en', 'hi'

  const UserProfile({
    required this.displayName,
    this.avatarBytes,
    this.email,
    this.notificationsEnabled = true,
    this.isPrivate = false,
    this.languageCode = 'en',
  });

  UserProfile copyWith({
    String? displayName,
    Uint8List? avatarBytes,
    String? email,
    bool? notificationsEnabled,
    bool? isPrivate,
    String? languageCode,
  }) => UserProfile(
        displayName: displayName ?? this.displayName,
        avatarBytes: avatarBytes ?? this.avatarBytes,
        email: email ?? this.email,
        notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
        isPrivate: isPrivate ?? this.isPrivate,
        languageCode: languageCode ?? this.languageCode,
      );
}

final ValueNotifier<UserProfile> userProfileNotifier = ValueNotifier<UserProfile>(
  const UserProfile(displayName: 'Your Name'),
);


