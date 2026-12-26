import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/citizen/citizen_shell.dart';
import 'features/rescuer/rescuer_shell.dart';
import 'providers/app_state_provider.dart';
import 'providers/citizen_map_provider.dart';
import 'providers/citizen_provider.dart';
import 'providers/rescuer_provider.dart';
import 'services/supabase_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EchoGridApp());
  unawaited(SupabaseService.initialize());
}

class EchoGridApp extends StatelessWidget {
  const EchoGridApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppStateProvider>(
          create: (_) => AppStateProvider(),
        ),
        ChangeNotifierProvider<CitizenProvider>(
          create: (_) => CitizenProvider(),
        ),
        ChangeNotifierProvider<CitizenMapProvider>(
          create: (_) => CitizenMapProvider(),
        ),
        ChangeNotifierProvider<RescuerProvider>(
          create: (_) => RescuerProvider(),
        ),
      ],
      child: Consumer<AppStateProvider>(
        builder: (_, AppStateProvider state, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: EchoTheme.forState(state.appMode, state.userRole),
            themeAnimationDuration: state.shouldDisableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 220),
            home: _buildHome(context, state),
          );
        },
      ),
    );
  }

  Widget _buildHome(BuildContext context, AppStateProvider state) {
    if (state.showAuthGate) {
      return const AuthScreen();
    }
    if (state.userRole == UserRole.rescuer) {
      final bool showPendingBanner = state.isAuthenticated && !state.isVerified;
      if (!showPendingBanner) {
        return const RescuerShell();
      }
      return Column(
        children: <Widget>[
          Material(
            color: const Color(0xFF261C06),
            child: SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: EchoTheme.tacticalAmber.withValues(alpha: 0.45),
                      width: 0.8,
                    ),
                  ),
                ),
                child: const Row(
                  children: <Widget>[
                    Icon(
                      Icons.hourglass_top_rounded,
                      size: 14,
                      color: EchoTheme.tacticalAmber,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'RESCUE VERIFICATION PENDING · Awaiting server approval',
                        style: TextStyle(
                          color: EchoTheme.tacticalAmber,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: const RescuerShell(),
            ),
          ),
        ],
      );
    }
    return const CitizenShell();
  }
}
