import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../repository/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository = AuthRepository();

  StreamSubscription<User?>? _authSubscription;

  User? _user;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _user != null;

  String get username => _user?.displayName ?? 'User';

  String get email => _user?.email ?? '';

  // Constructor
  AuthProvider() {
    _authSubscription = _repository.authStateChanges.listen((user) {
      _user = user;
      _isInitialized = true;
      notifyListeners();
    });
  }

  // Register
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return _execute(() async {
      await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );

      _user = _repository.currentUser;
    });
  }

  // Login
  Future<bool> login({required String email, required String password}) async {
    return _execute(() async {
      await _repository.login(email: email, password: password);

      _user = _repository.currentUser;
    });
  }

  // Password recovery
  Future<bool> resetPassword({required String email}) async {
    return _execute(() async {
      await _repository.resetPassword(email: email);
    });
  }

  // Logout
  Future<bool> logout() async {
    return _execute(() async {
      await _repository.logout();
      _user = null;
    });
  }

  // Clear previous errors
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // Shared operation handler
  Future<bool> _execute(Future<void> Function() operation) async {
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await operation();
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e.code);
      return false;
    } catch (_) {
      _errorMessage = 'An unexpected error occurred. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // User-friendly Firebase error messages
  String _getErrorMessage(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';

      case 'email-already-in-use':
        return 'An account already exists with this email.';

      case 'weak-password':
        return 'Please choose a stronger password.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Check your internet connection and try again.';

      default:
        return 'Authentication failed. Please try again.';
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
