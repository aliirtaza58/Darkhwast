import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LoginError {
  wrongCode,
  codeExpired,
  noInternet,
  tooManyTries,
  smsUnavailable,
  other,
}

class AuthService {
  String phone = '';
  String? _verificationId;
  int? _resendToken;

  bool get signedIn => FirebaseAuth.instance.currentUser != null;

  // Deletes the Firebase account. Firebase may refuse when the last sign-in
  // was long ago; the user is then signed out, and the account holds only
  // the phone number.
  Future<void> deleteAccount() async {
    try {
      await FirebaseAuth.instance.currentUser?.delete();
    } on FirebaseAuthException {
      await FirebaseAuth.instance.signOut();
    }
    phone = '';
  }

  // Also fires when Android reads the SMS by itself.
  Stream<bool> get signedInChanges =>
      FirebaseAuth.instance.authStateChanges().map((user) => user != null);

  // Finishes when the code is sent. Throws a LoginError if it cannot be sent.
  Future<void> sendCode(String mobile) async {
    // a late sign-in from an earlier number must not carry over
    if (signedIn) await FirebaseAuth.instance.signOut();
    if (mobile != phone) _resendToken = null;
    phone = mobile;
    final done = Completer<void>();
    void fail(Object error) {
      if (!done.isCompleted) done.completeError(error);
    }

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+92${mobile.replaceAll('-', '').substring(1)}',
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          try {
            await FirebaseAuth.instance.signInWithCredential(credential);
            if (!done.isCompleted) done.complete();
          } on FirebaseAuthException catch (e) {
            fail(_loginError(e));
          }
        },
        verificationFailed: (e) => fail(_loginError(e)),
        codeSent: (id, token) {
          _verificationId = id;
          _resendToken = token;
          if (!done.isCompleted) done.complete();
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } on FirebaseAuthException catch (e) {
      fail(_loginError(e));
    }
    return done.future;
  }

  Future<void> verify(String code) async {
    final id = _verificationId;
    if (id == null) throw LoginError.other;
    try {
      await FirebaseAuth.instance.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
      );
    } on FirebaseAuthException catch (e) {
      throw _loginError(e);
    }
  }

  LoginError _loginError(FirebaseAuthException e) {
    // the free Firebase plan refuses every number except the test number
    if ('${e.code} ${e.message}'.toLowerCase().contains('billing')) {
      return LoginError.smsUnavailable;
    }
    return switch (e.code) {
      'invalid-verification-code' => LoginError.wrongCode,
      'session-expired' => LoginError.codeExpired,
      'network-request-failed' => LoginError.noInternet,
      'too-many-requests' || 'quota-exceeded' => LoginError.tooManyTries,
      'operation-not-allowed' => LoginError.smsUnavailable,
      _ => LoginError.other,
    };
  }
}

final authProvider = Provider<AuthService>((ref) => AuthService());
