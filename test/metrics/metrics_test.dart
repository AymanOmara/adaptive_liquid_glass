import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/button/glass_button_metrics.dart';
import 'package:adaptive_liquid_glass/src/button/system_button_metrics.dart';
import 'package:adaptive_liquid_glass/src/context_menu/context_menu_metrics.dart';
import 'package:adaptive_liquid_glass/src/controls/control_metrics.dart';
import 'package:adaptive_liquid_glass/src/date_picker/date_picker_wheel_metrics.dart';
import 'package:adaptive_liquid_glass/src/full_screen_cover/full_screen_cover_metrics.dart';
import 'package:adaptive_liquid_glass/src/menu/menu_metrics.dart';
import 'package:adaptive_liquid_glass/src/safe_area_bar/bottom_action_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/search/search_metrics.dart';
import 'package:adaptive_liquid_glass/src/sheet/sheet_metrics.dart';
import 'package:adaptive_liquid_glass/src/swipe/swipe_metrics.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/toast/toast_metrics.dart';
import 'package:adaptive_liquid_glass/src/zoom_transition/zoom_transition_metrics.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every fitted spring the metrics classes expose, by name.
final _springs = <String, SpringDescription>{
  'ContextMenu.pressSpring': ContextMenuMetrics.pressSpring,
  'ContextMenu.pressReleaseSpring': ContextMenuMetrics.pressReleaseSpring,
  'ContextMenu.dimSpring': ContextMenuMetrics.dimSpring,
  'ContextMenu.liftSpring': ContextMenuMetrics.liftSpring,
  'ContextMenu.menuSpring': ContextMenuMetrics.menuSpring,
  'ContextMenu.closeLiftSpring': ContextMenuMetrics.closeLiftSpring,
  'ContextMenu.closeDimSpring': ContextMenuMetrics.closeDimSpring,
  'Control.press': ControlMetrics.press,
  'Control.slide': ControlMetrics.slide,
  'FullScreenCover.spring': FullScreenCoverMetrics.spring,
  'Menu.open': MenuMetrics.open,
  'Search.activation': SearchMetrics.activation,
  'Search.hide': SearchMetrics.hide,
  'Sheet.spring': SheetMetrics.spring,
  'Swipe.collapse': SwipeMetrics.collapse,
  'Swipe.bounce': SwipeMetrics.bounce,
  'Swipe.exitSpring': SwipeMetrics.exitSpring,
  'Swipe.spring': SwipeMetrics.spring,
  'TabBar.magnify': TabBarMetrics.magnify,
  'TabBar.light': TabBarMetrics.light,
  'TabBar.dragLight': TabBarMetrics.dragLight,
  'TabBar.lightOff': TabBarMetrics.lightOff,
  'TabBar.wobble': TabBarMetrics.wobble,
  'TabBar.minimize': TabBarMetrics.minimize,
  'TabBar.grow': TabBarMetrics.grow,
  'TabBar.pop': TabBarMetrics.pop,
  'TabBar.arrive': TabBarMetrics.arrive,
  'TabBar.press': TabBarMetrics.press,
  'TabBar.release': TabBarMetrics.release,
  'TabBar.follow': TabBarMetrics.follow,
  'TabBar.travel': TabBarMetrics.travel,
  'TabBar.slide': TabBarMetrics.slide,
  'TabBar.tapSettle': TabBarMetrics.tapSettle,
  'Toast.enter': ToastMetrics.enter,
  'Toast.exit': ToastMetrics.exit,
  'ZoomTransition.spring': ZoomTransitionMetrics.spring,
};

