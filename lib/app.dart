import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/models.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/games/cacho_alalay_screen.dart';
import 'screens/games/cultura_chupistica_screen.dart';
import 'screens/games/impostor_screen.dart';
import 'screens/games/la_ruleta_screen.dart';
import 'screens/games/quien_soy_screen.dart';
import 'screens/games/miradas_screen.dart';
import 'screens/games/toddys_screen.dart';
import 'screens/games/chupiolimpiadas_screen.dart';
import 'screens/games/yo_nunca_screen.dart';
import 'screens/hub/home_hub_screen.dart';
import 'screens/hub/table_hub_screen.dart';
import 'screens/hub/table_lobby_screen.dart';
import 'screens/hub/table_summary_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/rules/rules_and_decks_screen.dart';
import 'state/app_state.dart';
import 'theme/previa_theme.dart';
import 'widgets/app_shell.dart';
import 'widgets/online_room_strip.dart';
import 'widgets/printed_cards.dart';
import 'widgets/printed_dialogs.dart';

class LaPreviaApp extends StatelessWidget {
  const LaPreviaApp({super.key, this.stateOverride});
  final AppState? stateOverride;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) {
        if (stateOverride != null) return stateOverride!;
        return AppState()..init();
      },
      child: Consumer<AppState>(
        builder: (context, state, _) {
          final palette = state.palette;
          return PreviaThemeScope(
            palette: palette,
            child: MaterialApp(
              title: 'LA PREVIA — Juegos de Mesa y Barra',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(
                useMaterial3: true,
                fontFamily: 'Rubik',
                scaffoldBackgroundColor: palette.background,
                colorScheme: ColorScheme(
                  brightness: palette.isDark ? Brightness.dark : Brightness.light,
                  primary: palette.primary,
                  onPrimary: palette.primaryInk,
                  secondary: palette.success,
                  onSecondary: palette.successInk,
                  error: palette.danger,
                  onError: palette.dangerInk,
                  surface: palette.card,
                  onSurface: palette.cardText,
                ),
              ),
              home: const _RootCoordinator(),
            ),
          );
        },
      ),
    );
  }
}

class _RootCoordinator extends StatelessWidget {
  const _RootCoordinator();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = PreviaThemeScope.of(context);

    Widget screen;
    if (state.isLoading) {
      screen = Center(
        child: NotchedTicketCard(
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'LA PREVIA',
                style: PreviaTypography.display(p.cardText, size: 36),
              ),
              const SizedBox(height: 6),
              Text(
                'PREPARANDO LA MESA...',
                style: PreviaTypography.mono(p.mutedText, size: 13),
              ),
            ],
          ),
        ),
      );
    } else if (!state.isAuthenticated) {
      screen = _buildAuthView(state.authView);
    } else {
      screen = Column(
        children: [
          if (state.showHydrationReminder)
            HydrationBanner(onDismiss: state.dismissHydrationReminder),
          Expanded(child: _buildMainView(state)),
          PreviaBottomNav(
            currentTab: state.currentTab,
            onSelect: state.setTab,
          ),
        ],
      );
    }

    return Scaffold(
      body: PreviaBackground(
        child: Stack(
          children: [
            Positioned.fill(child: screen),
            if (state.toast != null)
              Positioned(
                bottom: 86,
                left: 0,
                right: 0,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: PrintedToastOverlay(
                        message: state.toast!.text,
                        isError: state.toast!.isError,
                        onDismiss: state.clearToast,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthView(AuthView view) {
    switch (view) {
      case AuthView.welcome:
        return const WelcomeScreen();
      case AuthView.login:
        return const LoginScreen();
      case AuthView.register:
        return const RegisterScreen();
      case AuthView.forgot:
        return const ForgotPasswordScreen();
    }
  }

  Widget _buildMainView(AppState state) {
    if (state.activeGame != null) {
      final Widget gameWidget;
      switch (state.activeGame!) {
        case GameId.cacho:
          gameWidget = const CachoAlalayScreen();
          break;
        case GameId.cultura:
          gameWidget = const CulturaChupisticaScreen();
          break;
        case GameId.toddys:
          gameWidget = const ToddysScreen();
          break;
        case GameId.chupiolimpiadas:
          gameWidget = const ChupiolimpiadasScreen();
          break;
        case GameId.impostor:
          gameWidget = const ImpostorScreen();
          break;
        case GameId.miradas:
          gameWidget = const MiradasScreen();
          break;
        case GameId.yoNunca:
          gameWidget = const YoNuncaScreen();
          break;
        case GameId.quienSoy:
          gameWidget = const QuienSoyScreen();
          break;
        case GameId.ruleta:
          gameWidget = const LaRuletaScreen();
          break;
      }
      if (state.activeTable?.mode == TableMode.online) {
        return Column(
          children: [
            Expanded(child: gameWidget),
            const OnlineRoomStrip(compact: true),
            const SizedBox(height: 8),
          ],
        );
      }
      return gameWidget;
    }

    switch (state.currentTab) {
      case AppTab.juegos:
        return const HomeHubScreen();
      case AppTab.mesa:
        if (state.activeTable == null) {
          return const TableHubScreen();
        }
        return state.showTableSummary
            ? const TableSummaryScreen()
            : const TableLobbyScreen();
      case AppTab.reglas:
        return const RulesAndDecksScreen();
      case AppTab.perfil:
        return const ProfileScreen();
    }
  }
}
