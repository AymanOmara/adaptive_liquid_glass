// The Dart samples of the package README, so a renamed API fails here.
// Keep them in step with the README.
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/glass_testing.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class Hello extends StatelessWidget {
  const Hello({super.key});

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => showGlassAlert(context: context, title: 'Hello, glass'),
    child: const Text('Tap me'),
  );
}

void add() {}

List<Widget> oneLine() => [
  const Text('Hello').glassEffect(padding: const EdgeInsets.all(12)),
  const Icon(Icons.add).glassEffect(onPressed: add),
  LiquidGlass(
    glass: Glass.regular.tint(Colors.blue),
    shape: const GlassShape.rect(20),
    padding: const EdgeInsetsDirectional.all(16),
    onPressed: () {},
    child: const Text('Continue'),
  ),
  GlassGroup(
    spacing: 16,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        LiquidGlass(
          shape: const GlassShape.circle(),
          padding: const EdgeInsets.all(14),
          onPressed: () {},
          child: const Icon(Icons.edit),
        ),
        LiquidGlass(
          shape: const GlassShape.circle(),
          padding: const EdgeInsets.all(14),
          onPressed: () {},
          child: const Icon(Icons.share),
        ),
      ],
    ),
  ),
];

Widget chips(List<String> tags) => SingleChildScrollView(
  child: GlassBatch(
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in tags) GlassChip(label: tag, onSelected: (_) {}),
      ],
    ),
  ),
);

const themed = LiquidGlassTheme(
  data: LiquidGlassThemeData(defaultGlass: Glass.clear),
  child: MaterialApp(home: Hello()),
);

Widget adaptive(
  List<GlassTabBarItem> items,
  int tab,
  ValueChanged<int> pick,
  List<NavigationDestination> destinations,
) => GlassAdaptive(
  glass: GlassTabBar(items: items, selectedIndex: tab, onSelected: pick),
  material: (context) => NavigationBar(
    selectedIndex: tab,
    onDestinationSelected: pick,
    destinations: destinations,
  ),
);

Future<void> androidGlass() async {
  await AdaptiveLiquidGlass.initialize(supportLiquidGlassOnAndroid: true);
  runApp(
    const LiquidGlassTheme(
      data: LiquidGlassThemeData(supportLiquidGlassOnAndroid: true),
      child: MaterialApp(home: Hello()),
    ),
  );
}

Widget overMedia(Widget photoGrid) => Stack(
  children: [
    GlassBackdropSource(child: photoGrid),
    Align(
      alignment: AlignmentDirectional.bottomCenter,
      child: const Text('Now playing').glassEffect(),
    ),
  ],
);

Widget highContrast(BuildContext context) => MediaQuery(
  data: MediaQuery.of(context).copyWith(highContrast: true),
  child: const LiquidGlass(child: Text('Readable on a solid surface')),
);

const bridged = MaterialApp(builder: GlassMaterialBridge.builder);

void main() {
  setUp(() => GlassTesting.setUp(iosMajorVersion: 18));
  tearDown(GlassTesting.reset);

  testWidgets('the README samples build', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              const Hello(),
              ...oneLine(),
              SizedBox(height: 100, child: chips(['One', 'Two'])),
              adaptive(
                const [
                  GlassTabBarItem(icon: CupertinoIcons.house, label: 'Home'),
                  GlassTabBarItem(icon: CupertinoIcons.bell, label: 'Alerts'),
                ],
                0,
                (_) {},
                const [
                  NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
                  NavigationDestination(icon: Icon(Icons.info), label: 'Info'),
                ],
              ),
              SizedBox(height: 100, child: overMedia(const SizedBox.expand())),
              const Builder(builder: highContrast),
            ],
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Tap me'));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Hello, glass'), findsOneWidget);
    expect(t.takeException(), isNull);
    // GlassBackdropSource samples on a timer.
    await t.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
