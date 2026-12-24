/// Runs random steps over a page of the package's components and checks
/// after each one that nothing broke.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/color_picker/saved_colors.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/group/glass_group_scope.dart';
import 'package:adaptive_liquid_glass/src/native/native_glass_layer.dart';
import 'package:adaptive_liquid_glass/src/native/shader_glass_keep_out.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/shader/shader_glass_budget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'stress_zoo.dart';

/// One step: what to do ([op]), which target or option ([r]), where
/// ([x], [y], fractions) and how long to pump after it ([p]).
///
/// Steps hold no references, so any subset of a list still runs: that is
/// what lets a failure be shrunk.
class S {
  /// Creates a step.
  const S(this.op, [this.r = 0, this.x = .5, this.y = .5, this.p = 0]);

  /// The operation, a key of the switch in [StressRun].
  final String op;

  /// Picks the target or option.
  final int r;

  /// Horizontal fraction.
  final double x;

  /// Vertical fraction.
  final double y;

  /// How long to pump afterwards, an index into the pump table.
  final int p;

  @override
  String toString() => "S('$op', $r, $x, $y, $p),";
}

const _weights = {
  'add': 5,
  'remove': 1,
  'reorder': 1,
  'mutate': 9,
  'shell': 1,
  'tap': 22,
  'longPress': 4,
  'drag': 8,
  'fling': 4,
  'scroll': 2,
  'down': 2,
  'move': 3,
  'up': 3,
  'cancel': 1,
  'type': 4,
  'key': 7,
  'open': 7,
  'push': 3,
  'pop': 4,
  'back': 2,
  'path': 2,
  'brightness': 1,
  'textScale': 1,
  'direction': 1,
  'size': 2,
  'insets': 1,
  'keyboard': 2,
  'reduceMotion': 1,
  'contrast': 1,
  'lifecycle': 1,
  'idle': 3,
};

