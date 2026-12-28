import 'app_mode.dart';

/// Authentication, abstracted so screens never call Firebase directly.
///
/// Implemented by `FirebaseAuthService` (Firebase Auth + the Firestore
/// `user` collection, as in 2020) and `DemoAuthService` (local session,
/// no account).
abstract class AuthService {
  AppMode get mode;

  /// The currently signed-in user, if any.
  Future<AppUser?> currentUser();

  Future<AppUser> signIn(String email, String password);

  /// Creates the account and stores the display name.
  Future<AppUser> signUp(String name, String email, String password);

  Future<void> signOut();

  /// Display name for the settings screen, if known.
  Future<String?> getUserName(String userId);
}
