import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

/// The style of the [GlassButton] under the toggle.
GlassButtonStyle _style(WidgetTester t) =>
    t.widget<GlassButton>(find.byType(GlassButton)).style;

/// A toggle button that keeps its own value, so taps show up.
class _Host extends StatefulWidget {
  const _Host({this.log});

  /// Collects each reported value.
  final List<bool>? log;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool on = false;

  @override
  Widget build(BuildContext context) => GlassToggleButton(
    value: on,
    icon: CupertinoIcons.bold,
    label: 'Bold',
    onChanged: (v) {
      widget.log?.add(v);
      setState(() => on = v);
    },
  );
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('off is plain glass, on is prominent glass', (t) async {
    shaderEnv();
    await t.pumpWidget(plainHost(const _Host()));
    expect(_style(t), ToggleButtonMetrics.offStyle);
    expect(find.byType(LiquidGlass), findsOneWidget);
    await t.tap(find.text('Bold'));
    await t.pump();
    expect(_style(t), ToggleButtonMetrics.onStyle);
  }, variant: ios);

  testWidgets('each tap reports the opposite value', (t) async {
    shaderEnv();
    final log = <bool>[];
    await t.pumpWidget(plainHost(_Host(log: log)));
    await t.tap(find.text('Bold'));
    await t.pump();
    await t.tap(find.text('Bold'));
    await t.pump();
    expect(log, [true, false]);
  }, variant: ios);

  testWidgets('assistive tech reads a toggled button', (t) async {
    shaderEnv();
    final s = t.ensureSemantics();
    await t.pumpWidget(
      plainHost(
        GlassToggleButton(value: true, label: 'Bold', onChanged: (_) {}),
      ),
    );
    expect(
      t.getSemantics(find.text('Bold')),
      isSemantics(
        isButton: true,
        hasToggledState: true,
        isToggled: true,
        label: 'Bold',
        hasTapAction: true,
      ),
    );
    s.dispose();
  }, variant: ios);

  testWidgets('icon-only reads its semanticLabel', (t) async {
    shaderEnv();
    final s = t.ensureSemantics();
    await t.pumpWidget(
      plainHost(
        GlassToggleButton(
          value: false,
          icon: CupertinoIcons.bold,
          semanticLabel: 'Bold',
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.byType(Text), findsNothing);
    expect(
      t.getSemantics(find.byIcon(CupertinoIcons.bold)),
      isSemantics(label: 'Bold', hasToggledState: true, isToggled: false),
    );
    s.dispose();
  }, variant: ios);

  testWidgets('null onChanged disables it', (t) async {
    shaderEnv();
    final s = t.ensureSemantics();
    await t.pumpWidget(
      plainHost(
        const GlassToggleButton(value: false, label: 'Bold', onChanged: null),
      ),
    );
    expect(
      t.getSemantics(find.text('Bold')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    s.dispose();
  }, variant: ios);

  testWidgets('right to left: the glyph is right of the label', (t) async {
    shaderEnv();
    await t.pumpWidget(plainHost(const _Host(), direction: TextDirection.rtl));
    expect(
      t.getCenter(find.byIcon(CupertinoIcons.bold)).dx,
      greaterThan(t.getCenter(find.text('Bold')).dx),
    );
  }, variant: ios);

  testWidgets('dark mode builds and still toggles', (t) async {
    shaderEnv();
    final log = <bool>[];
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.dark),
        child: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: plainHost(_Host(log: log)),
        ),
      ),
    );
    await t.tap(find.text('Bold'));
    await t.pump();
    expect(log, [true]);
  }, variant: ios);

  testWidgets('Material path: no glass, still toggles', (t) async {
    shaderEnv();
    final log = <bool>[];
    await t.pumpWidget(appHost(_Host(log: log)));
    expect(find.byType(LiquidGlass), findsNothing);
    await t.tap(find.text('Bold'));
    await t.pump();
    expect(log, [true]);
    expect(_style(t), ToggleButtonMetrics.onStyle);
  }, variant: android);
}
