import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int count = 0;

  @override
  Widget build(BuildContext context) => Center(
    child: TextButton(
      onPressed: () => setState(() => count++),
      child: Text('Count $count'),
    ),
  );
}

void _screen(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('showing and resizing keep the content\'s state', (t) async {
    shaderEnv();
    _screen(t, const Size(1000, 700));
    late StateSetter rebuild;
    var shown = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return GlassInspector(
                isPresented: shown,
                inspector: (_) => const Text('Details'),
                child: const _Counter(),
              );
            },
          ),
        ),
      ),
    );
    await t.tap(find.text('Count 0'));
    await t.pump();
    rebuild(() => shown = true);
    await t.pumpAndSettle();
    expect(find.text('Count 1'), findsOneWidget);
    rebuild(() => shown = false);
    await t.pumpAndSettle();
    expect(find.text('Count 1'), findsOneWidget);
    t.view.physicalSize = const Size(400, 700);
    await t.pumpAndSettle();
    expect(find.text('Count 1'), findsOneWidget);
    expect(t.getSize(find.byType(_Counter)), const Size(400, 700));
  }, variant: ios);

  testWidgets('an open sheet follows the owner\'s changes', (t) async {
    shaderEnv();
    _screen(t, const Size(400, 700));
    late StateSetter rebuild;
    var detail = 'Loading';
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              final text = detail;
              return GlassInspector(
                isPresented: true,
                inspector: (_) => Text(text),
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Loading'), findsOneWidget);
    rebuild(() => detail = 'Loaded');
    await t.pumpAndSettle();
    expect(find.text('Loaded'), findsOneWidget);
  }, variant: ios);
}
