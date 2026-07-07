import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Coordinates authentication with user profile storage. This is what the
/// Provider layer talks to — it never touches AuthService/FirestoreService
/// directly.
class AuthRepository {
  final AuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepository({
    AuthService? authService,
    FirestoreService? firestoreService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreService();

  Stream<User?> get authStateChanges => _authService.authStateChanges;

  User? get currentUser => _authService.currentUser;

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _authService.signIn(
      email: email,
      password: password,
    );
    final uid = credential.user!.uid;
    final userDoc = await _firestoreService.getUser(uid);
    if (userDoc == null) {
      throw Exception(
        'Account exists but profile data is missing. Contact support.',
      );
    }
    return userDoc;
  }

  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    final credential = await _authService.register(
      email: email,
      password: password,
    );
    final uid = credential.user!.uid;

    final user = UserModel(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      role: role,
      createdAt: DateTime.now(),
    );

    await _firestoreService.createUserDocument(user);
    return user;
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _authService.sendPasswordResetEmail(email);
  }

  Future<UserModel?> fetchUserProfile(String uid) {
    return _firestoreService.getUser(uid);
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    return _firestoreService.watchUser(uid);
  }

  Future<void> signOut() => _authService.signOut();
}
