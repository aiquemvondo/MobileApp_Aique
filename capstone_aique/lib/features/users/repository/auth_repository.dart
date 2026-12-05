import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Return the currently authenticated user.
  User? get currentUser => _auth.currentUser;

  // Listen for authentication state changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register a new user.
  Future<UserCredential> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await credential.user?.updateDisplayName(fullName.trim());

    await credential.user?.reload();

    return credential;
  }

  // Log in an existing user.
  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Send a password reset email.
  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Log out the current user.
  Future<void> logout() async {
    await _auth.signOut();
  }
}
