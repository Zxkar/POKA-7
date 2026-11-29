import 'package:firebase_auth/firebase_auth.dart';
import '../config/auth_config.dart';

class AuthException implements Exception {
  final String message;
  final String? code;

  const AuthException(this.message, {this.code});

  @override
  String toString() => message;
}

class AuthService {
  final FirebaseAuth _auth;

  AuthService(this._auth);

  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> signInWithUsername({
    required String username,
    required String password,
  }) async {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty || password.isEmpty) {
      throw const AuthException('USERNAME ATAU PASSWORD SALAH');
    }

    final email = AuthConfig.resolveEmail(trimmedUser);
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      // Never disclose which field (username vs password) is incorrect.
      if (e.code == 'network-request-failed') {
        throw AuthException(
          'KONEKSI FIREBASE GAGAL (${e.code})',
          code: e.code,
        );
      }
      if (e.code == 'too-many-requests') {
        throw AuthException(
          'TERLALU BANYAK PERCOBAAN LOGIN — COBA LAGI NANTI',
          code: e.code,
        );
      }
      throw AuthException(
        'USERNAME ATAU PASSWORD SALAH',
        code: e.code,
      );
    } catch (e) {
      throw AuthException('AUTENTIKASI GAGAL: $e');
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
