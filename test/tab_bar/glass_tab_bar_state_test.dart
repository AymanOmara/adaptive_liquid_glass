import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_minimize_controller.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_minimize_scope.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

import '../api/hosts.dart';

const _pillColor = Color(0xFF00FF00);

List<GlassTabBarItem> _tabs(int n) => [
  for (var i = 0; i < n; i++)
    GlassTabBarItem(icon: CupertinoIcons.circle, label: 'T$i'),
];

/// A bar whose items and selection the test sets.
class _Host extends StatefulWidget {
  const _Host(this.count, this.selected, {super.key, this.onSelected});
  final int count;
  final int selected;
  final void Function(_HostState host, int index)? onSelected;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late int count = widget.count;
  late int selected = widget.selected;
  Brightness brightness = Brightness.light;
  GlassRenderMode? mode;
  void set(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(platformBrightness: brightness),
    child: GlassTabBar(
      items: _tabs(count),
      selectedIndex: selected,
      indicatorColor: _pillColor,
      mode: mode,
      onSelected: (i) => widget.onSelected == null
          ? setState(() => selected = i)
          : widget.onSelected!(this, i),
    ),
  );
}

Finder get _lens => find.byWidgetPredicate(
  (w) => w is LiquidGlass && w.glass?.variant == GlassVariant.clear,
);

double _pillX(WidgetTester t) => t
    .getCenter(
      find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is ShapeDecoration &&
            (w.decoration as ShapeDecoration).color == _pillColor,
      ),
    )
    .dx;

double _tabX(WidgetTester t, int i) => t.getCenter(find.text('T$i').first).dx;

const _frame = Duration(milliseconds: 16);

