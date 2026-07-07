import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// The single source of truth for "who is logged in and what is their
/// role". HomeScreen listens to this to decide which dashboard to route
/// the user to; every screen that needs the current user reads it from
/// here rather than calling FirebaseAuth directly.
class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthProvider({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository() {
    _authSubscription = _authRepository.authStateChanges.listen(_onAuthChanged);
  }

  AuthStatus status = AuthStatus.unknown;
  UserModel? userProfile;
  bool isLoading = false;
  String? errorMessage;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<UserModel?>? _profileSubscription;

  Future<void> _onAuthChanged(User? firebaseUser) async {
    await _profileSubscription?.cancel();

    if (firebaseUser == null) {
      status = AuthStatus.unauthenticated;
      userProfile = null;
      notifyListeners();
      return;
    }

    // Keep the profile live so a role change or name edit reflects
    // immediately without requiring a re-login.
    _profileSubscription =
        _authRepository.watchUserProfile(firebaseUser.uid).listen((profile) {
      userProfile = profile;
      status = profile != null
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated;
      notifyListeners();
    });
  }

  Future<bool> signIn({required String email, required String password}) async {
    return _runAuthAction(() async {
      userProfile = await _authRepository.signIn(email: email, password: password);
    });
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    return _runAuthAction(() async {
      userProfile = await _authRepository.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
    });
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    return _runAuthAction(() => _authRepository.sendPasswordResetEmail(email));
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
    userProfile = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Runs an auth action with consistent loading/error state handling so
  /// every screen doesn't have to reimplement try/catch + setState.
  Future<bool> _runAuthAction(Future<void> Function() action) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await action();
      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      // Log the raw error to the console to help diagnose issues during
      // registration/sign-in (useful when running the app locally).
      // Keep the user-facing message unchanged.
      debugPrint('Auth error: $e');
      isLoading = false;
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
