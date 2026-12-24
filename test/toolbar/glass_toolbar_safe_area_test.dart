import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// A landscape phone with a notch: 59-pt side safe areas.
const _side = 59.0;

Widget _app(Widget home) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      padding: const EdgeInsets.symmetric(horizontal: _side),
      viewPadding: const EdgeInsets.symmetric(horizontal: _side),
    ),
    child: child!,
  ),
  home: home,
);

Widget _button(String label) => GlassButton.icon(
  onPressed: () {},
  icon: CupertinoIcons.share,
  semanticLabel: label,
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void landscape(WidgetTester t) {
    t.view.physicalSize = const Size(932, 430);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('the toolbar keeps inside the side safe areas', (t) async {
    shaderEnv();
    landscape(t);
    await t.pumpWidget(
      _app(
        GlassScaffold(
          body: const SizedBox.expand(),
          toolbar: GlassToolbar(
            children: [_button('a'), const GlassToolbarSpacer(), _button('b')],
          ),
        ),
      ),
    );
    final buttons = find.byType(GlassButton);
    expect(t.getRect(buttons.first).left, _side + 28);
    expect(t.getRect(buttons.last).right, 932 - _side - 28);
  }, variant: ios);

  testWidgets('the accessory and the floating button keep inside them', (
    t,
  ) async {
    shaderEnv();
    landscape(t);
    await t.pumpWidget(
      _app(
        GlassScaffold(
          body: const SizedBox.expand(),
          bottomAccessory: const GlassBottomAccessory(child: Text('Now')),
          floatingActionButton: _button('add'),
        ),
      ),
    );
    final accessory = t.getRect(find.byType(GlassBottomAccessory));
    expect(accessory.left, _side + 21);
    expect(accessory.right, 932 - _side - 21);
    expect(
      t.getRect(find.byType(GlassButton)).right,
      lessThanOrEqualTo(932 - _side),
    );
  }, variant: ios);

  testWidgets('a toolbar in a nested scaffold sits above the outer tab bar', (
    t,
  ) async {
    shaderEnv();
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(bottom: 34);
    t.view.viewPadding = const FakeViewPadding(bottom: 34);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: GlassScaffold(
          tabBar: GlassTabBar(
            items: const [
              GlassTabBarItem(icon: CupertinoIcons.house, label: 'Home'),
              GlassTabBarItem(icon: CupertinoIcons.person, label: 'Me'),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
          body: GlassScaffold(
            body: const SizedBox.expand(),
            toolbar: GlassToolbar(children: [_button('a')]),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getRect(find.byType(GlassToolbar)).bottom,
      lessThanOrEqualTo(t.getRect(find.byType(GlassTabBar)).top),
    );
  }, variant: ios);
}
