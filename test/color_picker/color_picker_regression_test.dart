import 'package:adaptive_liquid_glass/src/color_picker/color_channel_slider.dart';
import 'package:adaptive_liquid_glass/src/color_picker/glass_color_picker_panel.dart';
import 'package:adaptive_liquid_glass/src/color_picker/spectrum_map.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a colour stored as an int keeps the hue', (t) async {
    shaderEnv();
    var value = const Color(0x80FF0000);
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) => GlassColorPickerPanel(
            value: value,
            savedColors: const [],
            // As an app that saves the colour and reads it back.
            onChanged: (c) => setState(() => value = Color(c.toARGB32())),
          ),
        ),
      ),
    );
    await t.ensureVisible(find.text('Spectrum'));
    await t.pumpAndSettle();
    await t.tap(find.text('Spectrum'));
    await t.pumpAndSettle();
    // The dark end of the blue band: black, but still blue's row.
    final map = t.getRect(find.byType(SpectrumMap));
    await t.tapAt(Offset(map.right - 1, map.top + map.height * 4 / 6));
    await t.pumpAndSettle();
    // An opacity the int cannot hold exactly.
    final opacity = find.byType(ColorChannelSlider).last;
    await t.ensureVisible(opacity);
    await t.pumpAndSettle();
    final track = t.getRect(opacity);
    await t.tapAt(track.centerLeft + Offset(track.width * 0.37, 0));
    await t.pumpAndSettle();
    final hue = t.widget<SpectrumMap>(find.byType(SpectrumMap)).color.hue;
    expect(hue, closeTo(240, 5));
  }, variant: ios);
}
