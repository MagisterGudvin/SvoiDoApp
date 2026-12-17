import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';

String hexLabel(int rgb) =>
    '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

Future<int?> pickColour(BuildContext context, int initial) =>
    showDialog<int>(context: context, builder: (_) => _ColourPicker(initial));

class _ColourPicker extends StatefulWidget {
  const _ColourPicker(this.initial);
  final int initial;
  @override
  State<_ColourPicker> createState() => _ColourState();
}

class _ColourState extends State<_ColourPicker> {
  late HSVColor hsv = HSVColor.fromColor(
    SvoiDoDesign.rgbColour(widget.initial),
  );
  late final text = TextEditingController(text: hexLabel(widget.initial));
  bool valid = true;
  int get rgb => hsv.toColor().toARGB32() & 0xffffff;
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void slide(HSVColor value) => setState(() {
    hsv = value;
    valid = true;
    text.text = hexLabel(rgb);
  });
  @override
  Widget build(BuildContext context) {
    final s = context.words;
    Widget control(
      String label,
      double value,
      double max,
      ValueChanged<double> action,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        Slider(
          value: value,
          min: 0,
          max: max,
          onChanged: action,
          semanticFormatterCallback: (v) =>
              max == 360 ? '${v.round()}°' : '${(v * 100).round()}%',
        ),
      ],
    );
    return SvoiDoDesign.dialog(
      hasInput: true,
      title: Text(s.customAccent),
      content: SizedBox(
        width: 330,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: hsv.toColor(),
                borderRadius: SvoiDoDesign.controlRadius,
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: text,
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'HEX',
                hintText: '#8E75FF',
                errorText: valid ? null : s.hexError,
                errorMaxLines: 3,
              ),
              onChanged: (input) => setState(() {
                final raw = input.trim();
                valid = RegExp(r'^#?[a-fA-F0-9]{6}$').hasMatch(raw);
                if (valid) {
                  hsv = HSVColor.fromColor(
                    SvoiDoDesign.rgbColour(
                      int.parse(raw.replaceFirst('#', ''), radix: 16),
                    ),
                  );
                }
              }),
            ),
            const SizedBox(height: 14),
            control(s.hueLabel, hsv.hue, 360, (v) => slide(hsv.withHue(v))),
            control(
              s.saturationLabel,
              hsv.saturation,
              1,
              (v) => slide(hsv.withSaturation(v)),
            ),
            control(
              s.brightnessLabel,
              hsv.value,
              1,
              (v) => slide(hsv.withValue(v)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: valid ? () => Navigator.pop(context, rgb) : null,
          child: Text(s.save),
        ),
      ],
    );
  }
}
