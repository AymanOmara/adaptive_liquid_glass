import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('an icon-only label is named by a rich title', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassLabel(
              layout: GlassLabelLayout.iconOnly,
              title: Text.rich(TextSpan(text: 'Favourites')),
              icon: Icon(CupertinoIcons.heart),
            ),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Favourites'), findsOneWidget);
  });
}
