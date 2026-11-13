import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class AppBrandColors {
  static const purple = Color(0xFF7900F5);
  static const blue = Color(0xFF073FE8);
  static const magenta = Color(0xFFD000ED);
}

class AppThemeController extends ChangeNotifier {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();
  static const _preferenceKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.dark;
  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    _mode = preferences.getBool(_preferenceKey) == false
        ? ThemeMode.light
        : ThemeMode.dark;
  }

  Future<void> setMode(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_preferenceKey, mode == ThemeMode.dark);
    _mode = mode;
    notifyListeners();
  }
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.mainBackground,
    required this.secondaryBackground,
    required this.card,
    required this.elevatedCard,
    required this.primaryText,
    required this.secondaryText,
    required this.border,
    required this.mainOutline,
    required this.secondaryOutline,
    required this.highlightOutline,
    required this.highlight,
  });

  final Color mainBackground;
  final Color secondaryBackground;
  final Color card;
  final Color elevatedCard;
  final Color primaryText;
  final Color secondaryText;
  final Color border;
  final Color mainOutline;
  final Color secondaryOutline;
  final Color highlightOutline;
  final Color highlight;

  @override
  AppPalette copyWith({
    Color? mainBackground,
    Color? secondaryBackground,
    Color? card,
    Color? elevatedCard,
    Color? primaryText,
    Color? secondaryText,
    Color? border,
    Color? mainOutline,
    Color? secondaryOutline,
    Color? highlightOutline,
    Color? highlight,
  }) {
    return AppPalette(
      mainBackground: mainBackground ?? this.mainBackground,
      secondaryBackground: secondaryBackground ?? this.secondaryBackground,
      card: card ?? this.card,
      elevatedCard: elevatedCard ?? this.elevatedCard,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      border: border ?? this.border,
      mainOutline: mainOutline ?? this.mainOutline,
      secondaryOutline: secondaryOutline ?? this.secondaryOutline,
      highlightOutline: highlightOutline ?? this.highlightOutline,
      highlight: highlight ?? this.highlight,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      mainBackground: Color.lerp(mainBackground, other.mainBackground, t)!,
      secondaryBackground: Color.lerp(
        secondaryBackground,
        other.secondaryBackground,
        t,
      )!,
      card: Color.lerp(card, other.card, t)!,
      elevatedCard: Color.lerp(elevatedCard, other.elevatedCard, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      border: Color.lerp(border, other.border, t)!,
      mainOutline: Color.lerp(mainOutline, other.mainOutline, t)!,
      secondaryOutline: Color.lerp(
        secondaryOutline,
        other.secondaryOutline,
        t,
      )!,
      highlightOutline: Color.lerp(
        highlightOutline,
        other.highlightOutline,
        t,
      )!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
    );
  }
}

abstract final class SeverityColors {
  static const critical = Color(0xFFFF806B);
  static const moderate = Color(0xFFFFB454);
  static const minor = Color(0xFFF5D76E);
  static const fixed = Color(0xFF55D6A0);
  static const active = AppBrandColors.purple;

  static Color forSeverity(String value) {
    switch (value.toLowerCase()) {
      case 'critical':
      case 'serious':
        return critical;
      case 'moderate':
        return moderate;
      case 'minor':
        return minor;
      default:
        return active;
    }
  }

  static Color forStatus(String value) {
    switch (value.toLowerCase()) {
      case 'connected':
      case 'active':
      case 'healthy':
      case 'gps_lock':
      case 'resolved':
        return fixed;
      case 'warning':
      case 'waiting_approval':
        return moderate;
      case 'offline':
      case 'error':
        return critical;
      default:
        return active;
    }
  }

