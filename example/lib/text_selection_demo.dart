import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// `GlassTextSelectionToolbar`: iOS 26's glass edit menu over selected
/// text, in a text field and over selectable text, beside Flutter's own
/// pre-26 menu for comparison.
/// `flutter run -t lib/text_selection_demo.dart`; `--dart-define=MODE=material`
/// for the Material path.
void main() async {
  await AdaptiveLiquidGlass.initialize(mode: GlassRenderMode.shader);
  runApp(const TextSelectionDemo());
}

const GlassRenderMode? _mode = String.fromEnvironment('MODE') == 'material'
    ? GlassRenderMode.material
    : null;

/// The demo app.
class TextSelectionDemo extends StatelessWidget {
  /// Creates it.
  const TextSelectionDemo({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(),
    darkTheme: ThemeData(brightness: Brightness.dark),
    home: const _Home(),
  );
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit menu')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const _Caption('Glass edit menu: select text to show it'),
        CupertinoTextField(
          placeholder: 'Type, then double-tap a word',
          contextMenuBuilder: (context, state) =>
              GlassTextSelectionToolbar.editableText(
                editableTextState: state,
                mode: _mode,
              ),
        ),
        const SizedBox(height: 24),
        const _Caption('Over selectable text'),
        SelectionArea(
          contextMenuBuilder: (context, state) =>
              GlassTextSelectionToolbar.selectableRegion(
                selectableRegionState: state,
                mode: _mode,
              ),
          child: const Text(
            'Long-press this paragraph to select it. The menu pages with '
            'chevrons when its items do not fit, and keeps right-to-left '
            'order in Arabic or Hebrew.',
          ),
        ),
        const SizedBox(height: 24),
        const _Caption('Custom items'),
        CupertinoTextField(
          placeholder: 'Select text for Bold and Translate',
          contextMenuBuilder: (context, state) => GlassTextSelectionToolbar(
            anchors: state.contextMenuAnchors,
            buttonItems: [
              ...state.contextMenuButtonItems,
              ContextMenuButtonItem(
                label: 'Bold',
                onPressed: () => ContextMenuController.removeAny(),
              ),
              ContextMenuButtonItem(
                label: 'Translate',
                onPressed: () => ContextMenuController.removeAny(),
              ),
            ],
            mode: _mode,
          ),
        ),
        const SizedBox(height: 24),
        const _Caption("Flutter's own menu, for comparison"),
        const CupertinoTextField(placeholder: 'The pre-26 dark toolbar'),
      ],
    ),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.labelLarge),
  );
}