void main() {
  setUp(() {
    GlassProgram.instance.debugReset(skipLoad: true);
  });
  tearDown(() => GlassPlatform.instance.debugReset());

  _HostState host(WidgetTester t) => t.state<_HostState>(find.byType(_Host));

  /// Holds tab 0 of a bar, drags to tab [to] fast and lets go while the
  /// lens is still travelling there.
  Future<void> throwTo(WidgetTester t, int to) async {
    final g = await t.startGesture(t.getCenter(find.text('T0').first));
    await t.pump(TabBarMetrics.tapHold);
    await t.pump(_frame);
    await g.moveTo(t.getCenter(find.text('T$to').first));
    await t.pump(_frame);
    await g.up();
    await t.pump();
  }

  testWidgets('a selection change while a released lens travels does not '
      'leave the lens up', (t) async {
    shaderEnv();
    await t.pumpWidget(plainHost(const _Host(5, 0)));
    await throwTo(t, 4);
    expect(host(t).selected, 4);
    host(t).set(() => host(t).selected = 0);
    await t.pumpAndSettle();
    expect(_lens, findsNothing);
    expect(_pillX(t), closeTo(_tabX(t, 0), 1));
  }, variant: ios);

  testWidgets('right to left: tabs added while a released lens travels do '
      'not leave the lens up', (t) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(const _Host(3, 0), direction: TextDirection.rtl),
    );
    await throwTo(t, 2);
    host(t).set(() => host(t).count = 5);
    await t.pumpAndSettle();
    expect(_lens, findsNothing);
    expect(_pillX(t), closeTo(_tabX(t, 2), 1));
  }, variant: ios);

  testWidgets('a brightness change does not cut the pill\'s slide short', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(plainHost(const _Host(5, 0)));
    host(t).set(() => host(t).selected = 4);
    await t.pump();
    for (var i = 0; i < 4; i++) {
      await t.pump(_frame);
    }
    final before = _pillX(t);
    host(t).set(() => host(t).brightness = Brightness.dark);
    await t.pump(_frame);
    expect(_tabX(t, 4) - _pillX(t), greaterThan(5));
    expect(_pillX(t), greaterThan(before));
    await t.pumpAndSettle();
    expect(_pillX(t), closeTo(_tabX(t, 4), 1));
  }, variant: ios);

  testWidgets('a reading direction change moves the pill with its tab', (
    t,
  ) async {
    shaderEnv();
    final key = GlobalKey();
    await t.pumpWidget(plainHost(_Host(3, 0, key: key)));
    await t.pumpWidget(
      plainHost(_Host(3, 0, key: key), direction: TextDirection.rtl),
    );
    expect(_pillX(t), closeTo(_tabX(t, 0), 1));
  }, variant: ios);

  testWidgets('each new press magnifies the tabs from flat', (t) async {
    shaderEnv();
    await t.pumpWidget(plainHost(const _Host(3, 0)));
    // The largest horizontal scale a tab copy is drawn at.
    double magnified() => t
        .widgetList<Transform>(
          find.descendant(
            of: find.byType(GlassTabBar),
            matching: find.byType(Transform),
          ),
        )
        .map((w) => w.transform.storage[0])
        .fold(1, (a, b) => a > b ? a : b);
    Future<double> press() async {
      final g = await t.startGesture(t.getCenter(find.text('T0').first));
      await t.pump();
      await t.pump(_frame);
      final m = magnified();
      await t.pump(const Duration(milliseconds: 400));
      await g.up();
      await t.pumpAndSettle();
      return m;
    }

    final first = await press();
    expect(await press(), closeTo(first, 0.005));
  }, variant: ios);

  testWidgets('a held pick the parent rejects still shrinks its lens', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(plainHost(_Host(3, 0, onSelected: (_, _) {})));
    final g = await t.startGesture(t.getCenter(find.text('T1').first));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    final held = t.getSize(_lens).height;
    await g.up();
    await t.pump();
    await t.pump(_frame);
    await t.pump(_frame);
    expect(_lens, findsOneWidget);
    expect(t.getSize(_lens).height, inExclusiveRange(held - 22, held + 1));
    await t.pumpAndSettle();
    expect(_lens, findsNothing);
    expect(_pillX(t), closeTo(_tabX(t, 0), 1));
  }, variant: ios);

  testWidgets('a bar with no width yet lays out', (t) async {
    shaderEnv();
    for (final onSearch in [null, () {}]) {
      await t.pumpWidget(
        plainHost(
          SizedBox(
            width: 0,
            child: GlassTabBar(
              items: _tabs(5),
              selectedIndex: 0,
              onSelected: (_) {},
              onSearch: onSearch,
            ),
          ),
        ),
      );
      // Only the content may run past a bar that has no room.
      final error = t.takeException();
      expect(error == null || '$error'.contains('overflowed'), isTrue);
    }
  }, variant: ios);

  for (final scale in [1.3, 2.0, 3.0]) {
    testWidgets('labels at $scale stay inside the bar', (t) async {
      shaderEnv();
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData.fromView(t.view)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Center(
              child: SizedBox(
                width: 370,
                child: GlassTabBar(
                  items: [
                    for (var i = 0; i < 5; i++)
                      GlassTabBarItem(
                        icon: CupertinoIcons.circle,
                        label: 'الإعدادات العامة $i',
                        badge: '12',
                      ),
                  ],
                  selectedIndex: 0,
                  onSelected: (_) {},
                  labelMaxTextScale: scale,
                ),
              ),
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull);
      final bar = t.getRect(find.byType(GlassTabBar));
      final label = t.getRect(find.textContaining('الإعدادات').first);
      expect(label.bottom, lessThanOrEqualTo(bar.bottom));
    }, variant: ios);
  }

  testWidgets('a search bar in an unbounded width keeps its tabs\' width', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(
        Row(
          children: [
            GlassTabBar(
              items: _tabs(2),
              selectedIndex: 0,
              onSelected: (_) {},
              onSearch: () {},
            ),
          ],
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(_tabX(t, 1) - _tabX(t, 0), 86);
  }, variant: ios);

  testWidgets('a press cut short by a path change does not hold the bar', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(appHost(const _Host(3, 0)));
    final g = await t.startGesture(t.getCenter(find.text('T1').first));
    await t.pump(const Duration(milliseconds: 50));
    host(t).set(() => host(t).mode = GlassRenderMode.material);
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    host(t).set(() => host(t).mode = null);
    await t.pumpAndSettle();
    expect(_lens, findsNothing);
    host(t).set(() => host(t).selected = 2);
    await t.pumpAndSettle();
    expect(_pillX(t), closeTo(_tabX(t, 2), 1));
  }, variant: ios);

  testWidgets('assistive tech hears each tab\'s place, spacers left out', (
    t,
  ) async {
    shaderEnv();
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      plainHost(
        GlassTabBar(
          items: [
            ..._tabs(2),
            const GlassTabBarItem.spacer(),
            const GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Last'),
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ),
    );
    expect(t.getSemantics(find.text('T0')).hint, 'Tab 1 of 3');
    expect(t.getSemantics(find.text('Last')).hint, 'Tab 3 of 3');
    semantics.dispose();
  }, variant: ios);

  testWidgets('assistive tech activating the selected tab picks nothing, as '
      'a tap', (t) async {
    shaderEnv();
    final semantics = t.ensureSemantics();
    final picks = <int>[];
    await t.pumpWidget(
      plainHost(_Host(3, 0, onSelected: (_, i) => picks.add(i))),
    );
    await t.tap(find.text('T0').first, warnIfMissed: false);
    await t.pumpAndSettle();
    t.semantics.tap(find.semantics.byLabel('T0'));
    await t.pumpAndSettle();
    expect(picks, isEmpty);
    semantics.dispose();
  }, variant: ios);

  group('minimized', () {
    test('a new scroll view starts its own 75 pt', () {
      final c = TabBarMinimizeController()
        ..scrolled(0, 0, 'a')
        ..scrolled(60, 0, 'a')
        ..scrolled(100, 0, 'b')
        ..scrolled(120, 0, 'b');
      expect(c.minimized, isFalse);
      c.scrolled(180, 0, 'b');
      expect(c.minimized, isTrue);
    });

    testWidgets('with larger labels the icon leaves from its place', (t) async {
      shaderEnv();
      final c = TabBarMinimizeController();
      addTearDown(c.dispose);
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData.fromView(t.view)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: TabBarMinimizeScope(
                controller: c,
                child: GlassTabBar(
                  items: const [
                    GlassTabBarItem(icon: CupertinoIcons.house, label: 'A'),
                    GlassTabBarItem(icon: CupertinoIcons.gear, label: 'B'),
                  ],
                  selectedIndex: 0,
                  onSelected: (_) {},
                  labelMaxTextScale: 2,
                  minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
                ),
              ),
            ),
          ),
        ),
      );
      final icon = find.byIcon(CupertinoIcons.house);
      final from = t.getCenter(icon).dy;
      c
        ..scrolled(0, 0)
        ..scrolled(200, 0);
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      expect(icon, findsNWidgets(2));
      expect(t.getCenter(icon.last).dy, closeTo(from, 1.5));
    }, variant: ios);

    testWidgets('switching tabs brings the bar back', (t) async {
      shaderEnv();
      final tab = ValueNotifier(0);
      addTearDown(tab.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder(
            valueListenable: tab,
            builder: (_, selected, _) => GlassScaffold(
              tabBar: GlassTabBar(
                items: _tabs(2),
                selectedIndex: selected,
                onSelected: (_) {},
                minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
              ),
              body: IndexedStack(
                index: selected,
                children: [
                  ListView(
                    children: [
                      for (var i = 0; i < 60; i++)
                        SizedBox(height: 44, child: Text('Row $i')),
                    ],
                  ),
                  const Center(child: Text('Short page')),
                ],
              ),
            ),
          ),
        ),
      );
      await t.drag(find.text('Row 3'), const Offset(0, -200));
      await t.pumpAndSettle();
      expect(find.text('T1'), findsNothing);
      tab.value = 1;
      await t.pumpAndSettle();
      expect(find.text('T1'), findsOneWidget);
    }, variant: ios);
  });
}