  static Color textFor(String value, Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const Color(0xFFFFFFFF);
    }
    return const Color(0xFF17112B);
  }

  static Color statusTextFor(String value, Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const Color(0xFFFFFFFF);
    }
    return const Color(0xFF17112B);
  }
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark
      ? const AppPalette(
          mainBackground: Color(0xFF080812),
          secondaryBackground: Color(0xFF111126),
          card: Color(0xFF17172D),
          elevatedCard: Color(0xFF1E1E3A),
          primaryText: Color(0xFFFFFFFF),
          secondaryText: Color(0xFFB8B3CC),
          border: Color(0xFF302B48),
          mainOutline: Color(0xFF34305A),
          secondaryOutline: Color(0xFF403B70),
          highlightOutline: AppBrandColors.magenta,
          highlight: AppBrandColors.magenta,
        )
      : const AppPalette(
          mainBackground: Color(0xFFF5EEFF),
          secondaryBackground: Color(0xFFEDE1FF),
          card: Color(0xFFFFFFFF),
          elevatedCard: Color(0xFFFFFFFF),
          primaryText: Color(0xFF17112B),
          secondaryText: Color(0xFF756A89),
          border: Color(0xFFE4D8F5),
          mainOutline: Color(0xFFD9BFFF),
          secondaryOutline: Color(0xFFC5A6FF),
          highlightOutline: AppBrandColors.magenta,
          highlight: AppBrandColors.magenta,
        );
  const primaryAccent = AppBrandColors.purple;
  const secondaryAccent = AppBrandColors.blue;

  final colorScheme = ColorScheme(
    brightness: brightness,
    primary: primaryAccent,
    onPrimary: Colors.white,
    secondary: secondaryAccent,
    onSecondary: Colors.white,
    error: SeverityColors.critical,
    onError: Colors.white,
    tertiary: AppBrandColors.magenta,
    onTertiary: Colors.white,
    primaryContainer: Color.alphaBlend(
      primaryAccent.withValues(alpha: 0.18),
      palette.elevatedCard,
    ),
    onPrimaryContainer: palette.primaryText,
    secondaryContainer: Color.alphaBlend(
      secondaryAccent.withValues(alpha: 0.18),
      palette.elevatedCard,
    ),
    onSecondaryContainer: palette.primaryText,
    tertiaryContainer: Color.alphaBlend(
      palette.highlight.withValues(alpha: 0.18),
      palette.elevatedCard,
    ),
    onTertiaryContainer: palette.primaryText,
    errorContainer: Color.alphaBlend(
      SeverityColors.critical.withValues(alpha: 0.18),
      palette.elevatedCard,
    ),
    onErrorContainer: SeverityColors.textFor('critical', brightness),
    inverseSurface: palette.primaryText,
    onInverseSurface: palette.mainBackground,
    inversePrimary: primaryAccent,
    surface: palette.card,
    onSurface: palette.primaryText,
    onSurfaceVariant: palette.secondaryText,
    outline: palette.mainOutline,
    outlineVariant: palette.border,
    surfaceTint: primaryAccent,
    surfaceContainerLowest: palette.mainBackground,
    surfaceContainerLow: palette.secondaryBackground,
    surfaceContainer: palette.card,
    surfaceContainerHigh: palette.elevatedCard,
    surfaceContainerHighest: palette.elevatedCard,
  );
  final baseTextTheme = ThemeData(brightness: brightness).textTheme;

  return ThemeData(
    brightness: brightness,
    colorScheme: colorScheme,
    extensions: [palette],
    scaffoldBackgroundColor: palette.mainBackground,
    cardColor: palette.card,
    dividerColor: palette.border,
    fontFamily: 'Roboto',
    textTheme: baseTextTheme
        .apply(
          bodyColor: palette.primaryText,
          displayColor: palette.primaryText,
        )
        .copyWith(
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
    iconTheme: IconThemeData(color: palette.secondaryText),
    useMaterial3: true,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.secondaryBackground,
      foregroundColor: palette.primaryText,
      elevation: 0,
      scrolledUnderElevation: 1,
      surfaceTintColor: Colors.transparent,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.secondaryBackground,
      selectedItemColor: primaryAccent,
      unselectedItemColor: palette.secondaryText,
      selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: secondaryAccent.withValues(alpha: 0.14),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: secondaryAccent, width: 1.5),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? secondaryAccent
              : palette.secondaryText,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? palette.primaryText
              : palette.secondaryText,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          fontSize: 12,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: palette.card,
      surfaceTintColor: Colors.transparent,
      elevation: isDark ? 0 : 1,
      shadowColor: isDark
          ? primaryAccent.withValues(alpha: 0.12)
          : const Color(0x1A172033),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.mainOutline),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: palette.primaryText,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: TextStyle(color: palette.secondaryText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.mainOutline),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: palette.border,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: palette.mainOutline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.secondaryBackground,
      hintStyle: TextStyle(color: palette.secondaryText),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: primaryAccent, width: 2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: SeverityColors.critical, width: 2),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.card),
        side: WidgetStatePropertyAll(
          BorderSide(color: palette.secondaryOutline),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        elevation: WidgetStatePropertyAll(isDark ? 4 : 2),
        shadowColor: WidgetStatePropertyAll(
          isDark ? primaryAccent.withValues(alpha: 0.15) : Colors.black12,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.secondaryBackground,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.secondaryOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryAccent, width: 2),
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style:
          ElevatedButton.styleFrom(
            backgroundColor: primaryAccent,
            foregroundColor: colorScheme.onPrimary,
            elevation: 0,
            side: BorderSide(color: primaryAccent, width: 1.5),
            shadowColor: primaryAccent.withValues(alpha: 0.22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            elevation: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) return 3;
              if (states.contains(WidgetState.pressed)) return 1;
              return 0;
            }),
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered)) {
                return Colors.white.withValues(alpha: 0.1);
              }
              return null;
            }),
          ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: primaryAccent,
            side: BorderSide(color: primaryAccent, width: 1.5),
            shadowColor: primaryAccent.withValues(alpha: 0.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.hovered) ||
                  states.contains(WidgetState.focused) ||
                  states.contains(WidgetState.pressed)) {
                return primaryAccent.withValues(alpha: 0.12);
              }
              return null;
            }),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: primaryAccent).copyWith(
        overlayColor: WidgetStatePropertyAll(
          primaryAccent.withValues(alpha: 0.12),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: palette.card,
      foregroundColor: primaryAccent,
      elevation: isDark ? 2 : 3,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? primaryAccent
            : palette.secondaryText;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? primaryAccent.withValues(alpha: 0.28)
            : palette.secondaryBackground;
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.elevatedCard,
      contentTextStyle: TextStyle(color: palette.primaryText),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primaryAccent,
      linearTrackColor: palette.elevatedCard,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: palette.primaryText,
      unselectedLabelColor: palette.secondaryText,
      indicatorColor: primaryAccent,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: palette.secondaryOutline,
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: palette.secondaryOutline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return BorderSide(
            color: isSelected ? primaryAccent : palette.secondaryOutline,
            width: isSelected ? 2 : 1,
          );
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? primaryAccent.withValues(alpha: 0.14)
              : palette.card;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? palette.primaryText
              : palette.secondaryText;
        }),
        overlayColor: WidgetStatePropertyAll(
          primaryAccent.withValues(alpha: 0.1),
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: palette.border),
  );
}

