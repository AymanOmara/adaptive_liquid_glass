import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/group/glass_member.dart';
import 'package:adaptive_liquid_glass/src/navigation/nav_bar_content.dart';
import 'package:adaptive_liquid_glass/src/navigation/nav_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget page({
  Widget? title = const Text('Inbox'),
  List<Widget> actions = const [],
  TextDirection dir = TextDirection.ltr,
}) => MaterialApp(
  builder: (c, child) => Directionality(textDirection: dir, child: child!),
  home: Scaffold(
    extendBodyBehindAppBar: true,
    appBar: GlassNavigationBar(title: title, actions: actions),
    body: ListView(
      children: [
        for (var i = 0; i < 50; i++)
          SizedBox(height: 44, child: Text('Row $i')),
      ],
    ),
  ),
);

List<Widget> twoActions() => [
  GlassButton.icon(
    onPressed: () {},
    icon: CupertinoIcons.pencil,
    semanticLabel: 'Edit',
  ),
  GlassButton.icon(
    onPressed: () {},
    icon: CupertinoIcons.ellipsis,
    semanticLabel: 'More',
  ),
];

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('preferred height is the measured bar', (t) async {
    shaderEnv();
    expect(
      const GlassNavigationBar().preferredSize.height,
      NavBarMetrics.barHeight,
    );
  }, variant: ios);

  testWidgets('buttons sit in the top 44 pt of the bar, as SwiftUI', (t) async {
    shaderEnv();
    await t.pumpWidget(page(actions: twoActions()));
    final bar = t.getTopLeft(find.byType(NavBarContent)).dy;
    final button = t.getRect(find.byType(GlassButton).last);
    expect(button.top - bar, moreOrLessEquals(0, epsilon: 0.01));
    expect(button.height, NavBarMetrics.itemHeight);
    expect(
      t.getCenter(find.text('Inbox')).dy - bar,
      moreOrLessEquals(NavBarMetrics.itemHeight / 2, epsilon: 0.5),
    );
  }, variant: ios);

  testWidgets('title is a centred header, 17 semibold', (t) async {
    shaderEnv();
    final s = t.ensureSemantics();
    await t.pumpWidget(page());
    final title = find.text('Inbox');
    expect(t.getCenter(title).dx, moreOrLessEquals(400, epsilon: 1));
    final style = DefaultTextStyle.of(t.element(title)).style;
    expect(style.fontSize, NavBarMetrics.titleFontSize);
    expect(style.fontWeight, FontWeight.w600);
    expect(
      t.getSemantics(title),
      matchesSemantics(label: 'Inbox', isHeader: true),
    );
    s.dispose();
  }, variant: ios);

  testWidgets('actions: 44-pt cells merged into one union at the end', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(page(actions: twoActions()));
    final members = t
        .widgetList<GlassMember>(find.byType(GlassMember))
        .toList();
    expect(members, hasLength(2));
    expect(members.map((m) => m.unionId).toSet(), hasLength(1));
    expect(members.first.unionId, isNotNull);
    final buttons = find.byType(GlassButton);
    final last = t.getRect(buttons.last);
    expect(last.height, NavBarMetrics.item.iconOnlyHeight);
    expect(
      last.width,
      NavBarMetrics.item.iconOnlyHeight + NavBarMetrics.item.iconOnlyExtraWidth,
    );
    expect(800 - last.right, moreOrLessEquals(NavBarMetrics.edgeInset));
  }, variant: ios);

  testWidgets('a lone trailing icon button is a 44-pt circle, as SwiftUI', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(page(actions: [twoActions().last]));
    final r = t.getRect(find.byType(GlassButton));
    expect(r.size, const Size(44, 44));
    expect(800 - r.right, moreOrLessEquals(NavBarMetrics.edgeInset));
  }, variant: ios);

  testWidgets('a GlassToolbarSpacer splits the actions into separate pills', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      page(
        actions: [
          ...twoActions(),
          const GlassToolbarSpacer(),
          GlassButton.icon(
            onPressed: () {},
            icon: CupertinoIcons.share,
            semanticLabel: 'Share',
          ),
        ],
      ),
    );
    final members = t
        .widgetList<GlassMember>(find.byType(GlassMember))
        .toList();
    expect(members, hasLength(3));
    expect(members[0].unionId, members[1].unionId);
    expect(members[2].unionId, isNot(members[0].unionId));
    final buttons = find.byType(GlassButton);
    final more = t.getRect(buttons.at(1));
    final share = t.getRect(buttons.at(2));
    // The group keeps its 51.5-pt cells; the lone share pill is a circle.
    expect(
      more.width,
      NavBarMetrics.item.iconOnlyHeight + NavBarMetrics.item.iconOnlyExtraWidth,
    );
    expect(share.size, const Size(44, 44));
    expect(share.left - more.right, moreOrLessEquals(NavBarMetrics.groupGap));
    expect(800 - share.right, moreOrLessEquals(NavBarMetrics.edgeInset));
  }, variant: ios);

  testWidgets('a GlassBarItem with no shared background stands apart bare', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      page(
        actions: [
          ...twoActions(),
          GlassBarItem(
            sharedBackground: false,
            child: GlassButton.icon(
              onPressed: () {},
              icon: CupertinoIcons.person_crop_circle_fill,
              style: GlassButtonStyle.plain,
              semanticLabel: 'Profile',
            ),
          ),
        ],
      ),
    );
    // Only the pair draws glass; the bare item draws none.
    final members = t
        .widgetList<GlassMember>(find.byType(GlassMember))
        .toList();
    expect(members, hasLength(2));
    final cell = t.getRect(
      find
          .ancestor(
            of: find.byType(GlassBarItem),
            matching: find.byType(SizedBox),
          )
          .first,
    );
    // SwiftUI's bare cell is 46 pt: in `-controls navbarpills` its avatar is
    // centred 39 pt from the screen edge and the pill before it ends at 74.
    expect(cell.size, const Size(46, NavBarMetrics.itemHeight));
    expect(800 - cell.right, moreOrLessEquals(NavBarMetrics.edgeInset));
    final more = t.getRect(find.byType(GlassButton).at(1));
    expect(cell.left - more.right, moreOrLessEquals(NavBarMetrics.groupGap));
  }, variant: ios);

  testWidgets('pills on the Material path: spacers draw nothing', (t) async {
    GlassPlatform.instance.debugReset();
    await t.pumpWidget(
      page(
        actions: [
          ...twoActions(),
          const GlassToolbarSpacer(),
          const GlassBarItem(sharedBackground: false, child: Text('Me')),
        ],
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.text('Me'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a lone leading icon button is a 44-pt circle, as SwiftUI', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: GlassNavigationBar(
            title: const Text('Inbox'),
            leading: GlassButton.icon(
              onPressed: () {},
              icon: CupertinoIcons.sidebar_left,
            ),
          ),
        ),
      ),
    );
    final r = t.getRect(find.byType(GlassButton));
    expect(r.size, const Size(44, 44));
    expect(r.left, moreOrLessEquals(NavBarMetrics.edgeInset));
  }, variant: ios);

  testWidgets('RTL: actions at the left edge', (t) async {
    shaderEnv();
    await t.pumpWidget(page(actions: twoActions(), dir: TextDirection.rtl));
    expect(
      t.getRect(find.byType(GlassButton).last).left,
      moreOrLessEquals(NavBarMetrics.edgeInset),
    );
  }, variant: ios);

  testWidgets('a long title truncates instead of overflowing', (t) async {
    shaderEnv();
    for (final dir in TextDirection.values) {
      await t.pumpWidget(
        page(
          title: const Text(
            'A very long title that cannot possibly fit in the bar at all, '
            'not even close, on any phone that exists today',
          ),
          actions: twoActions(),
          dir: dir,
        ),
      );
      expect(t.takeException(), isNull);
    }
  }, variant: ios);

  testWidgets('scroll edge shows only once content is under the bar', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(page());
    GlassScrollEdge edge() =>
        t.widget<GlassScrollEdge>(find.byType(GlassScrollEdge));
    expect(edge().visible, isFalse);
    await t.drag(find.byType(ListView), const Offset(0, -200));
    await t.pumpAndSettle();
    expect(edge().visible, isTrue);
    expect(edge().blurred, isTrue);
  }, variant: ios);

  testWidgets('no back button on the root route', (t) async {
    shaderEnv();
    await t.pumpWidget(page());
    expect(find.byType(GlassBackButton), findsNothing);
  }, variant: ios);

  testWidgets('a pushed route gets a 44-pt back button that pops', (t) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(
                  appBar: GlassNavigationBar(title: Text('Detail')),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.byType(GlassBackButton), findsOneWidget);
    expect(t.getSize(find.byType(GlassBackButton)), const Size(44, 44));
    expect(
      t.getRect(find.byType(GlassBackButton)).left,
      moreOrLessEquals(NavBarMetrics.edgeInset),
    );
    await t.tap(find.byType(GlassBackButton));
    await t.pumpAndSettle();
    expect(find.text('Detail'), findsNothing);
  }, variant: ios);

  for (final (major, blurred) in [(26, false), (18, true)]) {
    testWidgets('scroll edge blur on iOS $major: $blurred', (t) async {
      GlassPlatform.instance.debugEnvironment = GlassEnvironment(
        platform: TargetPlatform.iOS,
        iosMajorVersion: major,
        reduceTransparency: false,
        shaderSupported: true,
      );
      // Native glass under the bar cannot be blurred in place by Flutter.
      await t.pumpWidget(
        plainHost(const GlassScrollEdge(visible: true, height: 100)),
      );
      expect(
        find.byType(BackdropFilter),
        blurred ? findsOneWidget : findsNothing,
      );
    }, variant: ios);
  }
}
