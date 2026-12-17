import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// `GlassPasteButton`, `GlassToggleButton` and `GlassMultiDatePicker`
/// showcase. Run with `flutter run -t lib/more_controls_demo.dart`, and
/// add `--dart-define=MODE=material` for the Material path.
Future<void> main() async {
  await AdaptiveLiquidGlass.initialize();
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MoreControlsDemo(),
    ),
  );
}

const _material = String.fromEnvironment('MODE') == 'material';

/// The demo page.
class MoreControlsDemo extends StatefulWidget {
  /// Creates the page.
  const MoreControlsDemo({super.key});

  @override
  State<MoreControlsDemo> createState() => _MoreControlsDemoState();
}

class _MoreControlsDemoState extends State<MoreControlsDemo> {
  final _text = TextEditingController();
  bool _bold = false;
  bool _italic = true;
  bool _favourites = false;
  Set<DateTime> _days = {
    DateUtils.dateOnly(DateTime.now()),
    DateUtils.dateOnly(DateTime.now().add(const Duration(days: 3))),
  };

  GlassRenderMode? get _mode => _material ? GlassRenderMode.material : null;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      body: SizedBox.expand(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF3A7BD5), Color(0xFFF2994A), Color(0xFFEB5757)],
            ),
          ),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'More controls',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 28),
                _caption('PasteButton: copy some text, then tap Paste'),
                Row(
                  children: [
                    Expanded(
                      child: GlassTextField(
                        controller: _text,
                        placeholder: 'Pasted text lands here',
                        mode: _mode,
                      ),
                    ),
                    const SizedBox(width: 12),
                    GlassPasteButton(
                      mode: _mode,
                      onPaste: (text) => setState(() => _text.text = text),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GlassPasteButton(
                    iconOnly: true,
                    mode: _mode,
                    onPaste: (text) => setState(() => _text.text = text),
                  ),
                ),
                const SizedBox(height: 28),
                _caption('systemControl: no "Allow Paste" prompt (iOS 16+)'),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GlassPasteButton(
                    systemControl: true,
                    mode: _mode,
                    onPaste: (text) => setState(() => _text.text = text),
                  ),
                ),
                const SizedBox(height: 28),
                _caption('Toggle with .toggleStyle(.button)'),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    GlassToggleButton(
                      value: _bold,
                      icon: CupertinoIcons.bold,
                      semanticLabel: 'Bold',
                      mode: _mode,
                      onChanged: (v) => setState(() => _bold = v),
                    ),
                    GlassToggleButton(
                      value: _italic,
                      icon: CupertinoIcons.italic,
                      semanticLabel: 'Italic',
                      mode: _mode,
                      onChanged: (v) => setState(() => _italic = v),
                    ),
                    GlassToggleButton(
                      value: _favourites,
                      icon: CupertinoIcons.heart,
                      label: 'Favourites only',
                      mode: _mode,
                      onChanged: (v) => setState(() => _favourites = v),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _caption('MultiDatePicker: ${_days.length} days picked'),
                ColoredBox(
                  color: Colors.white,
                  child: GlassMultiDatePicker(
                    value: _days,
                    firstDate: today,
                    lastDate: today.add(const Duration(days: 365)),
                    mode: _mode,
                    onChanged: (days) => setState(() => _days = days),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(text, style: const TextStyle(color: Colors.white70)),
  );
}
