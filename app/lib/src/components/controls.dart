import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../steel_theme.dart';
import 'component_motion.dart';

export 'anchored.dart';

class ScentCueSearchField extends StatelessWidget {
  const ScentCueSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.label,
    this.hint,
    this.clearLabel = 'Limpar pesquisa',
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String label, clearLabel;
  final String? hint;
  final bool enabled;

  void _clear() {
    if (!enabled || controller.text.isEmpty) return;
    controller.clear();
    onChanged('');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller,
    builder: (context, value, _) => CallbackShortcuts(
      bindings: {
        if (enabled && value.text.isNotEmpty)
          const SingleActivator(LogicalKeyboardKey.escape): _clear,
      },
      child: TextField(
        enabled: enabled,
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: const Icon(Icons.search, size: 19),
          // The clear action pops in where the thumb will look for it.
          suffixIcon: value.text.isEmpty
              ? null
              : ScentCueBeat(
                  motion: ScentCueMotion.reveal,
                  onMount: true,
                  edge: false,
                  child: IconButton(
                    tooltip: clearLabel,
                    onPressed: enabled ? _clear : null,
                    icon: const Icon(Icons.close, size: 17),
                  ),
                ),
        ),
      ),
    ),
  );
}

class ScentCueSegments<T> extends StatelessWidget {
  const ScentCueSegments({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final onChanged = this.onChanged;
      final vertical =
          constraints.maxWidth < 300 ||
          MediaQuery.textScalerOf(context).scale(13) > 18;
      return SegmentedButton<T>(
        direction: vertical ? Axis.vertical : Axis.horizontal,
        segments: [
          for (final option in options.entries)
            ButtonSegment(
              value: option.key,
              label: ScentCueBeat(
                motion: ScentCueMotion.choice,
                edge: false,
                signal: option.key == value ? value : null,
                child: Text(option.value),
              ),
            ),
        ],
        selected: {value},
        onSelectionChanged: onChanged == null
            ? null
            : (selection) => onChanged(selection.single),
      );
    },
  );
}

/// A slider whose value follows the gesture without delay. Only the number
/// settles, once, after the thumb is released.
class ScentCueSlider extends StatefulWidget {
  const ScentCueSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.format,
    this.divisions,
  });

  final String label;
  final double value;
  final ValueChanged<double>? onChanged;
  final String Function(double value) format;
  final int? divisions;

  @override
  State<ScentCueSlider> createState() => _ScentCueSliderState();
}

class _ScentCueSliderState extends State<ScentCueSlider> {
  int _released = 0;

  @override
  Widget build(BuildContext context) {
    final palette = SteelPalette.of(context);
    final text = widget.format(widget.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Expanded(child: Text(widget.label)),
              ScentCueBeat(
                motion: ScentCueMotion.tick,
                signal: _released == 0 ? null : _released,
                edge: false,
                child: Text(
                  text,
                  style: TextStyle(
                    color: palette.accent,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
        Slider(
          value: widget.value,
          divisions: widget.divisions,
          semanticFormatterCallback: (value) =>
              '${widget.label}, ${widget.format(value)}',
          onChanged: widget.onChanged,
          onChangeEnd: (_) => setState(() => _released++),
        ),
      ],
    );
  }
}
