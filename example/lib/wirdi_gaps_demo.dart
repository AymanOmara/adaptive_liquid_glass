// This page is deliberately on the old `package:flutter/material.dart`, the
// way Wirdi (GetMaterialApp) is, to check `GlassMaterialBridge`.
// ignore_for_file: deprecated_member_use

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Every API added for Wirdi on the feature/wirdi-gaps branch, on one page,
/// under a plain `flutter/material` `MaterialApp` with the bridge.
///
/// Run with `flutter run -t lib/wirdi_gaps_demo.dart`. Add
/// `--dart-define=MODE=material` to force the Material path on iOS, and
/// `--dart-define=DARK=true` or `--dart-define=RTL=true` for dark mode or
/// Arabic. See docs/handover-wirdi-gaps.md for what to check on each row.
Future<void> main() async {
  await AdaptiveLiquidGlass.initialize();
  runApp(const WirdiGapsApp());
}

const _material = String.fromEnvironment('MODE') == 'material';
const _dark = bool.fromEnvironment('DARK');
const _rtl = bool.fromEnvironment('RTL');

/// A legacy Material app, as Wirdi's is, with the bridge as its builder.
class WirdiGapsApp extends StatelessWidget {
  /// Creates the app.
  const WirdiGapsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF0F7B5F)),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF0F7B5F),
        brightness: Brightness.dark,
      ),
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      locale: _rtl ? const Locale('ar') : null,
      supportedLocales: const [Locale('en'), Locale('ar')],
      // Wirdi's own delegates; the bridge adds the material_ui ones itself.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      navigatorKey: wirdiGapsNavigatorKey,
      builder: GlassMaterialBridge.builder,
      home: const WirdiGapsDemo(),
    );
  }
}

/// The app's navigator, for the toast with no page context (item 11).
final wirdiGapsNavigatorKey = GlobalKey<NavigatorState>();

/// The demo page.
class WirdiGapsDemo extends StatefulWidget {
  /// Creates the page.
  const WirdiGapsDemo({super.key});

  @override
  State<WirdiGapsDemo> createState() => _WirdiGapsDemoState();
}

enum _Period { day, week, month }

class _WirdiGapsDemoState extends State<WirdiGapsDemo> {
  GlassRenderMode? get _mode => _material ? GlassRenderMode.material : null;

  String _result = 'Results show here.';
  double _progress = 0.35;
  double _slider = 0.4;
  double _scrub = 0.2;
  double _speed = 1;
  bool _toggle = true;
  _Period _period = _Period.week;

  void _show(String text) => setState(() => _result = text);

