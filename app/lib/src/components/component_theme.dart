import 'package:material_ui/material_ui.dart';

import '../type_styles.dart';
import 'component_motion.dart';

abstract final class ScentCueTokens {
  static const control = 12.0, tile = 18.0, panel = 22.0, pill = 999.0;
  static const target = 48.0;
  static const press = Duration(milliseconds: 65);
  static const release = Duration(milliseconds: 105);
  static const wait = Duration(milliseconds: 120);
  static const settle = Duration(milliseconds: 150);
  static const shimmer = Duration(milliseconds: 1250);
  static const spinner = Duration(milliseconds: 900);
  static const menu = AnimationStyle(
    duration: Duration(milliseconds: 170),
    reverseDuration: Duration(milliseconds: 110),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  static const modal = AnimationStyle(
    duration: Duration(milliseconds: 230),
    reverseDuration: Duration(milliseconds: 125),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  static const sheet = AnimationStyle(
    duration: Duration(milliseconds: 280),
    reverseDuration: Duration(milliseconds: 160),
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
}

ThemeData withScentCueComponents(
  ThemeData base, {
  required Color stage,
  required Color shelf,
  required Color line,
}) {
  final scheme = base.colorScheme;
  final accent = scheme.primary;
  final canvas = scheme.surface;
  final ink = scheme.onSurface;
  final muted = scheme.onSurfaceVariant;
  final controlRadius = BorderRadius.circular(ScentCueTokens.control);
  final panelRadius = BorderRadius.circular(ScentCueTokens.panel);
  final fieldFill = Color.lerp(canvas, stage, .55)!;
  final outline = Color.lerp(line, muted, .69)!;
  final label = base.textTheme.labelLarge!.copyWith(
    fontWeight: FontWeight.w700,
  );
  final effects = WidgetStateProperty.resolveWith<Color?>((states) {
    if (states.contains(WidgetState.focused)) {
      return accent.withValues(alpha: .24);
    }
    if (states.contains(WidgetState.hovered)) {
      return accent.withValues(alpha: .085);
    }
    if (states.contains(WidgetState.pressed)) {
      return accent.withValues(alpha: .13);
    }
    return null;
  });
  final action = ButtonStyle(
    textStyle: WidgetStatePropertyAll(label),
    minimumSize: const WidgetStatePropertyAll(
      Size(ScentCueTokens.target, ScentCueTokens.target),
    ),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: controlRadius),
    ),
    animationDuration: ScentCueTokens.release,
  );
  final panelShape = RoundedRectangleBorder(
    borderRadius: panelRadius,
    side: BorderSide(color: line),
  );
  final menuShape = RoundedRectangleBorder(
    borderRadius: controlRadius,
    side: BorderSide(color: line),
  );
  final menu = MenuStyle(
    backgroundColor: WidgetStatePropertyAll(canvas),
    surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
    elevation: const WidgetStatePropertyAll(5),
    padding: const WidgetStatePropertyAll(EdgeInsets.all(4)),
    shape: WidgetStatePropertyAll(menuShape),
  );
  OutlineInputBorder fieldBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: controlRadius,
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    // InkSparkle scatters particles on every tap; a plain ripple stays quiet.
    splashFactory: InkRipple.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: action.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? stage : accent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? muted : canvas,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? BorderSide(color: canvas, width: 2)
              : BorderSide.none,
        ),
        overlayColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.pressed)) {
            return canvas.withValues(alpha: .21);
          }
          if (states.contains(WidgetState.hovered)) {
            return canvas.withValues(alpha: .10);
          }
          return null;
        }),
        foregroundBuilder: _pressLabel,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: action.copyWith(
        overlayColor: effects,
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? BorderSide(color: accent, width: 2)
              : BorderSide(
                  color: states.contains(WidgetState.disabled) ? line : outline,
                ),
        ),
        foregroundBuilder: _pressLabel,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: action.copyWith(
        overlayColor: effects,
        foregroundBuilder: _pressText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: action.copyWith(
        padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
        overlayColor: effects,
        foregroundBuilder: _pressIcon,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      prefixIconColor: muted,
      suffixIconColor: muted,
      labelStyle: TextStyle(color: muted),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontWeight: FontWeight.w700,
          color: states.contains(WidgetState.error) ? scheme.error : accent,
        ),
      ),
      hintStyle: TextStyle(color: muted),
      border: fieldBorder(outline),
      enabledBorder: fieldBorder(outline),
      focusedBorder: fieldBorder(accent, 2),
      disabledBorder: fieldBorder(line),
      errorBorder: fieldBorder(scheme.error),
      focusedErrorBorder: fieldBorder(scheme.error, 2),
      errorMaxLines: 3,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: action.copyWith(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        ),
        textStyle: WidgetStatePropertyAll(label.copyWith(fontSize: 13)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? stage : canvas,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? muted : ink,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: outline)),
        overlayColor: effects,
        animationDuration: ScentCueTokens.settle,
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return canvas;
        return states.contains(WidgetState.selected) ? accent : stage;
      }),
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return muted;
        return states.contains(WidgetState.selected) ? canvas : muted;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return line;
        return states.contains(WidgetState.selected) ? accent : outline;
      }),
      overlayColor: effects,
      // The state reads from the thumb's mark too, not only from colour.
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => Icon(
          states.contains(WidgetState.selected) ? Icons.check : Icons.remove,
          size: 14,
          color: states.contains(WidgetState.disabled)
              ? canvas
              : states.contains(WidgetState.selected)
              ? accent
              : canvas,
        ),
      ),
    ),
    sliderTheme: base.sliderTheme.copyWith(
      trackHeight: 3,
      activeTrackColor: accent,
      inactiveTrackColor: outline,
      thumbColor: accent,
      overlayColor: accent.withValues(alpha: .13),
      valueIndicatorColor: accent,
      valueIndicatorTextStyle: label.copyWith(color: canvas),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.dragged) ||
                states.contains(WidgetState.hovered)
            ? accent
            : muted.withValues(alpha: .62),
      ),
      // Grabbing compresses the face by 20%; the hit area stays put.
      thickness: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.dragged)) return 4.8;
        return states.contains(WidgetState.hovered) ? 6 : 3;
      }),
      radius: const Radius.circular(ScentCueTokens.pill),
      mainAxisMargin: 5,
      crossAxisMargin: 3,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: accent,
      linearTrackColor: shelf,
      linearMinHeight: 3,
      borderRadius: BorderRadius.circular(ScentCueTokens.pill),
      strokeWidth: 2,
      trackGap: 0,
      stopIndicatorRadius: 0,
    ),
    menuTheme: MenuThemeData(style: menu),
    dropdownMenuTheme: DropdownMenuThemeData(menuStyle: menu),
    menuButtonTheme: MenuButtonThemeData(
      style: action.copyWith(
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: controlRadius),
        ),
        overlayColor: effects,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: canvas,
      shape: menuShape,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: canvas,
      shape: panelShape,
      surfaceTintColor: Colors.transparent,
      barrierColor: const Color(0xb31c2328),
      titleTextStyle: editorial(ink, 24),
      contentTextStyle: base.textTheme.bodyMedium!.copyWith(color: muted),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: muted,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(ScentCueTokens.panel),
        ),
        side: BorderSide(color: line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: stage,
      contentTextStyle: base.textTheme.bodyMedium!.copyWith(color: ink),
      shape: panelShape,
    ),
  );
}

