import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a picked suggestion reports the new text', (t) async {
    shaderEnv();
    final changes = <String>[];
    await t.pumpWidget(
      appHost(
        GlassSearchable(
          onChanged: changes.add,
          suggestionsBuilder: (context, search) => const [
            GlassSearchSuggestion(title: Text('Whales')),
          ],
          child: const SizedBox.expand(),
        ),
      ),
    );
    await t.tap(find.byType(GlassSearchField));
    await t.pumpAndSettle();
    await t.tap(find.text('Whales'));
    await t.pumpAndSettle();
    expect(changes, ['Whales']);
  }, variant: ios);

  testWidgets('Material: a picked suggestion reports once', (t) async {
    shaderEnv();
    final changes = <String>[];
    await t.pumpWidget(
      appHost(
        GlassSearchable(
          onChanged: changes.add,
          suggestionsBuilder: (context, search) => const [
            GlassSearchSuggestion(title: Text('Whales')),
          ],
          child: const SizedBox.expand(),
        ),
      ),
    );
    await t.tap(find.byType(SearchBar));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ListTile, 'Whales'));
    await t.pumpAndSettle();
    expect(changes, ['Whales']);
  }, variant: android);
}
