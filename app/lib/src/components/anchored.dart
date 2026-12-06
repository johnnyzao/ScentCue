import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../steel_theme.dart';
import 'component_motion.dart';
import 'component_theme.dart';

/// How long the bench holds an open menu before choosing.
const scentCueMenuHold = Duration(milliseconds: 300);

/// The menu's own timeline: open, hold for a choice, close.
CueFrame scentCueMenuFrame(Duration elapsed) {
  if (elapsed < scentCueMenuHold) {
    return ScentCueMotion.menu.sample(
      elapsed.inMicroseconds / ScentCueMotion.menu.duration.inMicroseconds,
    );
  }
  return CueExit.menu.sample(
    (elapsed - scentCueMenuHold).inMicroseconds /
        CueExit.menu.duration.inMicroseconds,
  );
}

typedef ScentCueTriggerBuilder = Widget Function(
  BuildContext context,
  bool open,
  VoidCallback toggle,
  FocusNode focusNode,
);

/// A surface anchored to its trigger, shared by menus and floating boxes.
///
/// It opens beside the trigger, flips above when there is no room below and
/// keeps the trigger's focus contract: Escape and Tab close it, and focus
/// returns to the trigger as soon as the close starts.
class ScentCueAnchor extends StatefulWidget {
  const ScentCueAnchor({
    super.key,
    required this.trigger,
    required this.panel,
    this.enter = ScentCueMotion.menu,
    this.exit = CueExit.menu,
    this.width,
    this.onOpen,
    this.semanticLabel,
  });

  final ScentCueTriggerBuilder trigger;

  /// Builds the panel. `close` returns focus to the trigger at once.
  final Widget Function(BuildContext context, VoidCallback close) panel;
  final ScentCueMotion enter;
  final CueExit exit;
  final double? width;

  /// Called after the overlay is shown, to move focus into the panel.
  final VoidCallback? onOpen;
  final String? semanticLabel;

  @override
  State<ScentCueAnchor> createState() => _ScentCueAnchorState();
}

