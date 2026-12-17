import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_colors.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/text_selection/text_selection_toolbar_pages.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _host(
  Widget toolbar, {
  TextDirection direction = TextDirection.ltr,
  Brightness brightness = Brightness.light,
  bool reduceMotion = false,
}) => MaterialApp(
  theme: ThemeData(brightness: brightness),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(disableAnimations: reduceMotion, platformBrightness: brightness),
    child: Directionality(textDirection: direction, child: child!),
  ),
  home: Scaffold(body: toolbar),
);

List<ContextMenuButtonItem> _items(List<String> tapped) => [
  ContextMenuButtonItem(
    type: ContextMenuButtonType.cut,
    onPressed: () => tapped.add('cut'),
  ),
  ContextMenuButtonItem(
    type: ContextMenuButtonType.copy,
    onPressed: () => tapped.add('copy'),
  ),
  ContextMenuButtonItem(
    type: ContextMenuButtonType.paste,
    onPressed: () => tapped.add('paste'),
  ),
];

GlassTextSelectionToolbar _toolbar(
  List<ContextMenuButtonItem> items, {
  Offset primary = const Offset(400, 300),
  Offset? secondary,
}) => GlassTextSelectionToolbar(
  anchors: TextSelectionToolbarAnchors(
    primaryAnchor: primary,
    secondaryAnchor: secondary,
  ),
  buttonItems: items,
);

