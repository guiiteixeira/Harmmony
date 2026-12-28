import 'package:flutter_test/flutter_test.dart';
import 'package:harmmony/models/playlist.dart';
import 'package:harmmony/pages/login.dart';
import 'package:harmmony/pages/video_screen.dart';
import 'package:harmmony/services/app_mode.dart';
import 'package:harmmony/services/app_services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  AppServices demoOnlyServices() =>
      AppServices.firebaseUnavailable(Exception('no firebase in tests'));

  testWidgets('login shows Firebase entry and demo entry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: Login(services: demoOnlyServices())),
    );
    expect(find.text('Entrar'), findsOneWidget);
    expect(find.text('Entrar em modo demo'), findsOneWidget);
    expect(find.text('Não tenho cadastro'), findsOneWidget);
  });

  testWidgets('entering demo mode lands on home with seeded search', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: Login(services: demoOnlyServices())),
    );
    await tester.tap(find.text('Entrar em modo demo'));
    await tester.pumpAndSettle();

    expect(find.text('Bem Vindo ao Harmmony!'), findsOneWidget);
    expect(find.text('Modo demo — dados fictícios'), findsOneWidget);

    // Demo search needs no API key: it filters the seeded catalog.
    await tester.enterText(find.byType(TextField), 'queen');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Bohemian Rhapsody'), findsOneWidget);
  });

  testWidgets('empty playlist player screen explains instead of crashing', (
    tester,
  ) async {
    final services = demoOnlyServices();
    final user = services.demoAuth.enterDemo();
    await tester.pumpWidget(
      MaterialApp(
        home: VideoScreen(
          services: services,
          user: user,
          playlist: Playlist(id: 'vazia', name: 'Vazia', user: user.id),
        ),
      ),
    );
    expect(find.textContaining('ainda não tem músicas'), findsOneWidget);
    expect(user.mode, AppMode.demo);
  });
}
