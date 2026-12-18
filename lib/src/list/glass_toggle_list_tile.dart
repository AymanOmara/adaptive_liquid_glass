import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show SwitchListTile;

import '../controls/glass_toggle.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import 'glass_list_tile.dart';
import 'list_section_scope.dart';

/// A list row with a toggle at its end, like a SwiftUI `Toggle` in a
/// `Form`: a tap anywhere on the row flips it.
///
/// ```dart
/// GlassToggleListTile(
///   leading: const Icon(CupertinoIcons.bell),
///   title: const Text('Daily reminder'),
///   subtitle: const Text('After Fajr'),
///   value: reminder,
///   onChanged: (v) => setState(() => reminder = v),
/// )
/// ```
///
/// It is a [GlassListTile] with a [GlassToggle] as its trailing, read by
/// assistive tech as one switch. Null [onChanged] disables the row and
/// its toggle. On the Material path it is a Material 3 [SwitchListTile].
class GlassToggleListTile extends StatelessWidget {
  /// Creates a toggle row.
  const GlassToggleListTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.leading,
    this.tint,
    this.mode,
  });

  /// The row's main text.
  final Widget title;

  /// A second line under the title.
  final Widget? subtitle;

  /// The row's start slot; see [GlassListTile.leading].
  final Widget? leading;

  /// Whether the toggle is on.
  final bool value;

  /// Called with the new value when the row or the toggle is tapped;
  /// null disables the row.
  final ValueChanged<bool>? onChanged;

  /// The toggle's track while on; see [GlassToggle.tint].
  final Color? tint;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  @override
  Widget build(BuildContext context) {
    final mode = this.mode ?? ListSectionScope.maybeOf(context)?.mode;
    final onChanged = this.onChanged;
    return GlassModeBuilder(
      mode: mode,
      builder: (context, effective) => effective == EffectiveGlassMode.material
          ? SwitchListTile(
              title: title,
              subtitle: subtitle,
              secondary: leading,
              value: value,
              onChanged: onChanged,
              activeTrackColor: tint,
            )
          : MergeSemantics(
              child: GlassListTile(
                title: title,
                subtitle: subtitle,
                leading: leading,
                enabled: onChanged != null,
                mode: mode,
                onTap: onChanged == null ? null : () => onChanged(!value),
                trailing: GlassToggle(
                  value: value,
                  onChanged: onChanged,
                  tint: tint,
                  mode: mode,
                ),
              ),
            ),
    );
  }
}
