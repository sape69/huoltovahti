
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static final Future<void> _googleInitialization =
      GoogleSignIn.instance.initialize();

  static Stream<User?> get authStateChanges {
    return _auth.authStateChanges();
  }

  static User? get currentUser => _auth.currentUser;

  /// Kirjautuminen sähköpostilla ja salasanalla.
  static Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Uuden käyttäjän rekisteröinti.
  static Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    return _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  /// Google-kirjautuminen Androidilla ja Webissä.
  static Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      final GoogleAuthProvider provider = GoogleAuthProvider();

      return _auth.signInWithPopup(provider);
    }

    await _googleInitialization;

    final GoogleSignInAccount googleUser =
        await GoogleSignIn.instance.authenticate();

    final String? idToken = googleUser.authentication.idToken;

    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-google-id-token',
        message: 'Google-kirjautuminen ei palauttanut tunnistustunnusta.',
      );
    }

    final OAuthCredential credential = GoogleAuthProvider.credential(
      idToken: idToken,
    );

    return _auth.signInWithCredential(credential);
  }

  /// Uloskirjautuminen.
  static Future<void> signOut() async {
    await _auth.signOut();

    if (!kIsWeb) {
      await _googleInitialization;
      await GoogleSignIn.instance.signOut();
    }
  }

  /// Salasanan palautus sähköpostiin.
  static Future<void> sendPasswordResetEmail({
    required String email,
  }) async {
    await _auth.sendPasswordResetEmail(
      email: email.trim(),
    );
  }
}
