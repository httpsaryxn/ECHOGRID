import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'features/citizen/citizen_shell.dart';
import 'features/rescuer/rescuer_shell.dart';
import 'providers/app_state_provider.dart';
import 'providers/citizen_map_provider.dart';
import 'providers/citizen_provider.dart';
import 'providers/rescuer_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EchoGridApp());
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
            home: state.userRole == UserRole.rescuer
                ? const RescuerShell()
                : const CitizenShell(),
          );
        },
      ),
    );
  }
}