class _ScentCueAnchorState extends State<ScentCueAnchor>
    with SingleTickerProviderStateMixin {
  final _controller = MenuController();
  final _trigger = FocusNode(debugLabel: 'ScentCueAnchor trigger');
  final _scope = FocusScopeNode(debugLabel: 'ScentCueAnchor panel');
  late final _clock = AnimationController(
    vsync: this,
    duration: widget.enter.duration,
    animationBehavior: AnimationBehavior.preserve,
  );
  bool _closing = false;
  CueFrame _from = const CueFrame.rest();

  CueFrame get _frame => _closing
      ? widget.exit.sample(_clock.value, from: _from)
      : widget.enter.sample(_clock.value);

  void _toggle() => _controller.isOpen && !_closing
      ? _controller.close()
      : _controller.open();

  void _close() => _controller.close();

  void _handleOpen(Offset? position, VoidCallback showOverlay) {
    setState(() => _closing = false);
    showOverlay();
    _clock.duration = widget.enter.duration;
    _clock.forward(from: 0);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _closing) return;
      if (widget.onOpen != null) {
        widget.onOpen!();
      } else {
        _scope.requestFocus();
      }
    });
  }

  void _handleClose(VoidCallback hideOverlay) {
    if (!_controller.isOpen) {
      hideOverlay();
      return;
    }
    if (_closing) return;
    final focusInside = _scope.hasFocus;
    setState(() {
      _from = _frame;
      _closing = true;
    });
    if (focusInside) _trigger.requestFocus();
    _clock.duration = widget.exit.duration;
    _clock.forward(from: 0).whenComplete(() {
      if (mounted && _closing) hideOverlay();
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    _trigger.dispose();
    _scope.dispose();
    super.dispose();
  }

  Widget _overlay(BuildContext context, RawMenuOverlayInfo info) {
    Widget panel = CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _close,
        const SingleActivator(LogicalKeyboardKey.tab): _close,
        const SingleActivator(LogicalKeyboardKey.tab, shift: true): _close,
      },
      child: FocusScope(
        node: _scope,
        child: AnimatedBuilder(
          animation: _clock,
          child: widget.panel(context, _close),
          builder: (context, child) => CueVisual(frame: _frame, child: child!),
        ),
      ),
    );
    if (widget.semanticLabel != null) {
      panel = Semantics(
        container: true,
        explicitChildNodes: true,
        label: widget.semanticLabel,
        child: panel,
      );
    }
    return Positioned.fill(
      child: CustomSingleChildLayout(
        delegate: _AnchorLayout(info.anchorRect, widget.width),
        child: TapRegion(
          groupId: info.tapRegionGroupId,
          // A root anchor only closes its children on outside taps.
          onTapOutside: (_) => _close(),
          child: ExcludeSemantics(
            excluding: _closing,
            child: IgnorePointer(
              ignoring: _closing,
              child: ExcludeFocus(excluding: _closing, child: panel),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RawMenuAnchor(
    controller: _controller,
    childFocusNode: _trigger,
    onOpenRequested: _handleOpen,
    onCloseRequested: _handleClose,
    onClose: () {
      if (mounted) setState(() => _closing = false);
    },
    overlayBuilder: _overlay,
    builder: (context, controller, _) => widget.trigger(
      context,
      controller.isOpen && !_closing,
      _toggle,
      _trigger,
    ),
  );
}

class _AnchorLayout extends SingleChildLayoutDelegate {
  const _AnchorLayout(this.anchor, this.width);
  final Rect anchor;
  final double? width;
  static const _gap = 6.0, _margin = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final room = math.max(0.0, constraints.maxWidth - _margin * 2);
    final below = constraints.maxHeight - anchor.bottom - _gap - _margin;
    final above = anchor.top - _gap - _margin;
    return BoxConstraints(
      minWidth: math.min(width ?? 200, room),
      maxWidth: math.min(width ?? 320, room),
      maxHeight: math.max(120, math.max(below, above)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final left = anchor.left
        .clamp(_margin, math.max(_margin, size.width - child.width - _margin))
        .toDouble();
    final fitsBelow =
        anchor.bottom + _gap + child.height <= size.height - _margin;
    final top = fitsBelow || anchor.top - _gap - child.height < _margin
        ? anchor.bottom + _gap
        : anchor.top - _gap - child.height;
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_AnchorLayout old) =>
      old.anchor != anchor || old.width != width;
}

/// The panel shared by anchored menus and floating boxes.
class ScentCueAnchoredSurface extends StatelessWidget {
  const ScentCueAnchoredSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return Material(
      color: palette.canvas,
      elevation: 5,
      shadowColor: const Color(0x661c2328),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: palette.line),
        borderRadius: BorderRadius.circular(ScentCueTokens.control),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Options of a [ScentCueMenu]. Static so the bench can show it frozen.
class ScentCueMenuList<T> extends StatefulWidget {
  const ScentCueMenuList({
    super.key,
    required this.options,
    required this.onSelected,
    this.value,
    this.highlight,
    this.disabled = const {},
  });

  final Map<T, String> options;
  final ValueChanged<T> onSelected;
  final T? value;

  /// Draws this option as focused, for the bench.
  final T? highlight;
  final Set<T> disabled;

  @override
  State<ScentCueMenuList<T>> createState() => ScentCueMenuListState<T>();
}

class ScentCueMenuListState<T> extends State<ScentCueMenuList<T>> {
  late List<FocusNode> _nodes = _create();

  List<FocusNode> _create() => [
    for (final option in widget.options.keys)
      FocusNode(debugLabel: 'ScentCueMenu $option'),
  ];

  @override
  void didUpdateWidget(covariant ScentCueMenuList<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.options.length != widget.options.length) {
      for (final node in _nodes) {
        node.dispose();
      }
      _nodes = _create();
    }
  }

  @override
  void dispose() {
    for (final node in _nodes) {
      node.dispose();
    }
    super.dispose();
  }

  List<int> get _enabled => [
    for (final (i, key) in widget.options.keys.indexed)
      if (!widget.disabled.contains(key)) i,
  ];

  /// Focuses the chosen option, or the first available one.
  void focusInitial() {
    final enabled = _enabled;
    if (enabled.isEmpty) return;
    final chosen = widget.options.keys.toList().indexOf(widget.value as T);
    _nodes[enabled.contains(chosen) ? chosen : enabled.first].requestFocus();
  }

  void _move(int step, {bool edge = false}) {
    final enabled = _enabled;
    if (enabled.isEmpty) return;
    if (edge) {
      _nodes[step < 0 ? enabled.first : enabled.last].requestFocus();
      return;
    }
    final current = _nodes.indexWhere((node) => node.hasFocus);
    final at = enabled.indexOf(current);
    final next = at < 0
        ? (step > 0 ? 0 : enabled.length - 1)
        : (at + step) % enabled.length;
    _nodes[enabled[next]].requestFocus();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
      const SingleActivator(LogicalKeyboardKey.home): () =>
          _move(-1, edge: true),
      const SingleActivator(LogicalKeyboardKey.end): () => _move(1, edge: true),
    },
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, option) in widget.options.entries.indexed)
          _MenuRow(
            focusNode: _nodes[i],
            label: option.value,
            selected: option.key == widget.value,
            highlight: option.key == widget.highlight,
            onTap: widget.disabled.contains(option.key)
                ? null
                : () => widget.onSelected(option.key),
          ),
      ],
    ),
  );
}

class _MenuRow extends StatefulWidget {
  const _MenuRow({
    required this.focusNode,
    required this.label,
    required this.selected,
    required this.highlight,
    required this.onTap,
  });

  final FocusNode focusNode;
  final String label;
  final bool selected, highlight;
  final VoidCallback? onTap;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final enabled = widget.onTap != null;
    final focus = _focused || widget.highlight;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: widget.selected,
      child: InkWell(
        focusNode: widget.focusNode,
        onTap: widget.onTap,
        onFocusChange: (value) => setState(() => _focused = value),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: ScentCueTokens.target),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: focus ? palette.stage : null,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: focus ? palette.accent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: enabled ? palette.ink : palette.muted,
                    fontWeight: widget.selected
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (!enabled)
                Text(
                  'Indisponível',
                  style: TextStyle(color: palette.muted, fontSize: 11),
                )
              else if (widget.selected)
                ScentCueBeat(
                  motion: ScentCueMotion.reveal,
                  onMount: true,
                  edge: false,
                  child: Icon(Icons.check, size: 18, color: palette.accent),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A contextual menu anchored to its trigger.
///
/// The choice is applied immediately; the close plays afterwards and focus
/// returns to the trigger without waiting for it.
class ScentCueMenu<T> extends StatefulWidget {
  const ScentCueMenu({
    super.key,
    required this.tooltip,
    required this.options,
    required this.onSelected,
    this.value,
    this.label,
    this.disabled = const {},
  });

  final String tooltip;
  final Map<T, String> options;
  final ValueChanged<T> onSelected;
  final T? value;
  final Set<T> disabled;

  /// Shows a labelled trigger with the current choice instead of an icon.
  final String? label;

  @override
  State<ScentCueMenu<T>> createState() => _ScentCueMenuState<T>();
}

class _ScentCueMenuState<T> extends State<ScentCueMenu<T>> {
  final _list = GlobalKey<ScentCueMenuListState<T>>();

  @override
  Widget build(BuildContext context) => ScentCueAnchor(
    width: 232,
    semanticLabel: widget.tooltip,
    onOpen: () => _list.currentState?.focusInitial(),
    trigger: (context, open, toggle, focusNode) {
      final label = widget.label;
      final turn = AnimatedRotation(
        turns: open ? .5 : 0,
        duration: ScentCueMotion.menu.duration,
        curve: Curves.easeOutCubic,
        child: const Icon(Icons.expand_more, size: 18),
      );
      if (label == null) {
        return IconButton(
          focusNode: focusNode,
          tooltip: widget.tooltip,
          isSelected: open,
          onPressed: toggle,
          icon: const Icon(Icons.more_horiz),
        );
      }
      final current = widget.options[widget.value];
      return Semantics(
        expanded: open,
        child: OutlinedButton(
          focusNode: focusNode,
          onPressed: toggle,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: Text(
                  current == null ? label : '$label · $current',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              turn,
            ],
          ),
        ),
      );
    },
    panel: (context, close) => ScentCueAnchoredSurface(
      child: ScentCueMenuList<T>(
        key: _list,
        options: widget.options,
        value: widget.value,
        disabled: widget.disabled,
        onSelected: (value) {
          widget.onSelected(value);
          close();
        },
      ),
    ),
  );
}

/// A floating box anchored to a trigger, for short context that should not
/// take over the screen.
class ScentCuePopover extends StatelessWidget {
  const ScentCuePopover({
    super.key,
    required this.title,
    required this.child,
    required this.trigger,
  });

  final String title;
  final Widget child;
  final ScentCueTriggerBuilder trigger;

  @override
  Widget build(BuildContext context) => ScentCueAnchor(
    width: 300,
    enter: ScentCueMotion.panel,
    exit: CueExit.surface,
    semanticLabel: title,
    trigger: trigger,
    panel: (context, close) =>
        ScentCuePopoverCard(title: title, onClose: close, child: child),
  );
}

class ScentCuePopoverCard extends StatelessWidget {
  const ScentCuePopoverCard({
    super.key,
    required this.title,
    required this.child,
    this.onClose,
  });

  final String title;
  final Widget child;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    return ScentCueAnchoredSurface(
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: editorial(palette.ink, 21))),
              IconButton(
                tooltip: 'Fechar',
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 18),
              ),
            ],
          ),
          Padding(padding: const EdgeInsets.only(right: 10), child: child),
        ],
      ),
    );
  }
}
