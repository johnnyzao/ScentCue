import 'package:material_ui/material_ui.dart';

import '../steel_theme.dart';
import 'component_motion.dart';
import 'component_theme.dart';

export 'feedback.dart';

class ScentCuePanel extends StatelessWidget {
  const ScentCuePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return Material(
      color: palette.stage,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: border ?? palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.panel),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class ScentCueTag extends StatelessWidget {
  const ScentCueTag(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(palette.canvas, palette.stage, .5),
        border: Border.all(color: palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        child: Text(label, style: TextStyle(color: palette.ink, fontSize: 12)),
      ),
    );
  }
}

/// A modal for content that needs the whole attention: 230 ms in, 125 ms out.
Future<T?> showScentCueDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  builder: (context) => ScentCueBeat(
    motion: ScentCueMotion.panel,
    edge: false,
    onMount: true,
    child: Builder(builder: builder),
  ),
  barrierDismissible: barrierDismissible,
  animationStyle: ScentCueTokens.modal,
);

/// Asks before an important or irreversible step. Resolves to `true` only
/// when the person confirms; the caller then performs the step and reports
/// its real result separately.
Future<bool> showScentCueDecision({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      animationStyle: ScentCueTokens.modal,
      builder: (context) => ScentCueDecisionDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
        onAnswer: (value) => Navigator.pop(context, value),
      ),
    ) ??
    false;

class ScentCueDecisionDialog extends StatelessWidget {
  const ScentCueDecisionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.onAnswer,
    this.cancelLabel = 'Cancelar',
    this.destructive = false,
  });

  final String title, message, confirmLabel, cancelLabel;
  final bool destructive;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ScentCueBeat(
      motion: ScentCueMotion.decision,
      onMount: true,
      tint: destructive ? scheme.error : null,
      child: AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          // The safe answer takes focus, so Enter never confirms by accident.
          TextButton(
            autofocus: true,
            onPressed: () => onAnswer(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => onAnswer(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

/// A sheet that rises from the bottom edge and settles against it.
Future<T?> showScentCueSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  BoxConstraints? constraints,
  bool scrollControlled = true,
}) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: scrollControlled,
  constraints: constraints,
  sheetAnimationStyle: ScentCueTokens.sheet,
  builder: (context) => ScentCueBeat(
    motion: ScentCueMotion.panel,
    edge: false,
    onMount: true,
    delay: const Duration(milliseconds: 60),
    child: Builder(builder: builder),
  ),
);

/// Empty results and recoverable failures, in place of the missing content.
///
/// An empty result rises and settles. A failure keeps the same entrance and
/// adds a short dip and lift of its icon: legible, without shaking the
/// screen, and named in words, not only in colour.
class ScentCueNotice extends StatelessWidget {
  const ScentCueNotice({
    super.key,
    required this.message,
    this.error = false,
    this.action,
  });

  final String message;
  final bool error;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final signal = (message, error);
    return ScentCueBeat(
      motion: ScentCueMotion.notice,
      onMount: true,
      signal: signal,
      edge: error,
      tint: scheme.error,
      child: ScentCuePanel(
        border: error ? Color.lerp(palette.line, scheme.error, .55) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 9,
              children: [
                ExcludeSemantics(
                  child: ScentCueBeat(
                    motion: error
                        ? ScentCueMotion.alert
                        : ScentCueMotion.reveal,
                    onMount: true,
                    signal: signal,
                    edge: false,
                    delay: const Duration(milliseconds: 60),
                    child: Icon(
                      error ? Icons.info_outline : Icons.search_off,
                      size: 19,
                      color: error ? scheme.error : palette.accent,
                    ),
                  ),
                ),
                Expanded(
                  child: Semantics(liveRegion: true, child: Text(message)),
                ),
              ],
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// A non-modal bar inside a region. The rest of the screen stays usable.
class ScentCueBar extends StatelessWidget {
  const ScentCueBar({
    super.key,
    required this.visible,
    required this.message,
    this.icon = Icons.bookmark_border,
    this.action,
  });

  final bool visible;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return ScentCuePresence(
      visible: visible,
      enter: ScentCueMotion.notice,
      exit: CueExit.surface,
      edge: true,
      child: ScentCuePanel(
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Row(
            spacing: 10,
            children: [
              ExcludeSemantics(child: Icon(icon, color: palette.accent)),
              Expanded(child: Text(message)),
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}