extension AppThemeColors on BuildContext {
  AppPalette get appPalette => Theme.of(this).extension<AppPalette>()!;
  Color get appSurface => appPalette.card;
  Color get appSurfaceContainer => appPalette.elevatedCard;
  Color get appSecondaryBackground => appPalette.secondaryBackground;
  Color get appText => appPalette.primaryText;
  Color get appMutedText => appPalette.secondaryText;
  Color get appBorder => appPalette.mainOutline;
  Color get appSecondaryBorder => appPalette.secondaryOutline;
  Color get appHighlightBorder => appPalette.highlightOutline;
  Color get appPrimaryAccent => Theme.of(this).colorScheme.primary;
  Color get appSecondaryAccent => Theme.of(this).colorScheme.secondary;
  Color get appHighlight => appPalette.highlight;
}

class AppGradientButton extends StatelessWidget {
  const AppGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 52,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppBrandColors.purple, AppBrandColors.magenta],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppBrandColors.magenta.withValues(alpha: 0.75),
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppBrandColors.purple.withValues(alpha: 0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class AppPageHeading extends StatelessWidget {
  const AppPageHeading({super.key, required this.title, this.subtitle});

  final String title;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => const LinearGradient(
            colors: [AppBrandColors.purple, AppBrandColors.magenta],
          ).createShader(bounds),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
        ),
        Container(
          width: 44,
          height: 3,
          margin: const EdgeInsets.only(top: 7, bottom: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppBrandColors.purple, AppBrandColors.magenta],
            ),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: AppBrandColors.magenta.withValues(alpha: 0.22),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        ?subtitle,
      ],
    );
  }
}

class AppHoverOutline extends StatefulWidget {
  const AppHoverOutline({
    super.key,
    required this.child,
    this.borderColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.margin = EdgeInsets.zero,
    this.selected = false,
    this.important = false,
  });

  final Widget child;
  final Color? borderColor;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry margin;
  final bool selected;
  final bool important;

  @override
  State<AppHoverOutline> createState() => _AppHoverOutlineState();
}

class _AppHoverOutlineState extends State<AppHoverOutline> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final accent = AppBrandColors.blue;
    final outlineColor = widget.selected || _isHovered
        ? accent
        : widget.borderColor ?? palette.mainOutline;
    final showGlow = _isHovered || widget.important;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          border: Border.all(
            color: outlineColor,
            width: widget.selected ? 2 : (_isHovered ? 1.5 : 1),
          ),
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: _isHovered ? 0.16 : 0.08),
                    blurRadius: _isHovered ? 12 : 8,
                    spreadRadius: 0,
                  ),
                ]
              : null,
        ),
        child: widget.child,
      ),
    );
  }
}
