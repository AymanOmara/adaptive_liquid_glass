import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoColors, CupertinoIcons;
import 'package:material_ui/material_ui.dart';

/// Twins of `InspectorReference`, `SafeAreaBarReference` and
/// `PageStyleReference` (`ios/Runner/NewComponentScenes.swift`). Null when
/// [scene] is not one of them.
Widget? inspectorSafeAreaPageTwin(String scene) => switch (scene) {
  'inspector' || 'inspectordark' => const InspectorDemo(openOnStart: true),
  'inspectortoggle' => const InspectorDemo(autoToggle: true),
  'safeareabar' || 'safeareabardark' => const SafeAreaBarDemo(striped: true),
  'pagestyle' || 'pagestylebackground' => const PageViewDemo(),
  'pagestyleplain' => const PageViewDemo(plain: true),
  _ => null,
};

/// Buttons that open the three demos; for the components page.
class InspectorSafeAreaPageLinks extends StatelessWidget {
  /// The three links.
  const InspectorSafeAreaPageLinks({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: [
      GlassButton(
        onPressed: () => _open(context, const InspectorDemo()),
        child: const Text('Inspector'),
      ),
      GlassButton(
        onPressed: () => _open(context, const SafeAreaBarDemo()),
        child: const Text('Safe-area bar'),
      ),
      GlassButton(
        onPressed: () => _open(context, const BottomActionBarDemo()),
        child: const Text('Bottom action bar'),
      ),
      GlassButton(
        onPressed: () => _open(context, const PageViewDemo()),
        child: const Text('Page view'),
      ),
    ],
  );
}

/// A checkout list with a total and a "Checkout" action pinned to the
/// bottom.
class BottomActionBarDemo extends StatelessWidget {
  /// The demo.
  const BottomActionBarDemo({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: GlassBottomActionBar(
      // Two lines: the actions need the width at large text sizes.
      leading: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total'),
          Text(
            '\$42.00',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ],
      ),
      actions: [
        GlassButton(
          style: GlassButtonStyle.glassProminent,
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Checkout'),
        ),
      ],
      child: ListView.builder(
        itemCount: 30,
        itemBuilder: (_, i) => ListTile(
          title: Text('Item ${i + 1}'),
          trailing: const Text('\$1.40'),
        ),
      ),
    ),
  );
}

/// A notes list with an inspector: a sheet on a phone, a trailing column
/// on a tablet.
class InspectorDemo extends StatefulWidget {
  /// The demo.
  const InspectorDemo({
    super.key,
    this.openOnStart = false,
    this.autoToggle = false,
  });

  /// Opens the inspector half a second in, as the reference does.
  final bool openOnStart;

  /// Toggles it every 2.5 s, as the toggle reference does.
  final bool autoToggle;

  @override
  State<InspectorDemo> createState() => _InspectorDemoState();
}

class _InspectorDemoState extends State<InspectorDemo> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    if (widget.openOnStart || widget.autoToggle) {
      Future<void>.delayed(const Duration(milliseconds: 500), _tick);
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _shown = widget.autoToggle ? !_shown : true);
    if (widget.autoToggle) {
      Future<void>.delayed(const Duration(milliseconds: 2500), _tick);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notes'),
      actions: [
        IconButton(
          onPressed: () => setState(() => _shown = !_shown),
          icon: const Icon(CupertinoIcons.info_circle),
        ),
      ],
    ),
    body: GlassInspector(
      isPresented: _shown,
      onPresentedChanged: (v) => setState(() => _shown = v),
      inspector: (_) => ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: const [
          GlassListSection(
            header: Text('Text'),
            children: [
              GlassListTile(title: Text('Font'), trailing: Text('SF Pro')),
              GlassListTile(title: Text('Size'), trailing: Text('17 pt')),
            ],
          ),
        ],
      ),
      child: ListView.builder(
        itemCount: 30,
        itemBuilder: (_, i) => ListTile(title: Text('Note ${i + 1}')),
      ),
    ),
  );
}

/// 40 rows under a bar at the top and one at the bottom.
class SafeAreaBarDemo extends StatelessWidget {
  /// The demo.
  const SafeAreaBarDemo({super.key, this.striped = false});

  /// Alternating orange and blue rows, matching the SwiftUI reference scene
  /// for accuracy checks. The showcase uses a plain list.
  final bool striped;

  @override
  Widget build(BuildContext context) => Material(
    color: striped
        ? CupertinoColors.white
        : Theme.of(context).scaffoldBackgroundColor,
    child: GlassSafeAreaBar(
      edge: GlassSafeAreaEdge.bottom,
      bar: Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        // Wraps, so large text moves a button to a second line.
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            children: [
              GlassButton(onPressed: () {}, child: const Text('3 drafts')),
              GlassButton(onPressed: () {}, child: const Text('Compose')),
            ],
          ),
        ),
      ),
      child: GlassSafeAreaBar(
        edge: GlassSafeAreaEdge.top,
        bar: GlassButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Filter'),
        ),
        child: striped
            ? ListView.builder(
                itemCount: 40,
                itemBuilder: (_, i) => Container(
                  height: 60,
                  color: i.isEven ? Colors.orange : Colors.blue,
                ),
              )
            : ListView.separated(
                itemCount: 40,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, indent: 16),
                itemBuilder: (_, i) => ListTile(
                  title: Text('Draft ${i + 1}'),
                  subtitle: const Text('Edited today'),
                ),
              ),
      ),
    ),
  );
}

/// Three coloured pages over glass page dots.
class PageViewDemo extends StatelessWidget {
  /// The demo.
  const PageViewDemo({super.key, this.plain = false});

  /// Calm onboarding-style pages instead of solid colours.
  final bool plain;

  static Widget _calmPage(IconData icon, String title, String body) => Material(
    color: const Color(0xFFF2F2F7),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            Icon(icon, size: 64, color: CupertinoColors.systemBlue),
            Text(
              title,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: CupertinoColors.black,
              ),
            ),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                color: CupertinoColors.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoColors.white,
    child: GlassPageView(
      children: plain
          ? [
              _calmPage(
                CupertinoIcons.sparkles,
                'Welcome',
                'Swipe through the pages; the dots below are glass.',
              ),
              _calmPage(
                CupertinoIcons.square_stack_3d_up,
                'Organise',
                'Keep everything in one place.',
              ),
              _calmPage(
                CupertinoIcons.checkmark_seal,
                'All set',
                'You are ready to go.',
              ),
            ]
          : const [
              ColoredBox(
                color: Colors.orange,
                child: Center(child: Text('One')),
              ),
              ColoredBox(
                color: Colors.teal,
                child: Center(child: Text('Two')),
              ),
              ColoredBox(
                color: Colors.indigo,
                child: Center(child: Text('Three')),
              ),
            ],
    ),
  );
}