Finder get _capsule => find.byKey(TextSelectionToolbarMetrics.capsuleKey);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  group('textSelectionToolbarPages', () {
    test('no items, no pages', () {
      expect(
        textSelectionToolbarPages(const [], maxWidth: 300, chevronWidth: 36),
        isEmpty,
      );
    });

    test('items that fit share one page', () {
      expect(
        textSelectionToolbarPages(
          const [60, 60, 60],
          maxWidth: 180,
          chevronWidth: 36,
        ),
        [
          [0, 1, 2],
        ],
      );
    });

    test('overflow pages leave room for their chevrons', () {
      final pages = textSelectionToolbarPages(
        const [60, 60, 60, 60, 60],
        maxWidth: 160,
        chevronWidth: 36,
      );
      // First page: 160 - 36 forward = 124, two items. Middle pages: 160
      // - 72 = 88, one item. The last page needs only the back chevron.
      expect(pages, [
        [0, 1],
        [2],
        [3, 4],
      ]);
      expect(pages.expand((p) => p), [0, 1, 2, 3, 4]);
    });

    test('an item wider than the space still gets its own page', () {
      expect(
        textSelectionToolbarPages(
          const [500, 40],
          maxWidth: 200,
          chevronWidth: 36,
        ),
        [
          [0],
          [1],
        ],
      );
    });
  });

  group('glass path', () {
    testWidgets('a glass capsule with the localized labels in order', (
      t,
    ) async {
      shaderEnv();
      final tapped = <String>[];
      await t.pumpWidget(_host(_toolbar(_items(tapped))));
      await t.pumpAndSettle();
      expect(_capsule, findsOneWidget);
      expect(find.byType(LiquidGlass), findsOneWidget);
      final cut = t.getCenter(find.text('Cut')).dx;
      final copy = t.getCenter(find.text('Copy')).dx;
      final paste = t.getCenter(find.text('Paste')).dx;
      expect(cut, lessThan(copy));
      expect(copy, lessThan(paste));
      await t.tap(find.text('Copy'));
      expect(tapped, ['copy']);
    }, variant: ios);

    testWidgets('sits above the selection, centred on it', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(_toolbar(_items([]))));
      await t.pumpAndSettle();
      final rect = t.getRect(_capsule);
      expect(
        rect.bottom,
        closeTo(300 - TextSelectionToolbarMetrics.anchorGap, 0.01),
      );
      expect(rect.center.dx, closeTo(400, 0.01));
      expect(rect.height, TextSelectionToolbarMetrics.height);
    }, variant: ios);

    testWidgets('goes below the selection when there is no room above', (
      t,
    ) async {
      shaderEnv();
      await t.pumpWidget(
        _host(
          _toolbar(
            _items([]),
            primary: const Offset(400, 20),
            secondary: const Offset(400, 60),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getRect(_capsule).top,
        closeTo(60 + TextSelectionToolbarMetrics.anchorGap, 0.01),
      );
    }, variant: ios);

    testWidgets('stays inside the screen near an edge', (t) async {
      shaderEnv();
      await t.pumpWidget(
        _host(_toolbar(_items([]), primary: const Offset(2, 300))),
      );
      await t.pumpAndSettle();
      expect(
        t.getRect(_capsule).left,
        greaterThanOrEqualTo(TextSelectionToolbarMetrics.screenPadding),
      );
    }, variant: ios);

    testWidgets('RTL puts the first item on the right', (t) async {
      shaderEnv();
      await t.pumpWidget(
        _host(_toolbar(_items([])), direction: TextDirection.rtl),
      );
      await t.pumpAndSettle();
      expect(
        t.getCenter(find.text('Cut')).dx,
        greaterThan(t.getCenter(find.text('Paste')).dx),
      );
    }, variant: ios);

    testWidgets('pages with chevrons when the items do not fit', (t) async {
      shaderEnv();
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final items = [
        for (final label in [
          'Replace…',
          'Translate',
          'Search Web',
          'Look Up',
          'Share…',
          'Format',
        ])
          ContextMenuButtonItem(label: label, onPressed: () {}),
      ];
      await t.pumpWidget(
        _host(_toolbar(items, primary: const Offset(160, 300))),
      );
      await t.pumpAndSettle();
      expect(find.text('Format'), findsNothing);
      expect(find.byIcon(CupertinoIcons.chevron_left), findsNothing);
      expect(find.byIcon(CupertinoIcons.chevron_right), findsOneWidget);
      expect(
        t.getRect(_capsule).width,
        lessThanOrEqualTo(320 - 2 * TextSelectionToolbarMetrics.screenPadding),
      );
      while (find.text('Format').evaluate().isEmpty) {
        await t.tap(find.byIcon(CupertinoIcons.chevron_right));
        await t.pumpAndSettle();
        expect(find.byIcon(CupertinoIcons.chevron_left), findsOneWidget);
      }
      expect(find.text('Replace…'), findsNothing);
      expect(find.byIcon(CupertinoIcons.chevron_right), findsNothing);
      await t.tap(find.byIcon(CupertinoIcons.chevron_left));
      await t.pumpAndSettle();
      expect(find.text('Format'), findsNothing);
    }, variant: ios);

    testWidgets('RTL pages forward with the left chevron', (t) async {
      shaderEnv();
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final items = [
        for (final label in ['One item', 'Two items', 'Three items', 'Four'])
          ContextMenuButtonItem(label: label, onPressed: () {}),
      ];
      await t.pumpWidget(
        _host(
          _toolbar(items, primary: const Offset(160, 300)),
          direction: TextDirection.rtl,
        ),
      );
      await t.pumpAndSettle();
      final chevron = find.byIcon(CupertinoIcons.chevron_left);
      expect(chevron, findsOneWidget);
      expect(find.byIcon(CupertinoIcons.chevron_right), findsNothing);
      // The forward chevron ends the row, so in RTL it is on the left.
      expect(t.getCenter(chevron).dx, lessThan(t.getCenter(_capsule).dx));
    }, variant: ios);

    testWidgets('a pressed item is highlighted in the dark menu colour', (
      t,
    ) async {
      shaderEnv();
      await t.pumpWidget(
        _host(_toolbar(_items([])), brightness: Brightness.dark),
      );
      await t.pumpAndSettle();
      final gesture = await t.startGesture(t.getCenter(find.text('Copy')));
      await t.pump();
      final highlight = t.widget<DecoratedBox>(
        find.descendant(
          of: _capsule,
          matching: find.byWidgetPredicate(
            (w) => w is DecoratedBox && w.decoration is ShapeDecoration,
          ),
        ),
      );
      expect(
        (highlight.decoration as ShapeDecoration).color!.toARGB32(),
        GlassColors.menuHighlight.darkColor.toARGB32(),
      );
      await gesture.up();
      await t.pump();
      expect(
        find.descendant(
          of: _capsule,
          matching: find.byWidgetPredicate(
            (w) => w is DecoratedBox && w.decoration is ShapeDecoration,
          ),
        ),
        findsNothing,
      );
    }, variant: ios);

    testWidgets('an own label wins; Live Text is a glyph; blank items hide', (
      t,
    ) async {
      shaderEnv();
      await t.pumpWidget(
        _host(
          _toolbar([
            ContextMenuButtonItem(
              type: ContextMenuButtonType.copy,
              label: 'Copy Link',
              onPressed: () {},
            ),
            ContextMenuButtonItem(
              type: ContextMenuButtonType.liveTextInput,
              onPressed: () {},
            ),
            ContextMenuButtonItem(
              type: ContextMenuButtonType.delete,
              onPressed: () {},
            ),
          ]),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Copy Link'), findsOneWidget);
      expect(find.text('Copy'), findsNothing);
      expect(find.byIcon(CupertinoIcons.viewfinder), findsOneWidget);
      expect(
        find.descendant(of: _capsule, matching: find.byType(Text)),
        findsOneWidget,
      );
    }, variant: ios);

    testWidgets('no items show nothing', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(_toolbar(const [])));
      await t.pumpAndSettle();
      expect(_capsule, findsNothing);
      expect(find.byType(LiquidGlass), findsNothing);
    }, variant: ios);

    testWidgets('fades in from a smaller scale', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(_toolbar(_items([]))));
      final scale = t.widget<ScaleTransition>(
        find
            .ancestor(of: _capsule, matching: find.byType(ScaleTransition))
            .first,
      );
      expect(scale.scale.value, TextSelectionToolbarMetrics.appearScale);
      await t.pumpAndSettle();
      expect(scale.scale.value, 1);
    }, variant: ios);

    testWidgets('Reduce Motion only fades', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(_toolbar(_items([])), reduceMotion: true));
      await t.pumpAndSettle();
      expect(
        find.ancestor(of: _capsule, matching: find.byType(ScaleTransition)),
        findsNothing,
      );
      expect(
        find.ancestor(of: _capsule, matching: find.byType(FadeTransition)),
        findsWidgets,
      );
    }, variant: ios);

    testWidgets('serves as a text field\'s context menu', (t) async {
      shaderEnv();
      await t.pumpWidget(
        _host(
          Center(
            child: TextField(
              contextMenuBuilder: (context, state) =>
                  GlassTextSelectionToolbar.editableText(
                    editableTextState: state,
                  ),
            ),
          ),
        ),
      );
      await t.enterText(find.byType(TextField), 'hello world');
      await t.pump();
      final state = t.state<EditableTextState>(find.byType(EditableText));
      state.selectAll(SelectionChangedCause.toolbar);
      await t.pump();
      state.showToolbar();
      await t.pumpAndSettle();
      expect(_capsule, findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
    }, variant: ios);
  });

  group('Material path', () {
    testWidgets('is the adaptive Material toolbar', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(_toolbar(_items([]))));
      await t.pumpAndSettle();
      expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
      expect(_capsule, findsNothing);
      expect(find.byType(LiquidGlass), findsNothing);
    }, variant: android);

    testWidgets('keeps RTL order and works in dark mode', (t) async {
      shaderEnv();
      final tapped = <String>[];
      await t.pumpWidget(
        _host(
          _toolbar(_items(tapped)),
          direction: TextDirection.rtl,
          brightness: Brightness.dark,
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getCenter(find.text('Cut')).dx,
        greaterThan(t.getCenter(find.text('Paste')).dx),
      );
      await t.tap(find.text('Paste'));
      expect(tapped, ['paste']);
    }, variant: android);
  });

  group('wired into the glass fields', () {
    Future<void> selectAll(WidgetTester t) async {
      await t.enterText(find.byType(EditableText), 'hello world');
      await t.pump();
      final state = t.state<EditableTextState>(find.byType(EditableText));
      state.selectAll(SelectionChangedCause.toolbar);
      await t.pump();
      state.showToolbar();
      await t.pumpAndSettle();
    }

    testWidgets('GlassTextField shows the glass menu by default', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(const Center(child: GlassTextField())));
      await selectAll(t);
      expect(_capsule, findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
    }, variant: ios);

    testWidgets('GlassTextField takes its own menu builder', (t) async {
      shaderEnv();
      await t.pumpWidget(
        _host(
          Center(
            child: GlassTextField(
              contextMenuBuilder: (context, state) =>
                  const SizedBox(key: ValueKey('own menu')),
            ),
          ),
        ),
      );
      await selectAll(t);
      expect(_capsule, findsNothing);
      expect(find.byKey(const ValueKey('own menu')), findsOneWidget);
    }, variant: ios);

    testWidgets('GlassTextEditor shows the glass menu by default', (t) async {
      shaderEnv();
      await t.pumpWidget(
        _host(const Center(child: GlassTextEditor(height: 120))),
      );
      await selectAll(t);
      expect(_capsule, findsOneWidget);
    }, variant: ios);

    testWidgets('GlassSearchField shows the glass menu by default', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(const Center(child: GlassSearchField())));
      await selectAll(t);
      expect(_capsule, findsOneWidget);
    }, variant: ios);

    testWidgets('the Material path keeps the Material menu', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(const Center(child: GlassTextField())));
      await selectAll(t);
      expect(_capsule, findsNothing);
      expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
    }, variant: android);
  });
}
