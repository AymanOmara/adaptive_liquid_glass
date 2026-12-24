import 'package:flutter/widgets.dart';

/// Alert content that a Material alert scrolls together with its title and
/// message: text fields, which a keyboard on a short screen would otherwise
/// leave a few pixels of room.
class AlertScrollingContent extends StatelessWidget {
  /// Marks [child].
  const AlertScrollingContent({super.key, required this.child});

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
