import 'package:material_ui/material_ui.dart';

const organize = Color(0xff3973c6);
const keep = Color(0xff27865b);
const remove = Color(0xffdc4545);

ThemeData appTheme(bool dark) {
  const ink = Color(0xff1c1c1e);
  const pale = Color(0xfff1f1ef);
  final foreground = dark ? pale : ink;
  final surface = dark ? ink : Colors.white;
  final muted = dark ? const Color(0xffababaa) : const Color(0xff5d5f5d);
  final outline = dark ? const Color(0xff2f3130) : const Color(0xffe2e3e1);
  final colors =
      ColorScheme.fromSeed(
        seedColor: ink,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: foreground,
        onPrimary: surface,
        surface: surface,
        onSurface: foreground,
        onSurfaceVariant: muted,
        outline: outline,
        surfaceContainer: dark ? const Color(0xff27272a) : pale,
      );
  TextStyle type(
    double size,
    double line,
    FontWeight weight, {
    double spacing = 0,
    Color? color,
  }) => TextStyle(
    fontFamily: 'Inter',
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: spacing,
    color: color ?? foreground,
  );
  final label = type(14, 20, FontWeight.w500);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const padding = EdgeInsets.symmetric(vertical: 12, horizontal: 16);
  return ThemeData(
    colorScheme: colors,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: dark
        ? const Color(0xff121213)
        : const Color(0xfff7f7f5),
    textTheme: TextTheme(
      headlineLarge: type(24, 32, FontWeight.w600, spacing: -.4),
      headlineMedium: type(20, 28, FontWeight.w600, spacing: -.3),
      titleMedium: type(16, 22, FontWeight.w600, spacing: -.1),
      bodyMedium: type(14, 20, FontWeight.w400),
      bodySmall: type(13, 18, FontWeight.w400, color: muted),
      labelLarge: label,
      labelSmall: type(12, 16, FontWeight.w500, spacing: .1, color: muted),
    ),
    dividerTheme: DividerThemeData(color: outline, space: 1, thickness: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        padding: padding,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: padding,
        textStyle: label,
        backgroundColor: surface,
        side: BorderSide(color: outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: muted,
        textStyle: label,
        shape: shape,
      ),
    ),
  );
}