Widget _pressLabel(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => _Pressed(pressed: states.contains(WidgetState.pressed), child: child);

Widget _pressText(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => _Pressed(
  pressed: states.contains(WidgetState.pressed),
  depth: 1.5,
  give: .03,
  child: child,
);

Widget _pressIcon(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => _Pressed(
  pressed: states.contains(WidgetState.pressed),
  depth: 1,
  give: .1,
  child: child,
);

/// The frequent press: 65 ms down, 105 ms back, without moving the target.
class _Pressed extends StatelessWidget {
  const _Pressed({
    required this.pressed,
    required this.child,
    this.depth = 2,
    this.give = .045,
  });

  final bool pressed;
  final Widget? child;
  final double depth, give;

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    if (child == null) return const SizedBox.shrink();
    final scrub = ScentCueScrub.maybeOf(context);
    if (scrub != null) {
      final scrubbed = ScentCueScrub.progressOf(
        context,
        ScentCueMotion.contact.duration,
      )!;
      final amount = scrub.pressed
          ? ScentCueMotion.contact.sample(scrubbed).gleam / .42
          : 0.0;
      return CueVisual(
        frame: CueFrame.press(amount, depth: depth, give: give),
        child: child,
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: pressed ? 1 : 0),
      duration: pressed ? ScentCueTokens.press : ScentCueTokens.release,
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => CueVisual(
        frame: CueFrame.press(value, depth: depth, give: give),
        child: child!,
      ),
    );
  }
}
