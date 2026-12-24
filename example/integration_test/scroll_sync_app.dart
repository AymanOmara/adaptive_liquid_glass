// Scroll probe: glass that shares a native view or a shader pass must move
// with the content it scrolls in. The page is CashRoot's filter sheet, where
// batched chips once stayed put and nearby rows blanked while it scrolled.
//
// Each variant scrolls by itself, then rests at every offset it can show.
// A bar code gives the variant, the phase and the offset Flutter drew, so
// tool/native/scroll_sync.py can compare each moving frame of a screen
// recording with the still one at the same offset. `-twin NAME` runs one
// variant; `lag` is wrong on purpose, to show that the check catches it.
import 'dart:async';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass_example/launch.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/rendering.dart' show RenderUiKitView;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Points between the offsets a variant can show.
const step = 8;

/// The bar code's bits: variant, phase (1 moving), offset in [step]s, and a
/// parity bit.
const variantBits = 4, offsetBits = 7;

/// Where a variant's filters sit.
enum Place { page, sheet, bars }

typedef Variant = ({
  String name,
  bool batch,
  GlassRenderMode mode,
  GlassRenderMode bars,
  Place place,
  bool mixed,
});

Variant _v(
  String name, {
  bool batch = false,
  GlassRenderMode mode = GlassRenderMode.auto,
  GlassRenderMode bars = GlassRenderMode.auto,
  Place place = Place.page,
  bool mixed = false,
}) => (
  name: name,
  batch: batch,
  mode: mode,
  bars: bars,
  place: place,
  mixed: mixed,
);

const _shader = GlassRenderMode.shader;

/// In the order of VARIANTS in tool/native/scroll_sync.py.
final variants = <Variant>[
  _v('native'),
  _v('batch', batch: true),
  _v('shader', mode: _shader),
  _v('native-sheet', place: Place.sheet),
  _v('batch-sheet', batch: true, place: Place.sheet),
  _v('shader-sheet', mode: _shader, place: Place.sheet),
  _v('bars', place: Place.bars),
  _v('bars-batch', batch: true, place: Place.bars),
  // Shader bars over native chips, where bars once turned grey.
  _v('bars-shader', bars: _shader, place: Place.bars),
  _v('bars-shader-batch', batch: true, bars: _shader, place: Place.bars),
  _v('lag'),
  // A sheet of native chips over a page with a shader bar.
  _v('sheet-over-bar', bars: _shader, place: Place.sheet),
  // One shader chip among the batched native ones.
  _v('batch-mixed', batch: true, mixed: true),
  // Shader glass throughout, bars included.
  _v('bars-all-shader', mode: _shader, bars: _shader, place: Place.bars),
  // One shader chip among native ones with views of their own.
  _v('mixed', mixed: true),
];

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(platform: TargetPlatform.iOS),
    home: const _Probe(),
  ),
);

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  int _variant = -1;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final only = (await LaunchArgs.read()).twin;
    await Future<void>.delayed(const Duration(seconds: 2));
    for (var i = 0; i < variants.length; i++) {
      if (!mounted) return;
      if (only != null && variants[i].name != only) continue;
      final v = variants[i];
      setState(() => _variant = i);
      if (v.place == Place.sheet) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
        await showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.large],
          builder: (context) => _Filters(
            key: ValueKey(i),
            variant: i,
            onDone: () => Navigator.of(context).pop(),
          ),
        );
        await Future<void>.delayed(const Duration(seconds: 1));
      } else {
        await _pageDone.future;
        _pageDone = Completer<void>();
      }
    }
    setState(() => _variant = variants.length);
    debugPrint('SCROLL_SYNC_DONE');
  }

  Completer<void> _pageDone = Completer<void>();

  @override
  Widget build(BuildContext context) {
    final page = _variant >= 0 && _variant < variants.length
        ? variants[_variant]
        : null;
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      body: SafeArea(
        child: page == null
            ? Center(child: Text(_variant < 0 ? 'Starting' : 'Done'))
            : page.place == Place.sheet
            ? page.bars == _shader
                  ? GlassScaffold(
                      tabBar: _shaderTabBar(),
                      body: const SizedBox.expand(),
                    )
                  : const SizedBox.expand()
            : _Filters(
                key: ValueKey(_variant),
                variant: _variant,
                onDone: _pageDone.complete,
              ),
      ),
    );
  }
}

class _Filters extends StatefulWidget {
  const _Filters({super.key, required this.variant, required this.onDone});

  final int variant;
  final VoidCallback onDone;

  @override
  State<_Filters> createState() => _FiltersState();
}

