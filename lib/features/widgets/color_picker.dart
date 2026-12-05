import 'package:flutter/material.dart';

import '../../core/l10n/lang.dart';
import '../themes/app_theme.dart';

/// Simple HSV colour picker (custom colour – spec §12.3, §12.4).
Future<Color?> pickColor(BuildContext context, Color initial, {String? title}) {
  return showDialog<Color>(
    context: context,
    builder: (ctx) => _ColorPickerDialog(initial: initial, title: title),
  );
}

class _ColorPickerDialog extends StatefulWidget {
  final Color initial;
  final String? title;
  const _ColorPickerDialog({required this.initial, this.title});
  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial);
  late final TextEditingController _hex = TextEditingController(text: _toHex(widget.initial));

  static String _toHex(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

  void _set(HSVColor h) {
    setState(() => _hsv = h);
    _hex.text = _toHex(h.toColor());
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  Widget _slider(String label, double value, double max, ValueChanged<double> onChanged, List<Color> gradient) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: context.tt.labelMedium),
      Container(
        height: 14,
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: LinearGradient(colors: gradient)),
      ),
      Slider(value: value, max: max, onChanged: onChanged),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    return AlertDialog(
      title: Text(widget.title ?? context.tr('انتخاب رنگ', 'Pick a colour')),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 20)],
              ),
            ),
            const SizedBox(height: 12),
            _slider(context.tr('رنگ', 'Hue'), _hsv.hue, 360, (v) => _set(_hsv.withHue(v)),
                [for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h.toDouble(), 1, 1).toColor()]),
            _slider(context.tr('اشباع', 'Saturation'), _hsv.saturation, 1, (v) => _set(_hsv.withSaturation(v)),
                [_hsv.withSaturation(0).toColor(), _hsv.withSaturation(1).toColor()]),
            _slider(context.tr('روشنایی', 'Brightness'), _hsv.value, 1, (v) => _set(_hsv.withValue(v)),
                [Colors.black, _hsv.withValue(1).toColor()]),
            TextField(
              controller: _hex,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(prefixText: '#', labelText: 'HEX'),
              onSubmitted: (t) {
                final v = int.tryParse(t.replaceAll('#', ''), radix: 16);
                if (v != null && t.replaceAll('#', '').length == 6) setState(() => _hsv = HSVColor.fromColor(Color(0xFF000000 | v)));
              },
            ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('انصراف', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(context, color), child: Text(context.tr('تأیید', 'OK'))),
      ],
    );
  }
}

/// Row of colour swatches with a trailing "custom" tile.
class ColorSwatchRow extends StatelessWidget {
  final List<int> colors;
  final int selected;
  final ValueChanged<int> onSelected;
  final String? pickerTitle;
  const ColorSwatchRow({super.key, required this.colors, required this.selected, required this.onSelected, this.pickerTitle});

  @override
  Widget build(BuildContext context) {
    final isCustom = !colors.contains(selected);
    Widget dot(Color c, bool sel, VoidCallback onTap, {Widget? child}) => Semantics(
          button: true,
          selected: sel,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c,
                border: Border.all(color: sel ? Colors.white : Colors.white24, width: sel ? 3 : 1),
                boxShadow: sel ? [BoxShadow(color: c.withValues(alpha: 0.7), blurRadius: 14)] : null,
              ),
              child: child,
            ),
          ),
        );
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final c in colors) dot(Color(c), c == selected, () => onSelected(c)),
      dot(
        isCustom ? Color(selected) : Colors.transparent,
        isCustom,
        () async {
          final c = await pickColor(context, Color(selected), title: pickerTitle);
          if (c != null) onSelected(c.toARGB32());
        },
        child: const Icon(Icons.colorize_rounded, size: 18),
      ),
    ]);
  }
}
