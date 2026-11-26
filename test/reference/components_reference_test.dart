import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart'
    show GlassSheetDetent, GlassStepper;
import 'package:adaptive_liquid_glass/src/button/glass_button_metrics.dart';
import 'package:adaptive_liquid_glass/src/button/glass_control_size.dart';
import 'package:adaptive_liquid_glass/src/color_picker/color_picker_metrics.dart';
import 'package:adaptive_liquid_glass/src/color_picker/saved_colors.dart';
import 'package:adaptive_liquid_glass/src/context_menu/context_menu_metrics.dart';
import 'package:adaptive_liquid_glass/src/controls/control_metrics.dart';
import 'package:adaptive_liquid_glass/src/core/glass_colors.dart';
import 'package:adaptive_liquid_glass/src/date_picker/date_picker_metrics.dart';
import 'package:adaptive_liquid_glass/src/date_picker/date_picker_wheel_metrics.dart';
import 'package:adaptive_liquid_glass/src/dialog/dialog_metrics.dart';
import 'package:adaptive_liquid_glass/src/full_screen_cover/full_screen_cover_metrics.dart';
import 'package:adaptive_liquid_glass/src/label/label_metrics.dart';
import 'package:adaptive_liquid_glass/src/list/list_metrics.dart';
import 'package:adaptive_liquid_glass/src/menu/menu_metrics.dart';
import 'package:adaptive_liquid_glass/src/popover/popover_metrics.dart';
import 'package:adaptive_liquid_glass/src/scaffold/scaffold_metrics.dart';
import 'package:adaptive_liquid_glass/src/search/search_metrics.dart';
import 'package:adaptive_liquid_glass/src/sheet/sheet_metrics.dart';
import 'package:adaptive_liquid_glass/src/swipe/swipe_metrics.dart';
import 'package:adaptive_liquid_glass/src/toolbar/toolbar_metrics.dart';
import 'package:adaptive_liquid_glass/src/wheel_picker/wheel_picker_metrics.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every component constant against SwiftUI on iOS 26.4, as measured by
/// tool/reference/measure_components.py into controls.json.
void main() {
  final json = jsonDecode(
    File('tool/reference/controls.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final c = json['components'] as Map<String, dynamic>;
  Map<String, dynamic> m(String key) => c[key] as Map<String, dynamic>;
  double n(Map<String, dynamic> map, String key) =>
      (map[key] as num).toDouble();
  Color hex(Map<String, dynamic> map, String key) => Color(
    0xFF000000 | int.parse((map[key] as String).substring(1), radix: 16),
  );
  // Measured on a 3x screenshot: a third of a point, plus antialiasing.
  const pt = 0.5;
  // One step of 255 either way per channel.
  Matcher sameColour(Color expected) => predicate<Color>(
    (got) =>
        ((got.r - expected.r).abs() * 255).round() <= 2 &&
        ((got.g - expected.g).abs() * 255).round() <= 2 &&
        ((got.b - expected.b).abs() * 255).round() <= 2,
    'within 2/255 of $expected',
  );
  Matcher sameColourWithin(Color expected, int steps) => predicate<Color>(
    (got) =>
        ((got.r - expected.r).abs() * 255).round() <= steps &&
        ((got.g - expected.g).abs() * 255).round() <= steps &&
        ((got.b - expected.b).abs() * 255).round() <= steps,
    'within $steps/255 of $expected',
  );

  test('toggle', () {
    final t = m('toggle');
    expect(
      ControlMetrics.toggleWidth,
      moreOrLessEquals(n(t, 'width'), epsilon: pt),
    );
    expect(
      ControlMetrics.toggleHeight,
      moreOrLessEquals(n(t, 'height'), epsilon: pt),
    );
    expect(
      ControlMetrics.toggleThumbWidth,
      moreOrLessEquals(n(t, 'thumb_width'), epsilon: pt),
    );
    expect(
      ControlMetrics.toggleHeight - ControlMetrics.thumbInset * 2,
      moreOrLessEquals(n(t, 'thumb_height'), epsilon: pt),
    );
    expect(
      ControlMetrics.thumbInset,
      moreOrLessEquals(n(t, 'thumb_inset'), epsilon: pt),
    );
    expect(CupertinoColors.systemGreen.color, sameColour(hex(t, 'on_colour')));
    expect(GlassColors.toggleOff.color, sameColour(hex(t, 'off_colour')));
    expect(
      GlassColors.toggleOff.darkColor,
      sameColour(hex(t, 'dark_off_colour')),
    );
  });

  test('slider', () {
    final s = m('slider');
    expect(
      ControlMetrics.sliderTrack,
      moreOrLessEquals(n(s, 'track_height'), epsilon: pt),
    );
    expect(
      ControlMetrics.sliderThumbWidth,
      moreOrLessEquals(n(s, 'thumb_width'), epsilon: pt),
    );
    expect(
      ControlMetrics.sliderThumbHeight,
      moreOrLessEquals(n(s, 'thumb_height'), epsilon: pt),
    );
    // The track runs the slider's full width (300 in the scene).
    expect(
      n(s, 'track_x1') - n(s, 'track_x0'),
      moreOrLessEquals(300, epsilon: pt),
    );
    expect(GlassColors.sliderFill.color, sameColour(hex(s, 'fill_colour')));
    expect(
      GlassColors.sliderFill.darkColor,
      sameColour(hex(s, 'dark_fill_colour')),
    );
    expect(GlassColors.sliderRest.color, sameColour(hex(s, 'rest_colour')));
    expect(
      GlassColors.sliderRest.darkColor,
      sameColour(hex(s, 'dark_rest_colour')),
    );
  });

  test('segmented control', () {
    final s = m('segmented');
    expect(
      ControlMetrics.segmentedHeight,
      moreOrLessEquals(n(s, 'height'), epsilon: pt),
    );
    expect(
      ControlMetrics.thumbInset,
      moreOrLessEquals(n(s, 'thumb_inset'), epsilon: pt),
    );
    // "Week": the k ascender, ~0.74 em of SF Pro.
    expect(
      ControlMetrics.segmentedFontSize * 0.74,
      moreOrLessEquals(n(s, 'week_ink'), epsilon: pt),
    );
    // Translucent: measured over white and black, and over the colour
    // sheet's #ECECEF (UIKit, #DDDDE1).
    Color over(Color fill, Color under) => Color.alphaBlend(fill, under);
    expect(
      over(GlassColors.segmentTrack.color, const Color(0xFFFFFFFF)),
      sameColour(hex(s, 'track_colour')),
    );
    expect(
      over(GlassColors.segmentTrack.darkColor, const Color(0xFF000000)),
      sameColour(hex(s, 'dark_track_colour')),
    );
    expect(
      over(GlassColors.segmentTrack.color, const Color(0xFFECECEF)),
      sameColour(hex(m('color_sheet'), 'segment_track')),
    );
    expect(GlassColors.segmentThumb.color, sameColour(hex(s, 'thumb_colour')));
    expect(
      GlassColors.segmentThumb.darkColor,
      sameColour(hex(s, 'dark_thumb_colour')),
    );
  });

  test('toolbar', () {
    final t = m('toolbar');
    expect(
      ToolbarMetrics.height,
      moreOrLessEquals(n(t, 'height'), epsilon: pt),
    );
    expect(
      ToolbarMetrics.edgeInset,
      moreOrLessEquals(n(t, 'edge_inset'), epsilon: pt),
    );
    expect(
      ToolbarMetrics.edgeInset,
      moreOrLessEquals(n(t, 'edge_inset_trailing'), epsilon: pt),
    );
    expect(
      ToolbarMetrics.bottom,
      moreOrLessEquals(n(t, 'bottom_gap'), epsilon: pt),
    );
    final single = ToolbarMetrics.single;
    expect(
      single.iconOnlyHeight + single.iconOnlyExtraWidth,
      moreOrLessEquals(n(t, 'single_width'), epsilon: pt),
    );
    final grouped = ToolbarMetrics.grouped;
    expect(
      2 * (grouped.iconOnlyHeight + grouped.iconOnlyExtraWidth),
      moreOrLessEquals(n(t, 'pair_width'), epsilon: pt),
    );
  });

  test('bottom accessory and tab bar placement', () {
    final a = m('accessory');
    expect(
      ScaffoldMetrics.accessoryHeight,
      moreOrLessEquals(n(a, 'height'), epsilon: pt),
    );
    expect(
      ScaffoldMetrics.accessoryInset,
      moreOrLessEquals(n(a, 'inset'), epsilon: pt),
    );
    expect(
      ScaffoldMetrics.accessoryGap,
      moreOrLessEquals(n(a, 'gap'), epsilon: pt),
    );
    expect(
      ScaffoldMetrics.tabBarBottom,
      moreOrLessEquals(n(a, 'tab_bar_bottom_gap'), epsilon: pt),
    );
  });

  test('sheet', () {
    final s = m('sheet');
    expect(SheetMetrics.inset, moreOrLessEquals(n(s, 'inset'), epsilon: pt));
    expect(
      SheetMetrics.inset,
      moreOrLessEquals(n(s, 'bottom_gap'), epsilon: pt),
    );
    expect(
      SheetMetrics.grabberWidth,
      moreOrLessEquals(n(s, 'grabber_width'), epsilon: pt),
    );
    expect(
      SheetMetrics.grabberHeight,
      moreOrLessEquals(n(s, 'grabber_height'), epsilon: pt),
    );
    expect(
      SheetMetrics.grabberTop,
      moreOrLessEquals(n(s, 'grabber_top'), epsilon: pt),
    );
    expect(
      SheetMetrics.cornerRadius,
      moreOrLessEquals(n(s, 'corner_radius_circle'), epsilon: 1),
    );
    expect(
      GlassColors.sheetBarrier.a,
      moreOrLessEquals(n(s, 'barrier_alpha'), epsilon: 0.01),
    );
  });

  test('menu', () {
    final mm = m('menu');
    expect(MenuMetrics.width, moreOrLessEquals(n(mm, 'width'), epsilon: pt));
    expect(
      MenuMetrics.rowHeight,
      moreOrLessEquals(n(mm, 'row_pitch'), epsilon: pt),
    );
    expect(
      MenuMetrics.verticalPadding,
      moreOrLessEquals(n(mm, 'padding'), epsilon: pt),
    );
    expect(
      MenuMetrics.verticalPadding * 2 + MenuMetrics.rowHeight * 3,
      moreOrLessEquals(n(mm, 'height'), epsilon: 1),
    );
    expect(
      MenuMetrics.labelStart,
      moreOrLessEquals(n(mm, 'label_start'), epsilon: pt),
    );
    expect(
      MenuMetrics.iconCentre,
      moreOrLessEquals(n(mm, 'icon_centre'), epsilon: pt),
    );
    // "Share": the h ascender, ~0.74 em.
    expect(
      MenuMetrics.fontSize * 0.74,
      moreOrLessEquals(n(mm, 'label_ink'), epsilon: pt),
    );
    expect(
      MenuMetrics.cornerRadius,
      moreOrLessEquals(n(mm, 'corner_radius_circle'), epsilon: 1),
    );
  });

  test('search field', () {
    final s = m('search');
    expect(SearchMetrics.height, moreOrLessEquals(n(s, 'height'), epsilon: pt));
    expect(
      SearchMetrics.startInset,
      moreOrLessEquals(n(s, 'icon_start'), epsilon: pt),
    );
    expect(
      SearchMetrics.startInset + SearchMetrics.iconSize + SearchMetrics.iconGap,
      moreOrLessEquals(n(s, 'placeholder_start'), epsilon: pt),
    );
    // "Search": the h ascender, ~0.74 em, 17 pt.
    expect(
      SearchMetrics.fontSize * 0.74,
      moreOrLessEquals(n(s, 'placeholder_ink'), epsilon: pt),
    );
  });

  test('swipe actions', () {
    final s = m('swipe');
    final compact = s['compact'] as Map<String, dynamic>;
    final leading = s['compact_leading'] as Map<String, dynamic>;
    final stacked = s['stacked'] as Map<String, dynamic>;
    for (final key in ['gap_row', 'gap_between', 'gap_edge']) {
      expect(
        SwipeMetrics.gap,
        moreOrLessEquals(n(compact, key), epsilon: pt),
        reason: key,
      );
      expect(
        SwipeMetrics.gap,
        moreOrLessEquals(n(stacked, key), epsilon: pt),
        reason: key,
      );
    }
    expect(
      SwipeMetrics.gap,
      moreOrLessEquals(n(leading, 'gap_edge'), epsilon: pt),
    );
    expect(
      SwipeMetrics.gap,
      moreOrLessEquals(n(leading, 'gap_row'), epsilon: pt),
    );
    expect(
      n(compact, 'row_height') - SwipeMetrics.compactInset * 2,
      moreOrLessEquals(n(compact, 'capsule_height'), epsilon: pt),
    );
    expect(
      SwipeMetrics.compactInset,
      moreOrLessEquals(n(compact, 'capsule_inset_y'), epsilon: pt),
    );
    expect(
      SwipeMetrics.compactIconGap,
      moreOrLessEquals(n(compact, 'icon_label_gap'), epsilon: pt),
    );
    // Delete is the widest label: icon + gap + label + padding.
    expect(
      n(compact, 'delete_content') + SwipeMetrics.compactPadding * 2,
      moreOrLessEquals(n(compact, 'delete_width'), epsilon: 1),
    );
    expect(
      SwipeMetrics.compactPadding,
      moreOrLessEquals(n(leading, 'pin_padding'), epsilon: pt),
    );
    // Every action on a side is as wide as the widest.
    expect(
      n(compact, 'share_width'),
      moreOrLessEquals(n(compact, 'delete_width'), epsilon: 1),
    );
    // 13-pt labels ("Delete": the D cap and l ascender, ~0.72 em).
    expect(
      SwipeMetrics.label.fontSize! * 0.72,
      moreOrLessEquals(n(compact, 'label_ink'), epsilon: pt),
    );
    expect(
      SwipeMetrics.rowRadius,
      moreOrLessEquals(n(compact, 'platter_corner_radius_circle'), epsilon: 1),
    );
    expect(
      SwipeMetrics.rowRadius,
      moreOrLessEquals(n(stacked, 'platter_corner_radius_circle'), epsilon: 1),
    );
    expect(
      CupertinoColors.systemGrey5.color,
      sameColour(hex(compact, 'platter_colour')),
    );
    expect(
      SwipeMetrics.stackedWidth,
      moreOrLessEquals(n(stacked, 'capsule_width'), epsilon: pt),
    );
    expect(
      SwipeMetrics.stackedHeight,
      moreOrLessEquals(n(stacked, 'capsule_height'), epsilon: pt),
    );
    expect(
      SwipeMetrics.stackedInset,
      moreOrLessEquals(n(stacked, 'capsule_inset_y'), epsilon: pt),
    );
    expect(
      SwipeMetrics.stackedLabelGap,
      moreOrLessEquals(n(stacked, 'label_gap'), epsilon: pt),
    );
    expect(
      CupertinoColors.secondaryLabel.color.withValues(alpha: 1),
      isNotNull,
    );
    // The threshold lies between the two measured rows.
    expect(
      SwipeMetrics.stackedRowHeight,
      greaterThan(n(compact, 'row_height')),
    );
    expect(
      SwipeMetrics.stackedRowHeight,
      lessThanOrEqualTo(n(stacked, 'row_height')),
    );
  });

  test('large sheet', () {
    final s = m('sheet_large');
    expect(n(s, 'inset'), 0);
    expect(
      SheetMetrics.largeTopRadius,
      moreOrLessEquals(n(s, 'top_radius_circle'), epsilon: 1),
    );
    // The large sheet starts at the safe area's top (62 on iPhone 17 Pro).
    expect(
      GlassSheetDetent.large.resolve(const Size(402, 874), 62),
      moreOrLessEquals(874 - n(s, 'top'), epsilon: pt),
    );
  });

  test('alert and confirmation dialog', () {
    final a = m('alert');
    final d = m('dialog');
    expect(
      DialogMetrics.alertWidth,
      moreOrLessEquals(n(a, 'width'), epsilon: pt),
    );
    expect(
      DialogMetrics.dialogWidth,
      moreOrLessEquals(n(d, 'width'), epsilon: pt),
    );
    expect(
      DialogMetrics.cornerRadius,
      moreOrLessEquals(n(a, 'radius_circle'), epsilon: 1.5),
    );
    expect(
      DialogMetrics.cornerRadius,
      moreOrLessEquals(n(d, 'radius_circle'), epsilon: 1.5),
    );
    expect(
      DialogMetrics.buttonHeight,
      moreOrLessEquals(n(a, 'button_height'), epsilon: pt),
    );
    expect(
      DialogMetrics.padding,
      moreOrLessEquals(n(a, 'button_inset'), epsilon: pt),
    );
    expect(
      (DialogMetrics.alertWidth -
              DialogMetrics.padding * 2 -
              DialogMetrics.buttonSpacing) /
          2,
      moreOrLessEquals(n(a, 'button_width'), epsilon: pt),
    );
    // Centred in the safe area: (62 + 874 - 34) / 2.
    expect(n(a, 'centre_y'), moreOrLessEquals(451, epsilon: 1));
  });

  test('popover', () {
    final p = m('popover');
    expect(
      PopoverMetrics.margin,
      moreOrLessEquals(n(p, 'right_inset'), epsilon: pt),
    );
    // A one-line popover: 17-pt SF text (a 20.3-pt line), 16 padding, the
    // inset.
    expect(
      20.3 + 16 * 2 + PopoverMetrics.verticalInset * 2,
      moreOrLessEquals(n(p, 'height'), epsilon: 1),
    );
  });

  test('stepper and date picker', () {
    final s = m('stepper');
    expect(
      GlassStepper.size.width,
      moreOrLessEquals(n(s, 'width'), epsilon: pt),
    );
    expect(
      GlassStepper.size.height,
      moreOrLessEquals(n(s, 'height'), epsilon: pt),
    );
    expect(GlassColors.stepperFill.color, sameColour(hex(s, 'fill')));
    expect(GlassColors.stepperFill.darkColor, sameColour(hex(s, 'dark_fill')));
    final dp = m('date_picker');
    expect(
      DatePickerMetrics.height,
      moreOrLessEquals(n(dp, 'height'), epsilon: pt),
    );
    expect(GlassColors.stepperFill.color, sameColour(hex(dp, 'fill')));
  });

  test('search tab', () {
    expect(
      ScaffoldMetrics.accessoryInset,
      moreOrLessEquals(n(m('search_tab'), 'circle_right_inset'), epsilon: pt),
    );
  });

  test('label', () {
    // The title's ink starts about a point after its layout box.
    final l = m('label');
    expect(
      LabelMetrics.iconSize + LabelMetrics.iconGap,
      moreOrLessEquals(n(l, 'title_from_icon') - 1, epsilon: 1),
    );
  });

  test('link and share link', () {
    final regular = glassButtonMetrics(GlassControlSize.regular);
    final l = m('link');
    for (final key in ['text', 'share', 'icon']) {
      final link = l[key] as Map<String, dynamic>;
      expect(
        regular.height,
        moreOrLessEquals(n(link, 'height'), epsilon: 1),
        reason: key,
      );
      // Padding to the first ink, which sits within a point of the box.
      expect(
        regular.padding,
        moreOrLessEquals(n(link, 'ink_start'), epsilon: 1),
        reason: key,
      );
    }
    // Icon box and gap against the icon link's ink: 12.33 + 12 ink.
    final icon = l['icon'] as Map<String, dynamic>;
    expect(
      regular.iconSize + regular.iconGap,
      moreOrLessEquals(
        n(icon, 'icon_ink_width') + n(icon, 'ink_gap') - 1,
        epsilon: 1.5,
      ),
    );
  });

  test('wheel picker', () {
    final w = m('wheel_picker');
    expect(
      WheelPickerMetrics.itemExtent,
      moreOrLessEquals(n(w, 'band_height'), epsilon: pt),
    );
    expect(
      WheelPickerMetrics.width - WheelPickerMetrics.bandInset * 2,
      moreOrLessEquals(n(w, 'band_width'), epsilon: pt),
    );
    // SF's figures are 0.7 em tall.
    expect(
      WheelPickerMetrics.fontSize * 0.7,
      moreOrLessEquals(n(w, 'selected_digit_ink'), epsilon: pt),
    );
  });

  test('date picker wheel and time capsule', () {
    final d = m('date_wheel');
    expect(
      DatePickerWheelMetrics.bandHeight,
      moreOrLessEquals(n(d, 'band_height'), epsilon: pt),
    );
    expect(
      WheelPickerMetrics.width - WheelPickerMetrics.bandInset * 2,
      moreOrLessEquals(n(d, 'band_width'), epsilon: pt),
    );
    // Columns centred on the 402-pt screen.
    const total =
        DatePickerWheelMetrics.monthWidth +
        DatePickerWheelMetrics.dayWidth +
        DatePickerWheelMetrics.yearWidth;
    const start = (402 - total) / 2;
    const day =
        start +
        DatePickerWheelMetrics.monthWidth +
        DatePickerWheelMetrics.dayWidth / 2;
    const year = start + total - DatePickerWheelMetrics.yearWidth / 2;
    expect(day, moreOrLessEquals(n(d, 'day_centre'), epsilon: 3));
    expect(year, moreOrLessEquals(n(d, 'year_centre'), epsilon: 3));
    expect(
      DatePickerMetrics.height,
      moreOrLessEquals(n(d, 'time_capsule_height'), epsilon: 1),
    );
    expect(
      DatePickerMetrics.padding,
      moreOrLessEquals(n(d, 'time_capsule_padding'), epsilon: 1.5),
    );
  });

  test('search in the navigation bar drawer', () {
    final s = m('search_drawer');
    // iPhone 17 Pro's safe area top.
    const safeTop = 62.0;
    final bottom = n(s, 'top') + n(s, 'height');
    for (final (got, want) in [
      (SearchMetrics.drawerTop, n(s, 'top') - safeTop),
      (SearchMetrics.drawerHeight, n(s, 'height')),
      (SearchMetrics.drawerInset, n(s, 'start_inset')),
      (SearchMetrics.drawerInset, n(s, 'close_end_inset')),
      (SearchMetrics.drawerCancelGap, n(s, 'close_start') - n(s, 'field_end')),
      (SearchMetrics.drawerStartInset, n(s, 'icon_start')),
      // The bottom field's clear glyph ends 21 from its end (measured,
      // `-controls searchscopesquery`) with endInset 8.
      (
        SearchMetrics.drawerEndInset,
        SearchMetrics.endInset - (21 - n(s, 'clear_end')),
      ),
      (SearchMetrics.drawerScopeGap, n(s, 'scope_top') - bottom),
      (SearchMetrics.drawerContentGap, n(s, 'content_top') - bottom),
      (
        SearchMetrics.drawerScopeContentGap,
        n(s, 'content_top_scopes') -
            n(s, 'scope_top') -
            SearchMetrics.scopeBarHeight,
      ),
    ]) {
      expect(got, moreOrLessEquals(want, epsilon: pt));
    }
  });

  test('searchable', () {
    final s = m('searchable');
    expect(SearchMetrics.inset, moreOrLessEquals(n(s, 'inset'), epsilon: pt));
    expect(
      SearchMetrics.inset,
      moreOrLessEquals(n(s, 'close_inset'), epsilon: pt),
    );
    expect(SearchMetrics.cancelGap, moreOrLessEquals(n(s, 'gap'), epsilon: pt));
    expect(
      SearchMetrics.cancelSize,
      moreOrLessEquals(n(s, 'close_size'), epsilon: pt),
    );
    expect(SearchMetrics.height, moreOrLessEquals(n(s, 'height'), epsilon: pt));
    expect(
      SearchMetrics.verticalInset,
      moreOrLessEquals(n(s, 'keyboard_gap'), epsilon: pt),
    );
    final idle = m('search');
    expect(
      SearchMetrics.idleInset,
      moreOrLessEquals(n(idle, 'inset'), epsilon: pt),
    );
    expect(
      SearchMetrics.idleBottom,
      moreOrLessEquals(n(idle, 'bottom_gap'), epsilon: pt),
    );
  });

  test('full-screen cover close button', () {
    final c = m('cover_close');
    // iPhone 17 Pro's safe area top.
    const safeTop = 62.0;
    expect(
      FullScreenCoverMetrics.closeButtonSize,
      moreOrLessEquals(n(c, 'size'), epsilon: pt),
    );
    expect(
      FullScreenCoverMetrics.closeButton.iconOnlyHeight,
      moreOrLessEquals(n(c, 'height'), epsilon: pt),
    );
    expect(
      FullScreenCoverMetrics.closeButtonInset,
      moreOrLessEquals(n(c, 'right_inset'), epsilon: pt),
    );
    expect(
      safeTop + FullScreenCoverMetrics.closeButtonTop,
      moreOrLessEquals(n(c, 'top'), epsilon: pt),
    );
  });

  test('colour picker row swatch', () {
    final c = m('color_row');
    expect(
      ColorPickerMetrics.rowSwatch,
      moreOrLessEquals(n(c, 'swatch'), epsilon: pt),
    );
    expect(
      ColorPickerMetrics.rowRing,
      moreOrLessEquals(n(c, 'ring'), epsilon: pt),
    );
    expect(
      ColorPickerMetrics.rowRingGap,
      moreOrLessEquals(n(c, 'ring_gap'), epsilon: pt),
    );
  });

  test('date and time capsules', () {
    expect(
      DatePickerWheelMetrics.capsuleGap,
      moreOrLessEquals(n(m('date_picker_time'), 'capsule_gap'), epsilon: pt),
    );
  });

  test('date wheel time columns', () {
    final t = m('date_wheel_time');
    Map<String, dynamic> k(String key) => t[key] as Map<String, dynamic>;
    final t12 = k('time12');
    final t24 = k('time24');
    final dt = k('date_time');
    for (final (got, map, key) in [
      (DatePickerWheelMetrics.time12HourEnd, t12, 'hour_end'),
      (DatePickerWheelMetrics.time12MinuteStart, t12, 'minute_start'),
      (DatePickerWheelMetrics.time12PeriodStart, t12, 'period_start'),
      (DatePickerWheelMetrics.time24HourEnd, t24, 'hour_end'),
      (DatePickerWheelMetrics.time24MinuteStart, t24, 'minute_start'),
      (DatePickerWheelMetrics.dateTimeDateEnd, dt, 'date_end'),
      (DatePickerWheelMetrics.dateTimeHourEnd, dt, 'hour_end'),
      (DatePickerWheelMetrics.dateTimeMinuteStart, dt, 'minute_start'),
      (DatePickerWheelMetrics.dateTimePeriodStart, dt, 'period_start'),
    ]) {
      expect(got, moreOrLessEquals(n(map, key), epsilon: pt), reason: key);
    }
    // Every time style keeps the 320-pt surface and its 302-pt band.
    expect(
      WheelPickerMetrics.width - WheelPickerMetrics.bandInset * 2,
      moreOrLessEquals(n(t, 'band_width_24'), epsilon: pt),
    );
  });

  test('search scopes and suggestions', () {
    final s = m('search_scopes');
    const safeTop = 62.0;
    expect(
      safeTop + SearchMetrics.scopeTop,
      moreOrLessEquals(n(s, 'top'), epsilon: pt),
    );
    expect(
      SearchMetrics.scopeBarHeight,
      moreOrLessEquals(n(s, 'height'), epsilon: pt),
    );
    expect(
      SearchMetrics.scopeInset,
      moreOrLessEquals(n(s, 'end_inset'), epsilon: pt),
    );
    expect(
      SearchMetrics.scopeContentShift,
      moreOrLessEquals(
        n(s, 'list_top') - n(s, 'list_top_without'),
        epsilon: pt,
      ),
    );
    final g = m('search_suggestions');
    expect(n(g, 'first_separator'), moreOrLessEquals(safeTop, epsilon: pt));
    expect(
      SearchMetrics.suggestionRowHeight + ListMetrics.separatorThickness,
      moreOrLessEquals(n(g, 'row_pitch'), epsilon: pt),
    );
    expect(
      ListMetrics.horizontalPadding,
      moreOrLessEquals(n(g, 'separator_start'), epsilon: pt),
    );
    expect(
      ListMetrics.separatorEnd,
      moreOrLessEquals(n(g, 'separator_end_inset'), epsilon: pt),
    );
    expect(GlassColors.systemBlue.color, sameColour(hex(g, 'title_colour')));
  });

  test('colour picker sheet grid', () {
    final c = m('color_sheet');
    expect(
      ColorPickerMetrics.padding,
      moreOrLessEquals(n(c, 'content_inset'), epsilon: pt),
    );
    expect(ColorPickerMetrics.gridColumns, n(c, 'columns'));
    expect(ColorPickerMetrics.gridRows, n(c, 'rows'));
    // Touching swatches: the grid is columns x rows cells of one size.
    final cell = n(c, 'grid_width') / ColorPickerMetrics.gridColumns;
    expect(ColorPickerMetrics.gridGap, 0);
    expect(
      n(c, 'grid_height') / ColorPickerMetrics.gridRows,
      moreOrLessEquals(cell, epsilon: pt),
    );
  });

  test('colour picker sheet layout (UIColorPickerViewController)', () {
    final c = m('color_sheet');
    // Positions from the sheet's top edge, as the panel stacks them.
    const pageBottom =
        ColorPickerMetrics.pageTop + ColorPickerMetrics.pageHeight;
    const fieldTop =
        pageBottom +
        ColorPickerMetrics.opacityGap +
        ColorPickerMetrics.captionSlot -
        (ColorPickerMetrics.fieldHeight - ColorPickerMetrics.trackHeight) / 2;
    const trackTop =
        fieldTop +
        (ColorPickerMetrics.fieldHeight - ColorPickerMetrics.trackHeight) / 2;
    const separator =
        fieldTop +
        ColorPickerMetrics.fieldHeight +
        ColorPickerMetrics.separatorGap;
    const swatchTop = separator + 1 / 3 + ColorPickerMetrics.swatchGap;
    for (final (got, key) in [
      (ColorPickerMetrics.sheetHeight, 'sheet_height'),
      (ColorPickerMetrics.headerHeight / 2, 'title_centre'),
      (ColorPickerMetrics.closeGlyph, 'close_glyph'),
      (ColorPickerMetrics.closeInset, 'close_inset'),
      (ColorPickerMetrics.segmentTop, 'segment_top'),
      (ColorPickerMetrics.segmentHeight, 'segment_height'),
      (ColorPickerMetrics.pageTop, 'page_top'),
      (ColorPickerMetrics.pageHeight, 'grid_height'),
      (ColorPickerMetrics.trackHeight, 'track_height'),
      (trackTop, 'track_top'),
      (fieldTop, 'field_top'),
      (ColorPickerMetrics.fieldHeight, 'field_height'),
      (ColorPickerMetrics.fieldWidth, 'field_width'),
      (ColorPickerMetrics.fieldGap, 'field_gap'),
      (separator, 'separator_top'),
      (swatchTop, 'swatch_top'),
      (ColorPickerMetrics.swatch, 'swatch'),
      (swatchTop + ColorPickerMetrics.swatch, 'sheet_height'),
      (ColorPickerMetrics.channelPitch, 'channel_pitch'),
      (ColorPickerMetrics.hexTop, 'hex_top'),
      (ColorPickerMetrics.hexFieldWidth, 'hex_width'),
    ]) {
      final want =
          key == 'sheet_height' && got != ColorPickerMetrics.sheetHeight
          ? n(c, key) - ColorPickerMetrics.bottomPadding
          : n(c, key);
      expect(got, moreOrLessEquals(want, epsilon: pt), reason: key);
    }
    // The caption's 13-pt cap height (9 pt) starts SF Pro's 3.2 pt below
    // its slot's top.
    expect(
      fieldTop -
          ColorPickerMetrics.captionSlot +
          (ColorPickerMetrics.fieldHeight - ColorPickerMetrics.trackHeight) /
              2 +
          3.2,
      moreOrLessEquals(n(c, 'caption_cap_top'), epsilon: 1),
    );
    // The channel tracks sit as the opacity one under its caption.
    final tops = (c['channel_track_tops'] as List).cast<num>();
    expect(
      ColorPickerMetrics.channelTop + ColorPickerMetrics.captionSlot,
      moreOrLessEquals(tops.first.toDouble(), epsilon: pt),
    );
  });

  test('colour picker sheet colours, light and dark (UIKit)', () {
    final sc = m('color_sheet_colours');
    final light = sc['light'] as Map<String, dynamic>;
    final dark = sc['dark'] as Map<String, dynamic>;
    Color over(Color fg, Color bg) => Color.alphaBlend(fg, bg);
    for (final mode in [light, dark]) {
      expect(
        GlassColors.colorPickerAddFill,
        sameColour(hex(mode, 'plus_fill')),
      );
      expect(
        GlassColors.colorPickerAddGlyph,
        sameColour(hex(mode, 'plus_glyph')),
      );
      expect(
        GlassColors.colorPickerThumbRing,
        sameColour(hex(mode, 'thumb_ring')),
      );
      expect(n(mode, 'separator_px'), 1);
      expect(
        ColorPickerMetrics.gridSelectionRing,
        moreOrLessEquals(n(mode, 'selection_ring_width'), epsilon: 0.01),
      );
      // The clear cell shows the sheet; the grey one is tinted a little by
      // the colour fading in over it.
      expect(
        hex(mode, 'checker_clear'),
        sameColourWithin(hex(mode, 'sheet'), 8),
      );
      expect(
        GlassColors.colorPickerChecker,
        sameColourWithin(hex(mode, 'checker_grey'), 4),
      );
    }
    expect(GlassColors.colorPickerField.color, sameColour(hex(light, 'field')));
    expect(
      GlassColors.colorPickerField.darkColor,
      sameColour(hex(dark, 'field')),
    );
    expect(
      GlassColors.colorPickerSeparator.color,
      sameColour(hex(light, 'separator')),
    );
    expect(
      over(GlassColors.colorPickerSeparator.darkColor, hex(dark, 'sheet')),
      sameColour(hex(dark, 'separator')),
    );
    expect(
      GlassColors.colorPickerSelection.color,
      sameColour(hex(light, 'selection_ring')),
    );
    expect(
      GlassColors.colorPickerSelection.darkColor,
      sameColour(hex(dark, 'selection_ring')),
    );
  });

  test('colour picker sheet: saved colours and eyedropper (UIKit)', () {
    final c = m('color_sheet');
    expect(
      ColorPickerMetrics.savedSwatch,
      moreOrLessEquals(n(c, 'saved_size'), epsilon: pt),
    );
    expect(
      ColorPickerMetrics.savedStart,
      moreOrLessEquals(n(c, 'saved_start'), epsilon: pt),
    );
    expect(
      ColorPickerMetrics.savedPitch,
      moreOrLessEquals(n(c, 'saved_pitch'), epsilon: pt),
    );
    expect(SavedColors.defaults.length, n(c, 'saved_count'));
    expect(GlassColors.colorPickerAddFill, sameColour(hex(c, 'plus_fill')));
    // Level with the current colour's swatch.
    expect(
      n(c, 'saved_top'),
      moreOrLessEquals(n(c, 'swatch_top'), epsilon: pt),
    );
    final drop = (c['eyedropper'] as List).cast<num>();
    expect(
      ColorPickerMetrics.eyedropperInset,
      moreOrLessEquals((drop[0] + drop[2]) / 2, epsilon: pt),
    );
    expect(
      ColorPickerMetrics.eyedropperCentre,
      moreOrLessEquals((drop[1] + drop[3]) / 2, epsilon: pt),
    );
    expect(ColorPickerMetrics.eyedropperInk, drop[2] - drop[0]);
  });

  test('context menu', () {
    final c = m('context_menu');
    const screen = Size(402, 874);
    const safe = EdgeInsets.only(top: 62, bottom: 34);
    // The scenes' cards: 200 x 120 at x 201 and 110, 360 x 80 at 201,
    // centred at y 362 on screen.
    const cards = {
      'contextmenuuikit': Rect.fromLTWH(101, 302, 200, 120),
      'contextmenuuikitleft': Rect.fromLTWH(10, 302, 200, 120),
      'contextmenuuikitwide': Rect.fromLTWH(21, 322, 360, 80),
    };
    for (final MapEntry(:key, value: card) in cards.entries) {
      final scene = c[key] as Map<String, dynamic>;
      final lifted = (scene['card'] as List).cast<num>();
      final menu = (scene['menu'] as List).cast<num>();
      final got = ContextMenuMetrics.lifted(card, screen, safe);
      expect(got.left, moreOrLessEquals(lifted[0].toDouble(), epsilon: 1));
      expect(got.top, moreOrLessEquals(lifted[1].toDouble(), epsilon: 1));
      expect(got.right, moreOrLessEquals(lifted[2].toDouble(), epsilon: 1));
      expect(got.bottom, moreOrLessEquals(lifted[3].toDouble(), epsilon: 1));
      // Menu: the measured gap under the lifted card, centred on it but
      // kept off the screen's edge.
      expect(
        (menu[1] - lifted[3]).toDouble(),
        moreOrLessEquals(ContextMenuMetrics.gap, epsilon: pt),
        reason: key,
      );
      final width = (menu[2] - menu[0]).toDouble();
      final left = (got.center.dx - width / 2).clamp(
        ContextMenuMetrics.margin,
        screen.width - ContextMenuMetrics.margin - width,
      );
      expect(left, moreOrLessEquals(menu[0].toDouble(), epsilon: 1.5));
      // Over the grey page: the menu's width, and the lifted card's
      // shadow above it (a Gaussian of the card's edge, not offset).
      if (scene['shadow'] case final Map<String, dynamic> shadow) {
        expect(
          ContextMenuMetrics.menuWidth,
          moreOrLessEquals(width, epsilon: 1),
        );
        const a = ContextMenuMetrics.previewShadowColor;
        for (final MapEntry(:key, :value) in shadow.entries) {
          final d = double.parse(key);
          final x = d / (ContextMenuMetrics.previewShadowSigma * math.sqrt2);
          final model = 1 - a.a * 0.5 * _erfc(x);
          expect(
            model,
            moreOrLessEquals((value as num).toDouble(), epsilon: 0.012),
            reason: '$key pt above the card',
          );
        }
      }
    }
    // The dim over a 128 grey and a white page.
    Color over(int v) {
      const d = GlassColors.contextMenuBarrier;
      int ch(double c) => (v * (1 - d.a) + c * 255 * d.a).round();
      return Color.fromARGB(255, ch(d.r), ch(d.g), ch(d.b));
    }

    Map<String, dynamic> scene(String key) => c[key] as Map<String, dynamic>;
    expect(over(128), sameColour(hex(scene('contextmenuuikit'), 'dim')));
    expect(over(255), sameColour(hex(scene('contextmenuuikitwide'), 'dim')));
    // Over black and white stripes the page stays sharp (no blur) and
    // both take the same dim.
    final page = m('context_menu_page');
    expect(n(page, 'edge_spread'), lessThanOrEqualTo(1 / 3));
    expect(over(255), sameColour(hex(page, 'white')));
    expect(over(0), sameColour(hex(page, 'black')));
    // Near the safe area's edges UIKit shifts the lifted card to stay 20
    // inside it: a card centred past the home indicator stops 20 above the
    // safe bottom; a 600-pt card starts 20 below the safe top.
    final bottom = (c['contextmenuuikitbottom']['card'] as List).cast<num>();
    final low = ContextMenuMetrics.lifted(
      const Rect.fromLTWH(101, 742, 200, 120),
      screen,
      safe,
    );
    expect(low.bottom, moreOrLessEquals(bottom[3].toDouble(), epsilon: 1));
    expect(low.top, moreOrLessEquals(bottom[1].toDouble(), epsilon: 1));
    final tall = (c['contextmenuuikittall']['card'] as List).cast<num>();
    final high = ContextMenuMetrics.lifted(
      const Rect.fromLTWH(101, 122, 200, 600),
      screen,
      safe,
    );
    expect(high.top, moreOrLessEquals(tall[1].toDouble(), epsilon: 1.5));
    expect(high.left, moreOrLessEquals(tall[0].toDouble(), epsilon: 1.5));
    expect(high.right, moreOrLessEquals(tall[2].toDouble(), epsilon: 1.5));
  });
}

/// The complementary error function (Abramowitz & Stegun 7.1.26, to 1.5e-7).
double _erfc(double x) {
  final t = 1 / (1 + 0.3275911 * x.abs());
  final y =
      t *
      (0.254829592 +
          t *
              (-0.284496736 +
                  t * (1.421413741 + t * (-1.453152027 + t * 1.061405429)))) *
      math.exp(-x * x);
  return x >= 0 ? y : 2 - y;
}
