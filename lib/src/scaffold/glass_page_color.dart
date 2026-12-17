import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Tells the enclosing [GlassScaffold]'s scroll edges which colour this
/// page paints, so they fade to it rather than the scaffold's background.
///
/// iOS 26's scroll edges (under the navigation bar, above the tab bar) fade
/// scrolling content into the page. A page that paints its own background
/// (a tinted page, a [GlassForm] on the grouped background) differs from
/// the scaffold's, and a fade to the scaffold's colour shows as a band
/// across it. [GlassForm] reports its background itself; wrap any other
/// page that paints one:
///
/// ```dart
/// GlassPageColor(
///   color: green,
///   child: ColoredBox(color: green, child: ListView(...)),
/// )
/// ```
///
/// When several are mounted, the last one with tickers enabled wins, so a
/// page kept alive offstage (with [TickerMode] off) does not.
class GlassPageColor extends StatefulWidget {
  /// Reports [color] as the page colour while mounted.
  const GlassPageColor({super.key, required this.color, required this.child});

  /// The colour the page paints.
  final Color color;

  /// The page.
  final Widget child;

  /// The page colour reported under [context]'s [GlassPageColorHost], if
  /// any.
  static Color? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_PageColorScope>()
      ?.notifier
      ?.value;

  @override
  State<GlassPageColor> createState() => _GlassPageColorState();
}

class _GlassPageColorState extends State<GlassPageColor> {
  _PageColors? _host;
  bool _active = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = context
        .getInheritedWidgetOfExactType<_PageColorScope>()
        ?.notifier;
    final active = TickerMode.valuesOf(context).enabled;
    if (host != _host) {
      _host?.remove(this);
      _host = host;
      _active = active;
      if (active) host?.put(this, widget.color);
    } else if (active != _active) {
      _active = active;
      active ? host?.put(this, widget.color) : host?.remove(this);
    }
  }

  @override
  void didUpdateWidget(GlassPageColor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_active && widget.color != oldWidget.color) {
      _host?.put(this, widget.color);
    }
  }

  @override
  void dispose() {
    _host?.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Collects the [GlassPageColor]s below it; [GlassPageColor.maybeOf]
/// below it reads the current one. [GlassScaffold] puts one around its
/// page and bars.
class GlassPageColorHost extends StatefulWidget {
  /// Hosts page colours for [child].
  const GlassPageColorHost({super.key, required this.child});

  /// The page and its bars.
  final Widget child;

  @override
  State<GlassPageColorHost> createState() => _GlassPageColorHostState();
}

class _GlassPageColorHostState extends State<GlassPageColorHost> {
  final _colors = _PageColors();

  @override
  void dispose() {
    _colors.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _PageColorScope(notifier: _colors, child: widget.child);
}

class _PageColorScope extends InheritedNotifier<_PageColors> {
  const _PageColorScope({required super.notifier, required super.child});
}

/// The reporters in mount order; the last one's colour is the value.
/// Reporters change during build, so listeners hear after the frame.
class _PageColors extends ChangeNotifier implements ValueListenable<Color?> {
  final _byOwner = <Object, Color>{};
  bool _scheduled = false;
  bool _disposed = false;

  @override
  Color? get value => _byOwner.isEmpty ? null : _byOwner.values.last;

  void put(Object owner, Color color) {
    if (_byOwner[owner] == color) return;
    final before = value;
    _byOwner[owner] = color;
    if (value != before) _notifyLater();
  }

  void remove(Object owner) {
    final before = value;
    if (_byOwner.remove(owner) != null && value != before) _notifyLater();
  }

  void _notifyLater() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!_disposed) notifyListeners();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