class _FiltersState extends State<_Filters>
    with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final Ticker _ticker = createTicker(_tick);
  bool _moving = false;
  int _offset = 0;
  int _held = 0;

  /// Frames each offset rests for.
  static const _rest = 10;

  /// Frames of scrolling, and steps per frame (a fling's 40 pt).
  static const _frames = 200, _speed = 5;
  int _frame = 0;
  final _moved = Stopwatch();

  int get _steps => _scroll.position.maxScrollExtent ~/ step;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Scrolls once every native view shows its glass.
  Future<void> _start() async {
    for (var tries = 0; tries < 60; tries++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      if (await _ready()) break;
    }
    // A sheet's own entrance, and the views' first real frames.
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    _moving = true;
    _moved.start();
    _ticker.start();
  }

  Future<bool> _ready() async {
    final ids = <int>[];
    var created = true;
    void visit(Element e) {
      if (e.widget is UiKitView) {
        final render = e.findRenderObject();
        if (render is RenderUiKitView) {
          ids.add(render.viewController.id);
        } else {
          created = false;
        }
        return;
      }
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement!.visitChildren(visit);
    if (!created) return false;
    for (final id in ids) {
      try {
        final state = await MethodChannel(
          'adaptive_liquid_glass/native_glass_$id',
        ).invokeMapMethod<Object?, Object?>('debugState');
        if (state?['visible'] != true) return false;
      } on MissingPluginException {
        // Another kind of view (the system tab bar).
      }
    }
    return true;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _tick(Duration _) {
    final steps = _steps;
    if (_moving) {
      if (_frame < _frames) {
        // To the end and back.
        final at = _frame++ * _speed % (2 * steps);
        return _show(at <= steps ? at : 2 * steps - at);
      }
      final s = _moved.elapsedMilliseconds / 1000;
      debugPrint(
        'SCROLL_SYNC ${_v.name}: ${(_frames / s).toStringAsFixed(1)} frames/s',
      );
      _moving = false;
      _offset = -1;
      _held = _rest;
    }
    if (++_held < _rest) return;
    _held = 0;
    if (_offset == steps) {
      _ticker.stop();
      return widget.onDone();
    }
    _show(_offset + 1);
  }

  void _show(int offset) {
    _scroll.jumpTo(offset * step.toDouble());
    setState(() {
      _lag = _v.name == 'lag' && _moving ? (offset - _offset) * step : 0;
      _offset = offset;
    });
  }

  /// How far the `lag` variant's chips trail, as views a frame late would.
  int _lag = 0;

  Variant get _v => variants[widget.variant];

  Widget _chips(int count, String name) {
    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < count; i++)
          GlassChip(
            label: '$name $i',
            selected: i % 3 == 0,
            mode: _v.mixed && i == 4 ? _shader : _v.mode,
            onSelected: (_) {},
          ),
      ],
    );
    return Transform.translate(
      offset: Offset(0, _lag.toDouble()),
      child: _v.batch ? GlassBatch(child: chips) : chips,
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 10),
    child: Text(text, style: const TextStyle(fontSize: 17)),
  );

  Widget _field(String text) => Container(
    height: 48,
    alignment: AlignmentDirectional.centerStart,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: const Color(0xFFFFE9C7),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 24,
        child: _BarCode(
          variant: widget.variant,
          moving: _moving,
          offset: _offset,
        ),
      ),
      Expanded(child: _v.place == Place.bars ? _bars() : _body()),
    ],
  );

  Widget _bars() => MediaQuery.removePadding(
    context: context,
    removeTop: true,
    child: GlassScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Filters'),
        mode: _v.bars,
        actions: [
          GlassButton.icon(
            icon: CupertinoIcons.search,
            semanticLabel: 'Search',
            onPressed: () {},
          ),
        ],
      ),
      tabBar: _v.bars == _shader
          ? _shaderTabBar()
          : GlassTabBar(
              mode: _v.bars,
              selectedIndex: 0,
              onSelected: (_) {},
              items: _tabs,
            ),
      body: Builder(builder: (context) => _body(MediaQuery.paddingOf(context))),
    ),
  );

  Widget _body([EdgeInsets insets = EdgeInsets.zero]) => SingleChildScrollView(
    controller: _scroll,
    physics: const ClampingScrollPhysics(),
    padding: insets + const EdgeInsets.symmetric(horizontal: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('Label'),
        _chips(16, 'Label'),
        _title('Date'),
        _field('1 Dec 2026 to 23 Dec 2026'),
        _title('Group by'),
        _chips(5, 'Group'),
        _title('Budget'),
        _chips(14, 'Budget'),
        _title('Amount'),
        _field('From'),
        const SizedBox(height: 8),
        _field('To'),
        _title('Account'),
        _chips(12, 'Account'),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: GlassButton(
                mode: _v.mode,
                onPressed: () {},
                child: const Text('Clear All'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassButton(
                style: GlassButtonStyle.glassProminent,
                mode: _v.mode,
                onPressed: () {},
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
      ],
    ),
  );
}

const _tabs = [
  GlassTabBarItem(icon: CupertinoIcons.house, label: 'Home'),
  GlassTabBarItem(icon: CupertinoIcons.money_dollar, label: 'Money'),
  GlassTabBarItem(icon: CupertinoIcons.chart_bar, label: 'Reports'),
];

/// A bar as CashRoot's: not a stock bar, so its glass is a shader's.
GlassTabBar _shaderTabBar() => GlassTabBar(
  labelMaxTextScale: 1,
  selectedIndex: 0,
  onSelected: (_) {},
  items: _tabs,
);

/// Black (1) and white (0) cells across the width, between two black ones.
class _BarCode extends StatelessWidget {
  const _BarCode({
    required this.variant,
    required this.moving,
    required this.offset,
  });

  final int variant;
  final bool moving;
  final int offset;

  @override
  Widget build(BuildContext context) {
    final bits = [
      for (var i = variantBits - 1; i >= 0; i--) variant >> i & 1,
      moving ? 1 : 0,
      for (var i = offsetBits - 1; i >= 0; i--) offset >> i & 1,
    ];
    final parity = bits.fold(0, (a, b) => a ^ b);
    return Row(
      children: [
        for (final bit in [1, 0, ...bits, parity, 0, 1])
          Expanded(
            child: ColoredBox(
              color: bit == 1
                  ? const Color(0xFF000000)
                  : const Color(0xFFFFFFFF),
              child: const SizedBox.expand(),
            ),
          ),
      ],
    );
  }
}
