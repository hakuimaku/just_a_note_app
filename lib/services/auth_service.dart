import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String? photoUrl;

  const AuthUser({
    required this.uid,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  factory AuthUser.fromFirebaseUser(User user) {
    return AuthUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }
}

class AuthService {
  bool _googleInitialized = false;

  FirebaseAuth? get _auth =>
      Firebase.apps.isNotEmpty ? FirebaseAuth.instance : null;

  AuthUser? get currentUser {
    final user = _auth?.currentUser;
    return user == null ? null : AuthUser.fromFirebaseUser(user);
  }

  Stream<AuthUser?> get authStateChanges {
    final auth = _auth;
    if (auth == null) return const Stream.empty();
    return auth.authStateChanges().map(
      (user) => user == null ? null : AuthUser.fromFirebaseUser(user),
    );
  }

  Future<AuthUser?> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) {
      throw StateError('Firebase chưa được khởi tạo.');
    }
    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: '816734272397-m956d68nlub8btt2i3r6b86r6kj179hg.apps.googleusercontent.com',
      );
      _googleInitialized = true;
    }

    try {
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw StateError('Không lấy được idToken từ Google.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCred = await auth.signInWithCredential(credential);
      final user = userCred.user;
      return user == null ? null : AuthUser.fromFirebaseUser(user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _auth?.signOut();
  }
}
