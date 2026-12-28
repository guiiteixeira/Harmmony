import 'app_mode.dart';
import 'auth_service.dart';
import 'demo_services.dart';
import 'firebase_services.dart';
import 'playlists_repository.dart';
import 'youtube_service.dart';

/// Holds both backends so a single build can offer Firebase
/// login/register and demo mode side by side.
///
/// [firebaseAuth]/[firebasePlaylists] are null when Firebase
/// initialization failed (e.g. missing config on a platform); the UI then
/// keeps demo mode available and shows a clear error instead of
/// crashing.
class AppServices {
  AppServices({
    required this.demoAuth,
    required this.demoPlaylists,
    this.firebaseAuth,
    this.firebasePlaylists,
    this.firebaseError,
    YoutubeService? youtube,
    this.forceDemo = demoModeForced,
  }) : youtube = youtube ?? YoutubeService();

  factory AppServices.firebaseAvailable() {
    return AppServices(
      demoAuth: DemoAuthService(),
      demoPlaylists: DemoPlaylistsRepository(),
      firebaseAuth: FirebaseAuthService(),
      firebasePlaylists: FirebasePlaylistsRepository(),
    );
  }

  factory AppServices.firebaseUnavailable(Object error) {
    return AppServices(
      demoAuth: DemoAuthService(),
      demoPlaylists: DemoPlaylistsRepository(),
      firebaseError: error,
    );
  }

  final DemoAuthService demoAuth;
  final DemoPlaylistsRepository demoPlaylists;
  final AuthService? firebaseAuth;
  final PlaylistsRepository? firebasePlaylists;
  final Object? firebaseError;
  final YoutubeService youtube;

  /// True when built/run with `--dart-define=DEMO_MODE=true`.
  final bool forceDemo;

  bool get firebaseAvailable =>
      firebaseAuth != null && firebasePlaylists != null;

  AuthService authFor(AppUser user) => user.isDemo ? demoAuth : firebaseAuth!;

  PlaylistsRepository playlistsFor(AppUser user) =>
      user.isDemo ? demoPlaylists : firebasePlaylists!;
}
