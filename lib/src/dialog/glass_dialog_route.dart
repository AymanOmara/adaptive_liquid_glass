import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/cupertino_l10n.dart';
import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_page_text.dart';
import 'glass_dialog_action.dart';
import 'glass_dialog_card.dart';

/// The modal route of [showGlassAlert] and [showGlassConfirmationDialog]
/// (and of `showGlassActionSheet`): the card in the middle of the
/// screen, scaling in.
class GlassDialogRoute extends PopupRoute<GlassDialogAction> {
  /// Creates the route.
  GlassDialogRoute({
    required this.actions,
    required this.confirmation,
    this.title,
    this.message,
    this.messageSpan,
    this.icon,
    this.content,
    this.platformOrder = false,
    this.dismissible,
    this.mode,
    this.capturedThemes,
    this.barrierLabel,
  });

  /// See [GlassDialogCard.title].
  final String? title;

  /// See [GlassDialogCard.message].
  final String? message;

  /// See [GlassDialogCard.messageSpan].
  final InlineSpan? messageSpan;

  /// See [GlassDialogCard.icon].
  final Widget? icon;

  /// See [GlassDialogCard.content].
  final Widget? content;

  /// See [GlassDialogCard.platformOrder].
  final bool platformOrder;

  /// Whether a tap outside closes the card; null takes the default
  /// below.
  final bool? dismissible;

  /// See [GlassDialogCard.actions].
  final List<GlassDialogAction> actions;

  /// See [GlassDialogCard.confirmation].
  final bool confirmation;

  /// The rendering path.
  final GlassRenderMode? mode;

  /// Themes captured from the presenting context, wrapped around the page
  /// so it draws in the caller's appearance; null uses the navigator's.
  final CapturedThemes? capturedThemes;

  @override
  final String? barrierLabel;

  /// A confirmation dialog closes on a tap outside (its cancel action);
  /// an alert only through its buttons, as on iOS, unless [dismissible]
  /// says otherwise.
  @override
  bool get barrierDismissible => dismissible ?? confirmation;

  /// SwiftUI dims the page behind an alert (20%), not behind a
  /// confirmation dialog.
  @override
  Color get barrierColor =>
      confirmation ? GlassColors.transparent : GlassColors.sheetBarrier;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  /// Keeps the content's state (what was typed) when the card starts or
  /// stops scrolling as a whole.
  final GlobalKey _contentKey = GlobalKey();

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = iosPageText(
      // Centred in the safe area, as SwiftUI's (y 451 on iPhone 17 Pro),
      // and above the keyboard while a field in it is being typed in.
      Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: Center(
            // Screen readers announce the alert and keep to it.
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: cupertinoL10n(context).alertDialogLabel,
              child: GlassDialogCard(
                title: title,
                message: message,
                messageSpan: messageSpan,
                icon: icon,
                content: content == null
                    ? null
                    : KeyedSubtree(key: _contentKey, child: content!),
                platformOrder: platformOrder,
                actions: actions,
                confirmation: confirmation,
                mode: mode,
                onAction: (a) => Navigator.of(context).pop(a),
              ),
            ),
          ),
        ),
      ),
    );
    return capturedThemes?.wrap(page) ?? page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduce Motion: fade without scaling.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curve = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    return FadeTransition(
      opacity: curve,
      child: ScaleTransition(
        scale: Tween(begin: 1.1, end: 1.0).animate(curve),
        child: child,
      ),
    );
  }
}
