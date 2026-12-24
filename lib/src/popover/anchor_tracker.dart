import 'package:flutter/widgets.dart';

/// Builds what hangs from an anchor, and builds it again after the window
/// changes (a rotation, a resize, the keyboard), once [measure] has found
/// where the anchor is now.
class AnchorTracker extends StatefulWidget {
  /// Creates the tracker.
  const AnchorTracker({
    super.key,
    required this.measure,
    required this.builder,
  });

  /// Measures the anchor again; runs after the frame that laid it out anew.
  final VoidCallback measure;

  /// Builds by the anchor as it was last measured.
  final WidgetBuilder builder;

  @override
  State<AnchorTracker> createState() => _AnchorTrackerState();
}

class _AnchorTrackerState extends State<AnchorTracker>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(widget.measure);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