void main() {
  group('fitted springs', () {
    for (final MapEntry(key: name, value: s) in _springs.entries) {
      test('$name is a real, settling spring', () {
        expect(s.mass, greaterThan(0));
        expect(s.stiffness, greaterThan(0));
        expect(s.stiffness.isFinite, isTrue);
        expect(s.damping, greaterThanOrEqualTo(0));
        expect(s.damping.isFinite, isTrue);
        // Every fitted spring comes to rest on its target within 5 s.
        final sim = SpringSimulation(s, 0, 1, 0);
        expect(sim.x(5), closeTo(1, 0.01), reason: name);
      });
    }
  });

  group('ContextMenuMetrics.pressed', () {
    final delay = ContextMenuMetrics.pressDelay.inMicroseconds / 1e6;

    test('rests at 1 until the press delay', () {
      expect(ContextMenuMetrics.pressed(-1), 1);
      expect(ContextMenuMetrics.pressed(0), 1);
      expect(ContextMenuMetrics.pressed(delay), 1);
      expect(ContextMenuMetrics.pressedVelocity(0), 0);
      expect(ContextMenuMetrics.pressedVelocity(delay), 0);
    });

    test('grows steadily toward pressGrow without passing it', () {
      var last = 1.0;
      for (var t = delay; t < 6; t += 1 / 60) {
        final v = ContextMenuMetrics.pressed(t);
        expect(v, greaterThanOrEqualTo(last - 1e-12));
        expect(v, lessThanOrEqualTo(ContextMenuMetrics.pressGrow + 1e-9));
        last = v;
      }
      expect(last, closeTo(ContextMenuMetrics.pressGrow, 1e-3));
    });

    test('is still growing when the lift interrupts it', () {
      final lift = ContextMenuMetrics.pressLift.inMicroseconds / 1e6;
      expect(ContextMenuMetrics.pressed(lift), greaterThan(1.03));
      expect(ContextMenuMetrics.pressedVelocity(lift), greaterThan(0));
    });

    test('velocity is the slope of the scale', () {
      const h = 1e-5;
      for (final t in [0.3, 0.5, 0.8, 1.2]) {
        final slope =
            (ContextMenuMetrics.pressed(t + h) -
                ContextMenuMetrics.pressed(t - h)) /
            (2 * h);
        expect(
          ContextMenuMetrics.pressedVelocity(t),
          closeTo(slope, 1e-4),
          reason: 't = $t',
        );
      }
    });

    test('the timings are in order', () {
      expect(
        ContextMenuMetrics.pressDelay,
        lessThan(ContextMenuMetrics.pressRecognize),
      );
      expect(
        ContextMenuMetrics.pressRecognize,
        lessThan(ContextMenuMetrics.pressLift),
      );
    });
  });

  group('ContextMenuMetrics.previewShadow', () {
    test('full opacity keeps the measured colour', () {
      expect(
        ContextMenuMetrics.previewShadow().color,
        ContextMenuMetrics.previewShadowColor,
      );
    });

    test('opacity is clamped to 0..1', () {
      expect(ContextMenuMetrics.previewShadow(opacity: -1).color.a, 0);
      expect(
        ContextMenuMetrics.previewShadow(opacity: 3).color.a,
        closeTo(ContextMenuMetrics.previewShadowColor.a, 1e-9),
      );
      expect(
        ContextMenuMetrics.previewShadow(opacity: 0.5).color.a,
        closeTo(ContextMenuMetrics.previewShadowColor.a / 2, 1e-3),
      );
    });

    test('the blur stays fixed on screen as the item scales', () {
      for (final scale in [0.5, 1.0, 1.13, 2.0]) {
        expect(
          ContextMenuMetrics.previewShadow(scale: scale).blurSigma * scale,
          moreOrLessEquals(
            ContextMenuMetrics.previewShadowSigma,
            epsilon: 1e-6,
          ),
          reason: 'scale $scale',
        );
      }
    });

    test('zero and negative scales stay finite', () {
      for (final scale in [0.0, -1.0]) {
        final s = ContextMenuMetrics.previewShadow(scale: scale);
        expect(s.blurRadius.isFinite, isTrue);
        expect(s.blurRadius, greaterThanOrEqualTo(0));
      }
    });
  });

  group('ContextMenuMetrics.lifted', () {
    const screen = Size(402, 874);
    const safe = EdgeInsets.only(top: 62, bottom: 34);

    test('a small card grows by lift about its centre', () {
      const card = Rect.fromLTWH(101, 300, 200, 120);
      final r = ContextMenuMetrics.lifted(card, screen, safe);
      expect(r.width, closeTo(200 * ContextMenuMetrics.lift, 1e-9));
      expect(r.height, closeTo(120 * ContextMenuMetrics.lift, 1e-9));
      expect(r.center.dx, closeTo(card.center.dx, 1e-9));
      expect(r.center.dy, closeTo(card.center.dy, 1e-9));
    });

    test('a card near the side is kept inside the margin', () {
      const card = Rect.fromLTWH(0, 300, 200, 120);
      final r = ContextMenuMetrics.lifted(card, screen, safe);
      expect(r.left, ContextMenuMetrics.margin);
    });

    test('a card wider than the margins is not shrunk', () {
      const card = Rect.fromLTWH(0, 300, 400, 80);
      final r = ContextMenuMetrics.lifted(card, screen, safe);
      expect(r.width, 400);
      expect(r.center.dx, closeTo(screen.width / 2, 1e-9));
    });

    test('stays inside the vertical safe area', () {
      for (final top in [0.0, 400.0, 800.0]) {
        final card = Rect.fromLTWH(101, top, 200, 120);
        final r = ContextMenuMetrics.lifted(card, screen, safe);
        expect(
          r.top,
          greaterThanOrEqualTo(safe.top + ContextMenuMetrics.safeMargin),
        );
        expect(
          r.bottom,
          lessThanOrEqualTo(
            screen.height - safe.bottom - ContextMenuMetrics.safeMargin + 1e-9,
          ),
        );
      }
    });

    test('a tall card leaves room for the menu', () {
      const card = Rect.fromLTWH(51, 100, 300, 700);
      final r = ContextMenuMetrics.lifted(card, screen, safe);
      final room =
          screen.height - safe.vertical - 2 * ContextMenuMetrics.safeMargin;
      expect(
        r.height,
        lessThanOrEqualTo(room - ContextMenuMetrics.tallPreviewMenuRoom + 1e-9),
      );
      expect(r.top, safe.top + ContextMenuMetrics.safeMargin);
    });

    test('an empty card does not divide by zero', () {
      final r = ContextMenuMetrics.lifted(
        const Rect.fromLTWH(100, 300, 0, 0),
        screen,
        safe,
      );
      expect(r.width, 0);
      expect(r.height, 0);
      expect(r.left.isFinite && r.top.isFinite, isTrue);
    });

    test('a screen with no room still gives a finite rect', () {
      final r = ContextMenuMetrics.lifted(
        const Rect.fromLTWH(0, 0, 50, 50),
        const Size(20, 30),
      );
      expect(r.left.isFinite && r.top.isFinite, isTrue);
      expect(r.width.isFinite && r.height.isFinite, isTrue);
    });
  });

  group('SystemButtonMetrics.forSize', () {
    test('plain ignores the control size', () {
      for (final size in GlassControlSize.values) {
        final m = SystemButtonMetrics.forSize(
          size,
          style: GlassButtonStyle.plain,
        );
        expect(m.height, glassButtonMetrics(GlassControlSize.regular).height);
        expect(m.padding, 0);
      }
    });

    test('bordered styles pad by size; borderless has none', () {
      const expected = {
        GlassControlSize.mini: 10.0,
        GlassControlSize.small: 10.0,
        GlassControlSize.regular: 12.0,
        GlassControlSize.large: 20.0,
        GlassControlSize.extraLarge: 20.0,
      };
      for (final size in GlassControlSize.values) {
        for (final style in [
          GlassButtonStyle.bordered,
          GlassButtonStyle.borderedProminent,
        ]) {
          final m = SystemButtonMetrics.forSize(size, style: style);
          expect(m.padding, expected[size], reason: '$style $size');
          expect(m.height, glassButtonMetrics(size).height);
        }
        expect(
          SystemButtonMetrics.forSize(
            size,
            style: GlassButtonStyle.borderless,
          ).padding,
          0,
        );
      }
    });

    test('keeps the glass metrics apart from padding', () {
      final glass = glassButtonMetrics(GlassControlSize.large);
      final m = SystemButtonMetrics.forSize(
        GlassControlSize.large,
        style: GlassButtonStyle.bordered,
      );
      expect(m.fontSize, glass.fontSize);
      expect(m.iconSize, glass.iconSize);
      expect(m.iconOnlyHeight, glass.iconOnlyHeight);
      expect(m.cornerRadius, glass.cornerRadius);
    });

    test('tinted fills are translucent, darker mode a little stronger', () {
      expect(
        SystemButtonMetrics.tintedFillOpacityLight,
        inExclusiveRange(0, 1),
      );
      expect(SystemButtonMetrics.tintedFillOpacityDark, inExclusiveRange(0, 1));
      expect(
        SystemButtonMetrics.tintedFillOpacityDark,
        greaterThan(SystemButtonMetrics.tintedFillOpacityLight),
      );
    });
  });

  group('SpringCurve', () {
    test('runs from exactly 0 to exactly 1', () {
      for (final curve in [
        ZoomTransitionMetrics.curve,
        ZoomTransitionMetrics.reverseCurve,
      ]) {
        expect(curve.transform(0), 0);
        expect(curve.transform(1), 1);
      }
    });

    test('a critically damped curve never passes 1', () {
      final curve = SpringCurve(
        const SpringDescription(mass: 1, stiffness: 246.74, damping: 31.42),
        const Duration(milliseconds: 500),
      );
      for (var t = 0.0; t <= 1; t += 0.01) {
        expect(curve.transform(t), lessThanOrEqualTo(1 + 1e-9));
      }
    });
  });

  group('geometry tables', () {
    test('time wheel columns are in reading order inside the surface', () {
      const surface = 320.0;
      final rows = [
        [
          DatePickerWheelMetrics.time12HourEnd,
          DatePickerWheelMetrics.time12MinuteStart,
          DatePickerWheelMetrics.time12PeriodStart,
        ],
        [
          DatePickerWheelMetrics.time24HourEnd,
          DatePickerWheelMetrics.time24MinuteStart,
        ],
        [
          DatePickerWheelMetrics.dateTimeDateEnd,
          DatePickerWheelMetrics.dateTimeHourEnd,
          DatePickerWheelMetrics.dateTimeMinuteStart,
          DatePickerWheelMetrics.dateTimePeriodStart,
        ],
      ];
      for (final row in rows) {
        for (var i = 0; i < row.length; i++) {
          expect(row[i], inExclusiveRange(0, surface));
          if (i > 0) expect(row[i], greaterThan(row[i - 1]));
        }
      }
    });

    test('date wheel columns fit the surface', () {
      expect(
        DatePickerWheelMetrics.monthWidth +
            DatePickerWheelMetrics.dayWidth +
            DatePickerWheelMetrics.yearWidth,
        lessThanOrEqualTo(320),
      );
    });

    test('bottom action bar insets are non-negative', () {
      for (final v in [
        BottomActionBarMetrics.edgeInset,
        BottomActionBarMetrics.topInset,
        BottomActionBarMetrics.bottomInset,
        BottomActionBarMetrics.gap,
      ]) {
        expect(v, greaterThanOrEqualTo(0));
      }
    });

    test('button metrics grow with size', () {
      double prev = 0;
      for (final size in GlassControlSize.values) {
        final m = glassButtonMetrics(size);
        expect(m.height, greaterThanOrEqualTo(prev));
        expect(m.fontSize, greaterThan(0));
        expect(m.cornerRadius, lessThanOrEqualTo(m.height / 2 + 1e-9));
        prev = m.height;
      }
      expect(prev, greaterThan(0));
    });
  });
}
