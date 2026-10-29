import 'package:flutter/material.dart';

/// Prism colour palette, taken from the web frontend (Tailwind classes).
/// Use `PrismColors.of(context)` in widgets so light/dark mode both work.
class PrismColors {
  final Color background; // page background (#eef3f7)
  final Color card; // cards, lists, app bars
  final Color ink; // headings (#182337)
  final Color inkSoft; // labels (#263345)
  final Color muted; // secondary text (slate-500)
  final Color faint; // hints, timestamps (slate-400)
  final Color field; // input background (#f8fafb)
  final Color border; // borders, dividers (slate-200)
  final Color accent; // links, selected items (#6874d8)
  final Color accentSoft; // selected background (#eef1ff)
  final Color sentBubble; // my messages (#d9f1f2)
  final Color sentText;
  final Color sentMeta;
  final Color receivedBubble;
  final Color blobBlue;
  final Color blobPurple;
  final Color blobMint;

  const PrismColors({
    required this.background,
    required this.card,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.faint,
    required this.field,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.sentBubble,
    required this.sentText,
    required this.sentMeta,
    required this.receivedBubble,
    required this.blobBlue,
    required this.blobPurple,
    required this.blobMint,
  });

  // Same in both modes.
  static const online = Color(0xFF22C55E);
  static const danger = Color(0xFFEF4444);
  static const focus = Color(0xFF7180ED);

  /// Sign in / send button gradient: #31536c -> #707ff1
  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF31536C), Color(0xFF707FF1)],
  );

  /// Logo circle gradient: #234b67 -> #9a72ff
  static const logoGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF234B67), Color(0xFF9A72FF)],
  );

  /// Contact avatar gradient: #4f6175 -> #9ba8b7
  static const avatarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F6175), Color(0xFF9BA8B7)],
  );

  /// Your own profile avatar (purple).
  static const profileGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6D5DF6), Color(0xFFA879FF)],
  );

  static const light = PrismColors(
    background: Color(0xFFEEF3F7),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF182337),
    inkSoft: Color(0xFF263345),
    muted: Color(0xFF64748B),
    faint: Color(0xFF94A3B8),
    field: Color(0xFFF8FAFB),
    border: Color(0xFFE2E8F0),
    accent: Color(0xFF6874D8),
    accentSoft: Color(0xFFEEF1FF),
    sentBubble: Color(0xFFD9F1F2),
    sentText: Color(0xFF19383C),
    sentMeta: Color(0xFF699094),
    receivedBubble: Color(0xFFFFFFFF),
    blobBlue: Color(0xFFDCECFF),
    blobPurple: Color(0xFFEEE2FF),
    blobMint: Color(0xFFDFF5F0),
  );

  static const dark = PrismColors(
    background: Color(0xFF0F1522),
    card: Color(0xFF182132),
    ink: Color(0xFFE8EDF5),
    inkSoft: Color(0xFFCBD5E1),
    muted: Color(0xFF94A3B8),
    faint: Color(0xFF64748B),
    field: Color(0xFF121A29),
    border: Color(0xFF2A3549),
    accent: Color(0xFF8B95F0),
    accentSoft: Color(0xFF232B4D),
    sentBubble: Color(0xFF1F3D42),
    sentText: Color(0xFFD5F1F2),
    sentMeta: Color(0xFF8FB5B8),
    receivedBubble: Color(0xFF1D2738),
    blobBlue: Color(0xFF16233D),
    blobPurple: Color(0xFF241B3E),
    blobMint: Color(0xFF132C29),
  );

  static PrismColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

class AppTheme {
  static ThemeData light() => _build(PrismColors.light, Brightness.light);
  static ThemeData dark() => _build(PrismColors.dark, Brightness.dark);

  static ThemeData _build(PrismColors c, Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: brightness,
    ).copyWith(
      primary: c.accent,
      onPrimary: Colors.white,
      surface: c.card,
      onSurface: c.ink,
      error: PrismColors.danger,
    );

    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(brightness: brightness, useMaterial3: true);

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      dividerColor: c.border,
      textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink),
      appBarTheme: AppBarTheme(
        backgroundColor: c.card,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: c.ink,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.field,
        hintStyle: TextStyle(color: c.faint, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: outline(c.border),
        enabledBorder: outline(c.border),
        focusedBorder: outline(PrismColors.focus, 1.5),
        errorBorder: outline(PrismColors.danger),
        focusedErrorBorder: outline(PrismColors.danger, 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? c.accent : c.border,
        ),
        trackOutlineColor:
            const WidgetStatePropertyAll(Colors.transparent),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.accentSoft,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? c.ink : c.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? c.accent : c.muted,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
