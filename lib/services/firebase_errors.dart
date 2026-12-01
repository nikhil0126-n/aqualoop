import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

/// Errors thrown by Firebase mapped to friendly, user-facing messages.
String friendlyAuthError(Object error) {
  if (error is fb.FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with that email.';
      case 'weak-password':
        return 'Password must be at least 6 characters long.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Please check your network.';
      case 'requires-recent-login':
        return 'Please log in again to complete this action.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
  if (error is Exception) {
    // Show our own readable messages (OTP errors, reset errors, etc.).
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }
  return 'Something went wrong. Please try again.';
}

/// Friendly message for Firestore errors (rules, offline, etc.).
String friendlyFirestoreError(Object error) {
  if (error is FirebaseException && error.plugin == 'cloud_firestore') {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to do that.';
      case 'unavailable':
        return 'Cannot reach the database. Check your connection.';
      case 'not-found':
        return 'The requested record was not found.';
      case 'already-exists':
        return 'That record already exists.';
      case 'resource-exhausted':
        return 'Database quota exceeded. Please try again later.';
      default:
        return error.message ?? 'Database error. Please try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}
