import 'package:flutter/material.dart';

/// Colours and component styles of AgriVision NTB.
///
/// One paddy green for the app, rice yellow for the main action, amber and red
/// only for warnings. Surfaces are flat with a thin line, so they stay readable
/// in full sun. Text uses the font of the phone, which works without a network.
class AppTheme {
  AppTheme._();

  // Fixed colours, for fills that look the same in light and dark mode
  static const Color primaryGreen = Color(0xFF1F5B35);
  static const Color darkGreen = Color(0xFF17472A);
  static const Color riceYellow = Color(0xFFF4BC3C);
  static const Color onRice = Color(0xFF231A00);

  // Status colours that are readable on both light and dark surfaces
  static const Color successGreen = Color(0xFF2F8050);
  static const Color warningOrange = Color(0xFFB36B00);
  static const Color dangerRed = Color(0xFFC23B2E);
  static const Color infoBlue = Color(0xFF4F7480);

  // Disease severity, from mild to critical
  static const Color severityLow = Color(0xFF6E8F2F);
  static const Color severityMedium = Color(0xFFB88900);
  static const Color severityHigh = Color(0xFFC96A12);
  static const Color severityCritical = Color(0xFFB3261E);

  // Corners
  static const double radiusSmall = 8;
  static const double radiusMedium = 12;
  static const double radiusLarge = 16;

  static final ThemeData lightTheme = _build(AppColors.light, Brightness.light);
  static final ThemeData darkTheme = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primaryGreen,
          brightness: brightness,
        ).copyWith(
          primary: c.green,
          onPrimary: brightness == Brightness.light
              ? Colors.white
              : const Color(0xFF0B2414),
          surface: c.surface,
          onSurface: c.text,
          onSurfaceVariant: c.muted,
          outline: c.muted,
          outlineVariant: c.line,
          error: c.red,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMedium),
    );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      extensions: [c],
    );
    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMedium),
      borderSide: BorderSide(color: c.line),
    );

    final text = base.textTheme.apply(bodyColor: c.text, displayColor: c.text);

    return base.copyWith(
      textTheme: text,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: c.line)),
        titleTextStyle: text.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        shape: shape.copyWith(side: BorderSide(color: c.line)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: shape,
          textStyle: text.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.green,
          side: BorderSide(color: c.green),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: TextStyle(color: c.muted),
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: BorderSide(color: c.green, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: c.surface,
        selectedColor: c.greenTint,
        side: BorderSide(color: c.line),
        labelStyle: text.bodyMedium,
        secondaryLabelStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.green,
        unselectedLabelColor: c.muted,
        indicatorColor: c.green,
        dividerColor: c.line,
        labelStyle: text.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: text.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.greenTint,
        elevation: 0,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? c.green : c.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? c.green : c.muted,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: riceYellow,
        foregroundColor: onRice,
        elevation: 1,
        highlightElevation: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}

/// Colours that change between light and dark mode. Read them with
/// `context.colors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color sunk;
  final Color line;
  final Color text;
  final Color muted;
  final Color green;
  final Color greenTint;
  final Color amber;
  final Color amberTint;
  final Color red;
  final Color redTint;
  final Color info;

  const AppColors({
    required this.background,
    required this.surface,
    required this.sunk,
    required this.line,
    required this.text,
    required this.muted,
    required this.green,
    required this.greenTint,
    required this.amber,
    required this.amberTint,
    required this.red,
    required this.redTint,
    required this.info,
  });

  static const light = AppColors(
    background: Color(0xFFF4F6F3),
    surface: Color(0xFFFFFFFF),
    sunk: Color(0xFFEDF0EB),
    line: Color(0xFFDBE1D9),
    text: Color(0xFF18221B),
    muted: Color(0xFF57645A),
    green: AppTheme.primaryGreen,
    greenTint: Color(0xFFE4EEE6),
    amber: Color(0xFF8A5300),
    amberTint: Color(0xFFFFF1D2),
    red: Color(0xFFB3261E),
    redTint: Color(0xFFFBE9E7),
    info: Color(0xFF3F616C),
  );

  static const dark = AppColors(
    background: Color(0xFF101511),
    surface: Color(0xFF181F1A),
    sunk: Color(0xFF212A23),
    line: Color(0xFF2E3A31),
    text: Color(0xFFEAF0EA),
    muted: Color(0xFFA5B2A8),
    green: Color(0xFF86C79B),
    greenTint: Color(0xFF213628),
    amber: Color(0xFFF2BE5C),
    amberTint: Color(0xFF362A12),
    red: Color(0xFFF2948B),
    redTint: Color(0xFF3B1F1C),
    info: Color(0xFF9EBDC8),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
