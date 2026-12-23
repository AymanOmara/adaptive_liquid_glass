import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const double _screen = 800;
const double _keyboard = 300;

/// A field at the bottom of the sheet, where a keyboard would cover it.
const Widget _field = Column(
  children: [
    Spacer(),
    Material(type: MaterialType.transparency, child: TextField()),
  ],
);

void _view(WidgetTester t) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(400, _screen);
  addTearDown(t.view.reset);
}

void _showKeyboard(WidgetTester t) =>
    t.view.viewInsets = const FakeViewPadding(bottom: _keyboard);

Widget _host(void Function(BuildContext) open) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => open(context),
          child: const Text('Open'),
        ),
      ),
    ),
  ),
);

Future<void> _open(
  WidgetTester t,
  List<GlassSheetDetent> detents,
  WidgetBuilder builder,
) async {
  _view(t);
  await t.pumpWidget(
    _host(
      (context) => showGlassSheet<void>(
        context: context,
        detents: detents,
        builder: builder,
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

double _height(WidgetTester t) => t.getSize(find.byType(GlassSheet)).height;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final (name, detent) in [
    ('medium', GlassSheetDetent.medium),
    ('large', GlassSheetDetent.large),
  ]) {
    testWidgets('a $name sheet keeps its field above the keyboard', (t) async {
      shaderEnv();
      await _open(t, [detent], (_) => _field);
      final rest = _height(t);
      await t.tap(find.byType(TextField));
      _showKeyboard(t);
      await t.pumpAndSettle();
      expect(
        t.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(_screen - _keyboard + 0.01),
      );
      expect(_height(t), greaterThanOrEqualTo(rest));
      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpAndSettle();
      expect(_height(t), rest);
    }, variant: ios);
  }

  testWidgets('a content-sized sheet rises above the keyboard', (t) async {
    shaderEnv();
    await _open(
      t,
      const [],
      (_) =>
          const Material(type: MaterialType.transparency, child: TextField()),
    );
    final rest = t.getRect(find.byType(TextField));
    _showKeyboard(t);
    await t.pumpAndSettle();
    expect(
      t.getRect(find.byType(TextField)).bottom,
      lessThanOrEqualTo(_screen - _keyboard),
    );
    t.view.viewInsets = FakeViewPadding.zero;
    await t.pumpAndSettle();
    expect(t.getRect(find.byType(TextField)), rest);
  }, variant: ios);

  testWidgets('content that pads for the keyboard itself is not padded twice', (
    t,
  ) async {
    shaderEnv();
    await _open(
      t,
      const [],
      (_) => Builder(
        builder: (context) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: const SizedBox(height: 100, child: Text('Body')),
        ),
      ),
    );
    final rest = _height(t);
    _showKeyboard(t);
    await t.pumpAndSettle();
    expect(_height(t), rest + _keyboard);
  }, variant: ios);

  testWidgets('dragging a sheet down puts the keyboard away', (t) async {
    shaderEnv();
    await _open(t, const [GlassSheetDetent.large], (_) => _field);
    await t.tap(find.byType(TextField));
    _showKeyboard(t);
    await t.pumpAndSettle();
    final drag = await t.startGesture(const Offset(200, 100));
    await drag.moveBy(const Offset(0, 30));
    await drag.moveBy(const Offset(0, 30));
    await t.pump();
    expect(
      t
          .state<EditableTextState>(find.byType(EditableText))
          .widget
          .focusNode
          .hasFocus,
      isFalse,
    );
    await drag.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('a list under the keyboard scrolls when the sheet cannot grow', (
    t,
  ) async {
    shaderEnv();
    _view(t);
    late ScrollController list;
    await t.pumpWidget(
      _host(
        (context) => showGlassScrollableSheet<void>(
          context: context,
          builder: (_, controller) {
            list = controller;
            return ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 50, child: Text('Row $i')),
              ],
            );
          },
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    _showKeyboard(t);
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -150));
    await t.pumpAndSettle();
    expect(list.offset, greaterThan(0));
  }, variant: ios);
}
