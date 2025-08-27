import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user.dart';

abstract class AuthService {
  ValueListenable<AuthUser?> get authState;
  AuthUser? get currentUser;

  Future<AuthUser?> signInAnonymously();
  Future<AuthUser?> signInWithEmailAndPassword(String email, String password);
  Future<AuthUser?> createUserWithEmailAndPassword(String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
}

class FirebaseAuthService implements AuthService {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ValueNotifier<AuthUser?> _state = ValueNotifier<AuthUser?>(null);

  FirebaseAuthService() {
    _auth.authStateChanges().listen((firebase_auth.User? user) {
      if (user != null) {
        _state.value = AuthUser(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
          photoUrl: user.photoURL,
        );
      } else {
        _state.value = null;
      }
    });
  }

  @override
  ValueListenable<AuthUser?> get authState => _state;

  @override
  AuthUser? get currentUser => _state.value;

  @override
  Future<AuthUser?> signInAnonymously() async {
    try {
      final result = await _auth.signInAnonymously();
      if (result.user != null) {
        return AuthUser(
          uid: result.user!.uid,
          email: result.user!.email,
          displayName: result.user!.displayName,
          photoUrl: result.user!.photoURL,
        );
      }
      return null;
    } catch (e) {
      print('Anonymous sign-in error: $e');
      rethrow;
    }
  }

  @override
  Future<AuthUser?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      if (result.user != null) {
        return AuthUser(
          uid: result.user!.uid,
          email: result.user!.email,
          displayName: result.user!.displayName,
          photoUrl: result.user!.photoURL,
        );
      }
      return null;
    } catch (e) {
      print('Email sign-in error: $e');
      rethrow;
    }
  }

  @override
  Future<AuthUser?> createUserWithEmailAndPassword(String email, String password) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      if (result.user != null) {
        // Create user document in Firestore
        await _firestore.collection('users').doc(result.user!.uid).set({
          'email': email,
          'createdAt': FieldValue.serverTimestamp(),
          'lastLoginAt': FieldValue.serverTimestamp(),
        });
        
        return AuthUser(
          uid: result.user!.uid,
          email: result.user!.email,
          displayName: result.user!.displayName,
          photoUrl: result.user!.photoURL,
        );
      }
      return null;
    } catch (e) {
      print('User creation error: $e');
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      print('Sign out error: $e');
      rethrow;
    }
  }

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      print('Password reset error: $e');
      rethrow;
    }
  }
}

// Fallback to mock service if Firebase is not available
class MockAuthService implements AuthService {
  final ValueNotifier<AuthUser?> _state = ValueNotifier<AuthUser?>(null);

  @override
  ValueListenable<AuthUser?> get authState => _state;

  @override
  AuthUser? get currentUser => _state.value;

  @override
  Future<AuthUser?> signInAnonymously() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final user = AuthUser(uid: 'mock-${DateTime.now().millisecondsSinceEpoch}');
    _state.value = user;
    return user;
  }

  @override
  Future<AuthUser?> signInWithEmailAndPassword(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final user = AuthUser(
      uid: 'mock-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: email.split('@')[0],
    );
    _state.value = user;
    return user;
  }

  @override
  Future<AuthUser?> createUserWithEmailAndPassword(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 400));
    final user = AuthUser(
      uid: 'mock-${DateTime.now().millisecondsSinceEpoch}',
      email: email,
      displayName: email.split('@')[0],
    );
    _state.value = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _state.value = null;
  }

  @override
  Future<void> resetPassword(String email) async {
    await Future.delayed(const Duration(milliseconds: 200));
    // Mock implementation
  }
}

// Initialize the appropriate auth service
AuthService get authService {
  try {
    return FirebaseAuthService();
  } catch (e) {
    print('Firebase not available, using mock service: $e');
    return MockAuthService();
  }
}


