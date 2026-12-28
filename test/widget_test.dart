import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:la_previa/app.dart';
import 'package:la_previa/data/default_decks.dart';
import 'package:la_previa/models/models.dart';
import 'package:la_previa/services/supabase_service.dart';
import 'package:la_previa/state/app_state.dart';
import 'package:la_previa/theme/previa_theme.dart';

void main() {
  setUpAll(() {
    SupabaseService.skipInitForTesting = true;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Default decks provide 120+ Cultura topics, Impostor words, Miradas and Yo Nunca', () {
    expect(DefaultDecksData.culturaTopics.length, greaterThanOrEqualTo(120));
    expect(DefaultDecksData.yoNuncaPrompts.length, greaterThanOrEqualTo(60));
    expect(DefaultDecksData.impostorWords.length, greaterThanOrEqualTo(50));
    expect(DefaultDecksData.miradasPrompts.length, greaterThanOrEqualTo(40));
    expect(DefaultDecksData.toddysRules.length, 6);
    expect(DefaultDecksData.rouletteSlices.length, greaterThanOrEqualTo(6));
  });

  testWidgets('Auth screens: Welcome -> Register validation -> Login -> Forgot',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    await state.init();

    await tester.pumpWidget(LaPreviaApp(stateOverride: state));
    await tester.pumpAndSettle();

    // 01 Bienvenida on narrow 360px screen
    expect(find.text('PREVIA'), findsOneWidget);
    await tester.tap(find.text('ENTRAR'));
    await tester.pumpAndSettle();

    // 02 Iniciar Sesión
    expect(find.text('INICIAR SESIÓN'), findsOneWidget);
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();

    // 03b Recuperar Contraseña
    expect(find.text('RECUPERAR CLAVE'), findsOneWidget);
    await tester.tap(find.text('VOLVER AL ACCESO'));
    await tester.pumpAndSettle();

    // Switch to 03 Registro
    await tester.tap(find.text('REGISTRO'));
    await tester.pumpAndSettle();
    expect(find.text('CREAR CUENTA'), findsWidgets);

    // Try submitting empty -> clear inline validation
    await tester.tap(find.text('CREAR CUENTA').last);
    await tester.pumpAndSettle();
    expect(find.text('Ingresa un apodo de al menos 2 caracteres.'), findsOneWidget);
  });

  testWidgets('Full navigation: Guest -> Hub -> Themes -> Table -> All 6 Games -> Summary -> Profile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    await state.init();

    await tester.pumpWidget(LaPreviaApp(stateOverride: state));
    await tester.pumpAndSettle();

    expect(find.text('ENTRAR'), findsOneWidget);
    expect(find.text('REGISTRARSE'), findsOneWidget);
    await tester.tap(find.text('ENTRAR COMO INVITADO'));
    await tester.pumpAndSettle();
    expect(find.text('TU APODO'), findsOneWidget);
    await tester.tap(find.text('ENTRAR').last);
    await tester.pumpAndSettle();
    state.clearToast();
    await tester.pumpAndSettle();

    // Arranca primero en MESA para crear la mesa de forma intuitiva
    expect(find.text('CREAR NUEVA MESA'), findsOneWidget);
    final crearBtn = find.text('CREAR MESA').last;
    await tester.ensureVisible(crearBtn);
    await tester.tap(crearBtn);
    await tester.pumpAndSettle();

    // 06 Lobby de Mesa
    expect(find.text('JUGADORES (1)'), findsOneWidget);
    await state.addLocalPlayer(nickname: 'Sofi', avatarId: AvatarId.mug);
    await tester.pumpAndSettle();
    expect(find.text('JUGADORES (2)'), findsOneWidget);

    // Ir a JUEGOS
    await tester.tap(find.text('JUEGOS'));
    await tester.pumpAndSettle();

    // 04 Elige el Juego
    expect(find.text('ELIGE EL JUEGO'), findsOneWidget);
    expect(find.text('CACHO ALALAY'), findsOneWidget);
    expect(find.text('CULTURA CHUPÍSTICA'), findsOneWidget);
    expect(find.text('TODDYS'), findsOneWidget);
    expect(find.text('YO NUNCA'), findsOneWidget);
    expect(find.text('¿QUIÉN SOY?'), findsOneWidget);
    expect(find.text('LA RULETA'), findsOneWidget);

    // Cycle theme PAÑO -> PAPEL -> PIZARRA -> PAÑO
    expect(state.themeId, PreviaThemeId.pano);
    await tester.tap(find.text('PAÑO'));
    await tester.pumpAndSettle();
    expect(state.themeId, PreviaThemeId.papel);
    await tester.tap(find.text('PAPEL'));
    await tester.pumpAndSettle();
    expect(state.themeId, PreviaThemeId.pizarra);
    await tester.tap(find.text('PIZARRA'));
    await tester.pumpAndSettle();
    expect(state.themeId, PreviaThemeId.pano);

    // Launch Cacho Alalay
    await tester.tap(find.text('CACHO ALALAY'));
    await tester.pumpAndSettle();

    expect(find.text('HABILITACIÓN'), findsOneWidget);
    expect(find.text('ANOTADOR'), findsNothing);
    expect(find.text('TODOS TOMARON · EMPEZAR'), findsOneWidget);
    await tester.tap(find.text('TODOS TOMARON · EMPEZAR'));
    await tester.pumpAndSettle();
    expect(find.text('ANOTADOR'), findsOneWidget);
    expect(find.text('TIRAR (2)'), findsOneWidget);
    await tester.tap(find.text('TIRAR (2)'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('TIRAR (1)'), findsOneWidget);

    // Toggle Tapado & peek button
    await tester.tap(find.text('TAPADO'));
    await tester.pumpAndSettle();
    expect(find.text('MANTENER PARA ESPIAR'), findsOneWidget);
    await tester.tap(find.text('TAPADO'));
    await tester.pumpAndSettle();

    // Launch Cultura Chupística
    await state.launchGame(GameId.cultura);
    await tester.pumpAndSettle();
    expect(find.text('LISTO · SIGUIENTE'), findsOneWidget);
    await tester.tap(find.text('LISTO · SIGUIENTE'));
    await tester.pumpAndSettle();

    // Launch Toddys (1 die game)
    await state.launchGame(GameId.toddys);
    await tester.pumpAndSettle();
    expect(find.text('TIRAR DADO'), findsOneWidget);
    await tester.tap(find.text('TIRAR DADO'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('SIGUIENTE TURNO'), findsOneWidget);

    // Launch Impostor
    await state.launchGame(GameId.impostor);
    await tester.pumpAndSettle();
    expect(find.text('CONFIGURAR RONDA'), findsOneWidget);

    // Launch Miradas
    await state.launchGame(GameId.miradas);
    await tester.pumpAndSettle();
    expect(find.text('REVELAR PREGUNTA'), findsOneWidget);

    // Launch Yo Nunca
    await state.launchGame(GameId.yoNunca);
    await tester.pumpAndSettle();
    expect(find.text('SIGUIENTE FRASE'), findsOneWidget);
    await tester.tap(find.text('SIGUIENTE FRASE'));
    await tester.pumpAndSettle();

    // Launch ¿Quién Soy?
    await state.launchGame(GameId.quienSoy);
    await tester.pumpAndSettle();
    expect(find.text('EMPEZAR (01:00)'), findsOneWidget);

    // Launch La Ruleta
    await state.launchGame(GameId.ruleta);
    await tester.pumpAndSettle();
    expect(find.text('GIRAR RULETA'), findsOneWidget);

    // Launch Chupiolimpiadas
    await state.launchGame(GameId.chupiolimpiadas);
    await tester.pumpAndSettle();
    expect(find.text('CHUPIOLIMPIADAS'), findsOneWidget);
    expect(find.text('TIRAR 2 DADOS'), findsOneWidget);

    // Visit Reglas y Mazos
    await tester.tap(find.text('REGLAS'));
    await tester.pumpAndSettle();
    expect(find.text('GUÍA RÁPIDA'), findsOneWidget);
    expect(find.text('EDITOR DE MAZOS'), findsOneWidget);
    await tester.tap(find.text('EDITOR DE MAZOS'));
    await tester.pumpAndSettle();
    expect(find.text('TODDYS (1–6)'), findsOneWidget);

    // Visit Perfil y Ajustes
    await tester.tap(find.text('PERFIL'));
    await tester.pumpAndSettle();
    expect(find.text('PERFIL Y AJUSTES'), findsOneWidget);
    expect(find.text('APARIENCIA'), findsOneWidget);
    expect(find.text('CERRAR SESIÓN'), findsOneWidget);

    // Open Table Summary and close table into History
    state.openSummary();
    await tester.pumpAndSettle();
    expect(find.text('TABLA DE LA NOCHE'), findsOneWidget);
    await state.closeTable();
    await tester.pumpAndSettle();
    expect(state.history.length, 1);
  });

  testWidgets('Sin overflows en pantalla estrecha (320px)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final state = AppState();
    await state.init();

    await tester.pumpWidget(LaPreviaApp(stateOverride: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ENTRAR COMO INVITADO'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENTRAR').last);
    await tester.pumpAndSettle();
    state.clearToast();
    await tester.pumpAndSettle();

    final crearBtn = find.text('CREAR MESA').last;
    await tester.ensureVisible(crearBtn);
    await tester.tap(crearBtn);
    await tester.pumpAndSettle();
    await state.addLocalPlayer(nickname: 'Alejandro', avatarId: AvatarId.mug);
    await tester.pumpAndSettle();

    await tester.tap(find.text('JUEGOS'));
    await tester.pumpAndSettle();

    for (final g in GameId.values) {
      await state.launchGame(g);
      await tester.pumpAndSettle();
    }
  });
}