/// Loads Roboto from the Flutter SDK under every family the widgets ask
/// for. The test font's glyphs are all one em wide, about twice a real
/// letter, so with it text overflows where it never does on a device.
Future<void> loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final folder = '$root/bin/cache/artifacts/material_fonts';
  if (root == null || !Directory(folder).existsSync()) return;
  for (final family in const [
    'Roboto',
    '.AppleSystemUIFont',
    'CupertinoSystemText',
    'CupertinoSystemDisplay',
  ]) {
    final loader = FontLoader(family);
    for (final weight in const ['Regular', 'Medium', 'Bold']) {
      final bytes = File('$folder/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// The steps of [seed].
List<S> stepsFor(int seed, int count) {
  final random = math.Random(seed);
  final bag = [
    for (final e in _weights.entries)
      for (var i = 0; i < e.value; i++) e.key,
  ];
  double fraction() => (random.nextInt(19) + 1) / 20;
  S step(String op, [int? pump]) => S(
    op,
    random.nextInt(10000),
    fraction(),
    fraction(),
    pump ?? const [0, 0, 1, 1, 2, 2, 3, 3, 4, 5][random.nextInt(10)],
  );
  return [
    step('shell', 0),
    step('path', 0),
    step('size', 0),
    for (var i = 0; i < 4; i++) step('add', 0),
    for (var i = 0; i < count; i++) step(bag[random.nextInt(bag.length)]),
  ];
}

/// The platform [seed] runs on; it never changes during a run.
TargetPlatform platformFor(int seed) =>
    seed % 3 == 2 ? TargetPlatform.android : TargetPlatform.iOS;

/// Something a run found.
class StressFailure {
  /// Creates a failure.
  StressFailure(this.signature, this.detail, this.at);

  /// The same for the same bug: the message without numbers and the
  /// package frame or widget it came from.
  final String signature;

  /// The full report.
  final String detail;

  /// The index of the step it happened at.
  final int at;
}

String _signature(String message, String detail) {
  final line = message
      .split('\n')
      .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '')
      .trim()
      .replaceAll(RegExp(r'#[0-9a-f]{5}'), '')
      .replaceAll(RegExp(r'\d+(\.\d+)?'), 'N');
  final frame = RegExp(r'package:adaptive_liquid_glass/(src/[^\s)]+)')
      .firstMatch(detail)
      ?.group(1);
  final widget = RegExp(
    r'relevant error-causing widget was:\s+(\w+)[^\n]*?/(\w+\.dart:\d+)',
  ).firstMatch(detail);
  // A failure without a frame of the package: where Flutter threw it.
  final thrown = RegExp(r'^#\d+\s+([\w.]+)', multiLine: true)
      .allMatches(detail)
      .map((m) => m.group(1)!)
      .where((f) => !f.startsWith('_AssertionError'))
      .firstOrNull;
  return [
    if (line.length > 140) line.substring(0, 140) else line,
    if (frame != null) 'at $frame' else if (thrown != null) 'at $thrown',
    if (widget != null) 'in ${widget.group(1)} ${widget.group(2)}',
  ].join(' | ');
}

class _World extends ChangeNotifier {
  int nextId = 0;
  Brightness brightness = Brightness.light;
  TextDirection direction = TextDirection.ltr;
  LiquidGlassThemeData theme = const LiquidGlassThemeData();
  final List<(int, int, List<Part>)> pages = [(0, 0, [])];

  void change(VoidCallback f) {
    f();
    notifyListeners();
  }
}

/// A run of steps.
class StressRun {
  /// Creates a run.
  StressRun(this.t, this.platform, {this.ignore});

  /// The tester.
  final WidgetTester t;

  /// The platform to run as.
  final TargetPlatform platform;

  /// Failures to pass over (known ones).
  final bool Function(String signature, String detail)? ignore;

  /// Signatures passed over by [ignore].
  final Set<String> ignored = {};

  late _World _world;
  late GlobalKey<NavigatorState> _navigator;
  final List<TestGesture> _held = [];
  final Map<Timer, StackTrace> _timers = {};
  final List<(String, String)> _errors = [];
  final ValueNotifier<Object?> _program = ValueNotifier(Object());

  /// Runs [steps]; null when nothing broke.
  Future<StressFailure?> run(List<S> steps) async {
    final done = Completer<StressFailure?>();
    final onError = FlutterError.onError;
    FlutterError.onError = (d) {
      final detail = d.toString();
      _errors.add((d.exceptionAsString(), '$detail\n${d.stack ?? ''}'));
    };
    // Its own zone sees every timer the widgets start, with the stack that
    // started it, and errors nobody awaits.
    runZonedGuarded(
      () async {
        try {
          done.complete(await _run(steps));
        } catch (e, s) {
          done.complete(StressFailure(_signature('$e', '$s'), '$e\n$s', -1));
        }
      },
      (e, s) => _errors.add(('$e', '$e\n$s')),
      zoneSpecification: ZoneSpecification(
        createTimer: (self, parent, zone, duration, f) {
          late final Timer timer;
          timer = parent.createTimer(zone, duration, () {
            _timers.remove(timer);
            f();
          });
          _timers[timer] = StackTrace.current;
          return timer;
        },
      ),
    );
    final result = await done.future;
    FlutterError.onError = onError;
    return result;
  }

  void _setUp() {
    _world = _World();
    _navigator = GlobalKey();
    _held.clear();
    _timers.clear();
    _errors.clear();
    debugDefaultTargetPlatformOverride = platform;
    GlassProgram.instance.debugReset(skipLoad: true);
    GlassProgram.debugMemberProgram = _program;
    SavedColors.debugOverrideStorage(null);
    NativeGlassLayer.debugWarned = true;
    ShaderGlassBudget.debugWarned = true;
    _path(0);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(402, 874);
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
      call,
    ) async {
      if (call.method != 'create') return null;
      return (call.arguments as Map<Object?, Object?>)['id'];
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return switch (call.method) {
        'Clipboard.getData' => {'text': 'pasted'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      };
    });
    messenger.allMessagesHandler = (channel, handler, message) {
      if (handler != null) return handler(message);
      if (!channel.startsWith('adaptive_liquid_glass')) return null;
      return Future.value(
        const StandardMethodCodec().encodeSuccessEnvelope(null),
      );
    };
  }

  /// Puts back every global a run changes. Call at the end of the test.
  void reset() {
    debugDefaultTargetPlatformOverride = null;
    GlassProgram.debugMemberProgram = null;
    GlassPlatform.instance.debugReset();
    SavedColors.debugReset();
    final messenger = t.binding.defaultBinaryMessenger;
    messenger
      ..allMessagesHandler = null
      ..setMockMethodCallHandler(SystemChannels.platform_views, null)
      ..setMockMethodCallHandler(SystemChannels.platform, null);
    t.view.reset();
    t.platformDispatcher.clearAllTestValues();
  }

  Future<StressFailure?> _run(List<S> steps) async {
    _setUp();
    final semantics = t.ensureSemantics();
    StressFailure? failure;
    await t.pumpWidget(_host());
    failure = _check(-1);
    for (var i = 0; i < steps.length && failure == null; i++) {
      await _step(steps[i]);
      await _pump(steps[i].p);
      failure = _check(i);
    }
    final disposed = await _dispose(steps.length);
    semantics.dispose();
    reset();
    return failure ?? disposed;
  }

  Widget _host() => ListenableBuilder(
    key: UniqueKey(),
    listenable: _world,
    builder: (context, _) => MaterialApp(
      navigatorKey: _navigator,
      theme: ThemeData(brightness: _world.brightness, fontFamily: 'Roboto'),
      builder: (context, child) => Directionality(
        textDirection: _world.direction,
        child: LiquidGlassTheme(data: _world.theme, child: child!),
      ),
      home: _page(0),
    ),
  );

  Widget _page(int i) => ListenableBuilder(
    listenable: _world,
    builder: (context, _) {
      final (shell, option, parts) = _world.pages[i];
      return StressPage(
        shell: shell,
        option: option,
        parts: parts,
        set: _world.change,
      );
    },
  );

  Future<void> _pump(int p) async {
    final (count, ms) = const [
      (1, 0),
      (1, 16),
      (3, 50),
      (4, 100),
      (10, 100),
      (15, 200),
    ][p];
    for (var i = 0; i < count; i++) {
      await t.pump(Duration(milliseconds: ms));
    }
  }

  StressFailure? _failureFromErrors(int at) {
    final exception = t.takeException();
    if (exception != null) _errors.add(('$exception', '$exception'));
    StressFailure? found;
    for (final (message, detail) in _errors) {
      final signature = _signature(message, detail);
      if (ignore?.call(signature, detail) ?? false) {
        ignored.add(signature);
        continue;
      }
      found ??= StressFailure(signature, detail, at);
    }
    _errors.clear();
    return found;
  }

  StressFailure? _check(int at) {
    try {
      final root =
          t.binding.renderViews.first.owner?.semanticsOwner?.rootSemanticsNode;
      void visit(SemanticsNode node) {
        node.getSemanticsData();
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      if (root != null) visit(root);
      for (final e in t.allElements) {
        final w = e.widget;
        if (w is! GlassGroupScope) continue;
        for (final entry in w.registry.entries) {
          if (entry.box?.attached ?? true) continue;
          _errors.add((
            'A GlassRegistry keeps an entry whose box is detached',
            '${entry.box}',
          ));
        }
      }
    } catch (e, s) {
      _errors.add(('$e', '$e\n$s'));
    }
    return _failureFromErrors(at);
  }

  Future<StressFailure?> _dispose(int at) async {
    await t.pumpWidget(const SizedBox());
    for (final g in _held) {
      await g.cancel();
    }
    _held.clear();
    for (final e in Map.of(_timers).entries) {
      final stack = '${e.value}';
      // Only timers a package frame started: Flutter's own gesture
      // recognizers also leave some.
      if (e.key.isActive && stack.contains('adaptive_liquid_glass/src')) {
        _errors.add(('A timer is still pending after disposal', stack));
      }
    }
    await t.pump();
    await t.pump();
    void expectNone(String what, int count) {
      if (count != 0) _errors.add(('$what left after disposal', '$count'));
    }

    expectNone('Tickers', t.binding.transientCallbackCount);
    expectNone('Native glass views', NativeGlassLayer.debugLiveCount);
    expectNone(
      'ShaderGlassKeepOut entries',
      ShaderGlassKeepOut.instance.entries.length,
    );
    expectNone(
      'ShaderGlassBudget tickets',
      ShaderGlassBudget.of(t.element(find.byType(SizedBox))).debugTicketCount,
    );
    await t.pump(const Duration(minutes: 1));
    return _failureFromErrors(at);
  }

  void _path(int r) {
    final ios = platform == TargetPlatform.iOS;
    // native, shader, degraded, opaque, material, native opted out.
    final path = ios ? r % 6 : const [4, 1, 2, 3][r % 4];
    GlassPlatform.instance.debugEnvironment = GlassEnvironment(
      platform: platform,
      iosMajorVersion: ios ? (path == 0 || path == 5 ? 26 : 18) : null,
      reduceTransparency: path == 3,
      shaderSupported: path != 2,
    );
    _world.change(
      () => _world.theme = LiquidGlassThemeData(
        defaultMode: switch (path) {
          4 => ios ? GlassRenderMode.material : GlassRenderMode.auto,
          5 => GlassRenderMode.shader,
          _ => GlassRenderMode.auto,
        },
        supportLiquidGlassOnAndroid: path != 4,
        batchImplicitGroups: r % 4 == 3,
      ),
    );
  }

  /// A point in a widget that takes touches and is not covered.
  Offset _target(S s) {
    final screen = Offset.zero & t.view.physicalSize;
    final boxes = [
      for (final e in t.allElements)
        if (e.widget case RawGestureDetector() || EditableText() || Listener())
          if (e.renderObject case final RenderBox box
              when box.attached && box.hasSize && !box.size.isEmpty)
            box,
    ];
    for (var i = 0; i < math.min(boxes.length, 40); i++) {
      final box = boxes[(s.r + i * 7) % boxes.length];
      final at = box.localToGlobal(
        Offset(box.size.width * s.x, box.size.height * s.y),
      );
      if (!at.isFinite || !screen.contains(at)) continue;
      final hit = HitTestResult();
      t.binding.hitTestInView(hit, at, t.view.viewId);
      if (hit.path.any((h) => h.target == box)) return at;
    }
    return Offset(screen.width * s.x, screen.height * s.y);
  }

  /// A drag vector, mostly along one axis as fingers move.
  /// A phone on its side, or with a home button, has no 62-pt top inset.
  void _fitInsets() {
    if (t.view.physicalSize.height > 600 || t.view.padding.top == 0) return;
    t.view.padding = const FakeViewPadding(bottom: 21);
  }

  Offset _vector(S s) {
    final long = (s.x - .5) * 700, short = (s.y - .5) * 40;
    return s.r.isEven ? Offset(long, short) : Offset(short, long);
  }

  Future<void> _step(S s) async {
    final r = s.r;
    final (shell, option, parts) = _world.pages.last;
    switch (s.op) {
      case 'add':
        _world.change(
          () => parts.insert(
            (parts.length * s.y).floor(),
            Part(
              _world.nextId++,
              partKinds.keys.elementAt(r % partKinds.length),
              r ~/ partKinds.length,
            ),
          ),
        );
      case 'remove' when parts.isNotEmpty:
        _world.change(() => parts.removeAt(r % parts.length));
      case 'reorder' when parts.isNotEmpty:
        _world.change(
          () => parts.insert(
            (parts.length * s.x).floor().clamp(0, parts.length - 1),
            parts.removeAt(r % parts.length),
          ),
        );
      case 'mutate' when parts.isNotEmpty:
        _world.change(() => _mutate(parts[r % parts.length], s));
      case 'shell':
        _world.change(
          () => _world.pages.last = (r % shellCount, r ~/ shellCount, parts),
        );
      case 'tap':
        await t.tapAt(_target(s));
      case 'longPress':
        final g = await t.startGesture(_target(s));
        await t.pump(const Duration(milliseconds: 600));
        if (s.r % 3 == 0) await g.moveBy(_vector(s) / 4);
        await t.pump(const Duration(milliseconds: 50));
        await g.up();
      case 'drag':
        await t.timedDragFrom(
          _target(s),
          _vector(s),
          Duration(milliseconds: 100 + r % 400),
          frequency: 30,
        );
      case 'fling':
        final way = _vector(s);
        if (way == Offset.zero) return;
        await t.flingFrom(_target(s), way, 300.0 + r % 3000);
      case 'scroll':
        final pointer = TestPointer(77, PointerDeviceKind.mouse)
          ..hover(_target(s));
        await t.sendEventToBinding(pointer.scroll(_vector(s)));
      case 'down' when _held.length < 2:
        _held.add(await t.startGesture(_target(s), pointer: 900 + r));
      case 'move' when _held.isNotEmpty:
        await _held.last.moveBy(_vector(s) / 5);
      case 'up' when _held.isNotEmpty:
        await _held.removeLast().up();
      case 'cancel' when _held.isNotEmpty:
        await _held.removeLast().cancel();
      case 'type':
        if (!t.testTextInput.hasAnyClients) {
          final fields = find.byType(EditableText).hitTestable().evaluate();
          if (fields.isEmpty) return;
          final box =
              fields.elementAt(r % fields.length).renderObject! as RenderBox;
          await t.tapAt(box.localToGlobal(box.size.center(Offset.zero)));
          await t.pump();
        }
        if (!t.testTextInput.hasAnyClients) return;
        t.testTextInput.enterText(
          const ['a', '', 'مرحبا', 'x\ny', '👍🏽'][r % 5],
        );
        if (r % 4 == 0) {
          await t.testTextInput.receiveAction(TextInputAction.done);
        }
      case 'key':
        const keys = [
          LogicalKeyboardKey.tab,
          LogicalKeyboardKey.tab,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.space,
          LogicalKeyboardKey.escape,
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        ];
        for (var i = 0; i <= r % 4; i++) {
          await t.sendKeyEvent(keys[r % keys.length]);
        }
      case 'open':
        presentations.values.elementAt(r % presentations.length)(
          _navigator.currentState!.overlay!.context,
          r ~/ presentations.length,
        );
      case 'push' when _world.pages.length < 4:
        final i = _world.pages.length;
        _world.pages.add((
          r % shellCount,
          r ~/ shellCount,
          [
            Part(
              _world.nextId++,
              partKinds.keys.elementAt(r % partKinds.length),
              r,
            ),
          ],
        ));
        final route = MaterialPageRoute<void>(builder: (_) => _page(i));
        unawaited(_navigator.currentState!.push(route));
      case 'pop':
        unawaited(_navigator.currentState!.maybePop());
      case 'back':
        await t.binding.handlePopRoute();
      case 'path':
        _path(r);
      case 'brightness':
        final b = r.isEven ? Brightness.dark : Brightness.light;
        t.platformDispatcher.platformBrightnessTestValue = b;
        _world.change(() => _world.brightness = b);
      case 'textScale':
        t.platformDispatcher.textScaleFactorTestValue = const [
          .8,
          1.0,
          1.35,
          2.0,
          3.0,
        ][r % 5];
      case 'direction':
        _world.change(
          () => _world.direction = r.isEven
              ? TextDirection.rtl
              : TextDirection.ltr,
        );
      case 'size':
        t.view.physicalSize = const [
          Size(320, 568),
          Size(402, 874),
          Size(874, 402),
          Size(744, 1133),
          Size(1366, 1024),
        ][r % 5];
        _fitInsets();
      case 'insets':
        t.view.padding = r.isEven
            ? const FakeViewPadding(top: 62, bottom: 34)
            : FakeViewPadding.zero;
        _fitInsets();
      case 'keyboard':
        t.view.viewInsets = r.isEven
            ? FakeViewPadding(bottom: t.view.physicalSize.height * .4)
            : FakeViewPadding.zero;
      case 'reduceMotion':
        t.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(
              disableAnimations: r.isEven,
              reduceMotion: r.isEven,
            );
      case 'contrast':
        t.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(highContrast: r.isEven, boldText: true);
      case 'lifecycle':
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
  }

  void _mutate(Part p, S s) {
    switch (s.r ~/ 7 % 8) {
      case 0:
        p.enabled = !p.enabled;
      case 1:
        p.on = !p.on;
      case 2:
        p.sel = (s.x * 6).floor();
      case 3:
        p.items = [...p.items, p.items.reduce(math.max) + 1];
        if (p.items.length > 6) p.items = [0, 1];
      case 4 when p.items.length > 2:
        p.items = [...p.items]..removeAt(s.r % p.items.length);
      case 5:
        p.items = p.items.reversed.toList();
      case 6:
        p.v = s.r ~/ 11;
      default:
        p.value = s.x;
    }
  }
}

/// Removes steps from [steps] while the run still fails with the same
/// signature, for at most [limit] of real time.
Future<List<S>> shrink(
  StressRun run,
  List<S> steps,
  String signature, {
  Duration limit = const Duration(seconds: 45),
}) async {
  final watch = Stopwatch()..start();
  Future<bool> fails(List<S> candidate) async =>
      (await run.run(candidate))?.signature == signature;

  var best = steps;
  if (!await fails(best)) return best;
  // Most failures need only the last few steps: try those first.
  for (var tail = 1; tail < steps.length; tail *= 2) {
    final candidate = steps.sublist(steps.length - tail);
    if (!await fails(candidate)) continue;
    best = candidate;
    break;
  }
  var chunk = best.length ~/ 2;
  while (chunk > 0) {
    var removed = false;
    for (var i = best.length - chunk; i > -chunk; i -= chunk) {
      if (watch.elapsed > limit) return best;
      final from = math.max(i, 0);
      final to = math.min(i + chunk, best.length);
      if (from >= to) continue;
      final candidate = [...best.take(from), ...best.skip(to)];
      if (!await fails(candidate)) continue;
      best = candidate;
      removed = true;
    }
    if (!removed || chunk > 1) chunk ~/= 2;
  }
  return best;
}