  String _time(double fraction) {
    final s = (fraction * 600).round();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _button(String label, VoidCallback onPressed) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: GlassButton(onPressed: onPressed, mode: _mode, child: Text(label)),
  );

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: const Text('Wirdi gaps')),
        // The last result stays pinned above the list.
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(_result, key: const Key('result')),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 48),
                children: [
                  _title('1. Text-input alerts'),
                  _button('Rename (one field, max 20)', () async {
                    final name = await showGlassTextPrompt(
                      context: context,
                      title: 'Rename list',
                      placeholder: 'Name',
                      initialValue: 'Morning wird',
                      maxLength: 20,
                      mode: _mode,
                    );
                    _show('Prompt returned: $name');
                  }),
                  _button('Count (number pad, must be 1 to 1000)', () async {
                    final values = await showGlassTextInputAlert(
                      context: context,
                      title: 'Set a goal',
                      message: 'How many times a day?',
                      icon: const Icon(Icons.flag_outlined),
                      fields: [
                        GlassAlertTextField(
                          placeholder: 'Count',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                        const GlassAlertTextField(
                          placeholder: 'Note (optional)',
                        ),
                      ],
                      canConfirm: (v) {
                        final n = int.tryParse(v.first);
                        return n != null && n >= 1 && n <= 1000;
                      },
                      mode: _mode,
                    );
                    _show('Alert returned: $values');
                  }),
                  _title('2. Time picker'),
                  _button('Pick a reminder time', () async {
                    final time = await showGlassTimePicker(
                      context: context,
                      initialTime: const GlassTimeOfDay(hour: 5, minute: 30),
                      helpText: 'Reminder',
                      minuteInterval: 5,
                      mode: _mode,
                    );
                    _show('Time picker returned: $time');
                  }),
                  _title('3. Progress'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        GlassProgressIndicator.circular(
                          value: _progress,
                          size: 44,
                          strokeWidth: 5,
                          tint: const Color(0xFF0F7B5F),
                          trackColor: const Color(0x330F7B5F),
                          mode: _mode,
                        ),
                        const SizedBox(width: 16),
                        GlassProgressIndicator.circular(mode: _mode),
                        const SizedBox(width: 16),
                        Expanded(
                          child: GlassProgressIndicator(
                            value: _progress,
                            trackColor: const Color(0x33000000),
                            mode: _mode,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _button('Add 10%', () {
                    setState(() => _progress = (_progress + 0.1) % 1.0);
                  }),
                  _title('4. Menu from your own chip'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: GlassMenuButton.custom(
                        semanticLabel: 'Playback speed',
                        mode: _mode,
                        builder: (context, open) => ActionChip(
                          label: Text('${_speed}x'),
                          onPressed: open,
                        ),
                        items: [
                          for (final s in const [0.75, 1.0, 1.25, 1.5, 2.0])
                            GlassMenuItem(
                              label: '${s}x',
                              checked: s == _speed,
                              onSelected: () => setState(() => _speed = s),
                            ),
                        ],
                      ),
                    ),
                  ),
                  _title('5. Scrollable sheet'),
                  _button('Open a 60-row sheet', () {
                    showGlassScrollableSheet<void>(
                      context: context,
                      mode: _mode,
                      builder: (context, controller) => ListView.builder(
                        controller: controller,
                        itemCount: 60,
                        itemBuilder: (context, i) =>
                            ListTile(title: Text('Surah ${i + 1}')),
                      ),
                    );
                  }),
                  _title('6. Switch row'),
                  GlassToggleListTile(
                    title: const Text('Daily reminder'),
                    subtitle: const Text('Tap anywhere on the row'),
                    leading: const Icon(Icons.notifications_outlined),
                    value: _toggle,
                    onChanged: (v) => setState(() => _toggle = v),
                    mode: _mode,
                  ),
                  _title('7. Segments with text'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassSegmentedControl<_Period>(
                      segments: [
                        GlassSegment.text(value: _Period.day, text: 'Day'),
                        GlassSegment.text(value: _Period.week, text: 'Week'),
                        GlassSegment.text(value: _Period.month, text: 'Month'),
                      ],
                      selected: _period,
                      onChanged: (p) => setState(() => _period = p),
                      mode: _mode,
                    ),
                  ),
                  _title('8. Search with onClear'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassSearchField(
                      placeholder: 'Type, then tap the clear button',
                      onClear: () => _show('onClear called'),
                      mode: _mode,
                    ),
                  ),
                  _title('9. Slider bubble and compact scrubber'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassSlider(
                      value: _slider,
                      label: '${(_slider * 100).round()}%',
                      onChanged: (v) => setState(() => _slider = v),
                      mode: _mode,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      height: 24,
                      child: GlassSlider.compact(
                        value: _scrub,
                        label: _time(_scrub),
                        onChanged: (v) => setState(() => _scrub = v),
                        mode: _mode,
                      ),
                    ),
                  ),
                  _title('10. Spinner in a small box'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final s in const [12.0, 16.0, 24.0]) ...[
                          SizedBox.square(
                            dimension: s,
                            child: GlassActivityIndicator.fit(mode: _mode),
                          ),
                          const SizedBox(width: 16),
                        ],
                      ],
                    ),
                  ),
                  _title('11. Toast with no page context'),
                  _button('Toast from the navigator key', () {
                    showGlassToast(
                      wirdiGapsNavigatorKey.currentContext!,
                      message: 'Saved from the navigator key',
                      mode: _mode,
                    );
                  }),
                  _button('Toast with showGlassToastOn', () {
                    showGlassToastOn(
                      wirdiGapsNavigatorKey.currentState!,
                      message: 'Saved with no context',
                      icon: Icons.check,
                      mode: _mode,
                    );
                  }),
                  _title('12. Alert with icon and values'),
                  _button('Remind me in…', () async {
                    final minutes = await showGlassValueAlert<int>(
                      context: context,
                      title: 'Remind me in',
                      icon: const Icon(Icons.alarm),
                      actions: const [
                        GlassDialogAction(label: '5 minutes', value: 5),
                        GlassDialogAction(label: '1 hour', value: 60),
                        GlassDialogAction(
                          label: 'Cancel',
                          role: GlassButtonRole.cancel,
                        ),
                      ],
                      mode: _mode,
                    );
                    _show('Value alert returned: $minutes');
                  }),
                  _title('13 and 14'),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'This page runs on flutter/material with only '
                      'GlassMaterialBridge.builder added, and imports both '
                      'flutter/material and the package with no RangeValues clash.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
