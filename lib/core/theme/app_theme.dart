import 'package:flutter/material.dart';
import 'package:equiaprende/domain/models/inclusion_profile.dart';

class LirmiCategoryPalette {
  const LirmiCategoryPalette({
    required this.pastelBg,
    required this.squircleColor,
    required this.labelColor,
  });

  final Color pastelBg;
  final Color squircleColor;
  final Color labelColor;
}

class AppTheme {
  const AppTheme._();

  // Paleta inspirada en Lirmi Familia (solo modo claro, WCAG 2.2 AA).
  static const Color background = Color(0xFFF7F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color softViolet = Color(0xFFF4F0FA);
  static const Color softVioletAccent = Color(0xFFF0E5FF);
  static const Color softBlueChip = Color(0xFFE8F4FD);
  static const Color searchFill = Color(0xFFF1F3F5);

  static const Color primary = Color(0xFF6600FF);
  static const Color primaryHover = Color(0xFF5605D1);
  static const Color primaryDeep = Color(0xFF370F76);
  static const Color loginGradientTop = Color(0xFF6E24FF);
  static const Color loginGradientBottom = Color(0xFF4B0EA6);

  // Acentos del simbolo tricolor Lirmi y estados semanticos.
  static const Color cyanAccent = Color(0xFF00C0F3);
  static const Color amberAccent = Color(0xFFFFC72C);
  static const Color secondary = Color(0xFF047857);
  static const Color emeraldDot = Color(0xFF10B981);
  static const Color mintBg = Color(0xFFECFDF5);

  static const Color coralUnread = Color(0xFFFE3D2F);
  static const Color errorText = Color(0xFFB91C1C);
  static const Color errorBg = Color(0xFFFEE2E2);

  static const Color textPrimary = Color(0xFF2C2D2E);
  static const Color textSecondary = Color(0xFF555656);
  static const Color textMuted = Color(0xFF5E5F61);
  static const Color hairline = Color(0xFFEEEEEE);
  static const Color inputBorder = Color(0xFF8C8F96);

  static LirmiCategoryPalette categoryPalette(InclusionProfileType type) {
    switch (type) {
      case InclusionProfileType.migrante:
        return const LirmiCategoryPalette(
          pastelBg: Color(0xFFECFDF5),
          squircleColor: Color(0xFF047857),
          labelColor: Color(0xFF047857),
        );
      case InclusionProfileType.nee:
        return const LirmiCategoryPalette(
          pastelBg: Color(0xFFEFF6FF),
          squircleColor: Color(0xFF2563EB),
          labelColor: Color(0xFF1D4ED8),
        );
      case InclusionProfileType.vulnerabilidad:
        return const LirmiCategoryPalette(
          pastelBg: Color(0xFFFFF7ED),
          squircleColor: Color(0xFFC2410C),
          labelColor: Color(0xFF92400E),
        );
      case InclusionProfileType.convivencia:
        return const LirmiCategoryPalette(
          pastelBg: Color(0xFFFDF2F8),
          squircleColor: Color(0xFFDB2777),
          labelColor: Color(0xFFBE185D),
        );
      case InclusionProfileType.mixto:
        return const LirmiCategoryPalette(
          pastelBg: Color(0xFFF4F0FA),
          squircleColor: Color(0xFF6600FF),
          labelColor: Color(0xFF6600FF),
        );
    }
  }

  /// Tarjeta Lirmi Familia: superficie blanca 16dp con sombra sutil y hairline.
  static BoxDecoration lirmiCardDecoration({
    Color? color,
    double radius = 16,
    Color? borderColor,
    bool withShadow = true,
  }) {
    return BoxDecoration(
      color: color ?? surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? hairline,
        width: 1,
      ),
      boxShadow: withShadow
          ? <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ]
          : const <BoxShadow>[],
    );
  }

  /// Panel elevado de login web/movil Lirmi Familia (24-26dp).
  static BoxDecoration lirmiLoginSheetDecoration({double radius = 26}) {
    return BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: const Color(0xFF1E0548).withValues(alpha: 0.24),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }

  static final ThemeData _cachedLight = _buildLight();

  static ThemeData light() => _cachedLight;

  static ThemeData _buildLight() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      error: errorText,
      onError: Colors.white,
      surface: surface,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: inputBorder,
      outlineVariant: hairline,
      surfaceContainerHighest: softViolet,
    );

    final baseTextTheme = Typography.material2021().black;
    final textTheme = baseTextTheme.copyWith(
      headlineSmall: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        height: 1.25,
        letterSpacing: -0.3,
      ),
      titleLarge: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        height: 1.3,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: textPrimary,
        height: 1.35,
      ),
      bodyLarge: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: textPrimary,
        height: 1.5,
      ),
      bodyMedium: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: textSecondary,
        height: 1.48,
      ),
      bodySmall: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: textMuted,
        height: 1.4,
      ),
      labelLarge: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textPrimary,
      ),
    );

    final fullPillShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(9999),
    );
    final outlinedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: inputBorder, width: 1.1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        shape: const Border(
          bottom: BorderSide(color: hairline, width: 1),
        ),
        titleTextStyle: textTheme.titleLarge,
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: outlinedInputBorder,
        enabledBorder: outlinedInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2.0),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorText, width: 1.3),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: errorText, width: 2.0),
        ),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 15),
        hintStyle: const TextStyle(color: textMuted, fontSize: 14),
        prefixIconColor: textMuted,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE0E0E0),
          disabledForegroundColor: const Color(0xFF6B6E75),
          elevation: 0,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          shape: fullPillShape,
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: softViolet,
          foregroundColor: primary,
          side: BorderSide.none,
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: fullPillShape,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: fullPillShape,
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 3,
        highlightElevation: 5,
        shape: fullPillShape,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: softViolet,
        selectedColor: primary,
        secondarySelectedColor: primary,
        side: BorderSide.none,
        showCheckmark: false,
        shape: fullPillShape,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: textSecondary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return primary;
          }
          return const Color(0xFFBFC3CC);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: textMuted,
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        unselectedLabelStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: softVioletAccent,
        indicatorShape: fullPillShape,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: primary, size: 24);
          }
          return const IconThemeData(color: textMuted, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: surface,
        indicatorColor: softVioletAccent,
        indicatorShape: fullPillShape,
        selectedIconTheme: const IconThemeData(color: primary, size: 24),
        unselectedIconTheme: const IconThemeData(color: textMuted, size: 24),
        selectedLabelTextStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: primary,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textMuted,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: hairline,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
