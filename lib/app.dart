import 'package:flutter/material.dart';
import 'package:equiaprende/core/theme/app_theme.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';
import 'package:equiaprende/presentation/screens/home_shell.dart';
import 'package:equiaprende/presentation/screens/login_screen.dart';

class EquiAprendeApp extends StatelessWidget {
  const EquiAprendeApp({
    super.key,
    required this.controller,
    this.requireLogin = false,
  });

  final EquiAprendeController controller;
  final bool requireLogin;

  @override
  Widget build(BuildContext context) {
    final lightTheme = AppTheme.light();
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, Widget? _) {
        return MaterialApp(
          title: 'EquiAprende',
          debugShowCheckedModeBanner: false,
          theme: lightTheme,
          themeMode: ThemeMode.light,
          builder: (BuildContext context, Widget? child) {
            final mediaQuery = MediaQuery.of(context);
            final systemScale = mediaQuery.textScaler.scale(1.0);
            final effectiveScale =
                (systemScale * controller.textScaleFactor).clamp(0.85, 2.0);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(effectiveScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: AnimatedSwitcher(
            duration: controller.enableAnimations
                ? const Duration(milliseconds: 260)
                : Duration.zero,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: controller.isAuthenticated
                ? HomeShell(
                    key: const ValueKey<String>('home_shell'),
                    controller: controller,
                  )
                : LoginScreen(
                    key: const ValueKey<String>('login_screen'),
                    controller: controller,
                  ),
          ),
        );
      },
    );
  }
}
