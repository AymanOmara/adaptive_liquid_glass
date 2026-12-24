import 'package:flutter/widgets.dart';

/// Calls [onDispose] when it leaves the tree for good (not when a
/// [GlobalKey] moves it).
class DisposeListener extends StatefulWidget {
  /// Watches [child]'s place in the tree.
  const DisposeListener({
    super.key,
    required this.onDispose,
    required this.child,
  });

  /// Called while the tree is locked: put off anything that builds.
  final VoidCallback onDispose;

  /// The content.
  final Widget child;

  @override
  State<DisposeListener> createState() => _DisposeListenerState();
}

class _DisposeListenerState extends State<DisposeListener> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
