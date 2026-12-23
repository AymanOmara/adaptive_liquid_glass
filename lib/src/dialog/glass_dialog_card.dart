import 'package:cupertino_ui/cupertino_ui.dart';

import '../button/glass_button_role.dart';
import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../core/ios_text.dart';
import '../group/glass_group.dart';
import '../liquid_glass.dart';
import 'dialog_metrics.dart';
import 'glass_dialog_action.dart';
import 'glass_dialog_button.dart';

/// The glass card of an alert or a confirmation dialog, laid out as
/// SwiftUI's.
///
/// An alert ([confirmation] false) has a leading semibold title, a
/// secondary message and, for two actions, the buttons side by side. A
/// confirmation dialog has a centred secondary title and its buttons
/// stacked (its title regular, in the label colour, as SwiftUI's). A
/// confirmation dialog with a message lays its text out as the alert's
/// (measured from SwiftUI iOS 26.4).
///
/// An [icon] sits above the title, aligned with the text; a [content]
/// widget comes under the text, across the buttons' width. Neither is
/// part of SwiftUI's alert, so their spacing reuses the text's.
class GlassDialogCard extends StatelessWidget {
  /// Creates the card.
  const GlassDialogCard({
    super.key,
    required this.actions,
    required this.onAction,
    required this.confirmation,
    this.title,
    this.message,
    this.messageSpan,
    this.icon,
    this.content,
    this.platformOrder = false,
    this.mode,
  });

  /// The card's title.
  final String? title;

  /// The alert's message.
  final String? message;

  /// A rich message in [message]'s place, in its style and spacing (any
  /// style in the span merges over it).
  final InlineSpan? messageSpan;

  /// A widget above the title.
  final Widget? icon;

  /// A widget under the title and message.
  final Widget? content;

  /// The buttons, in order.
  final List<GlassDialogAction> actions;

  /// Moves a [GlassButtonRole.cancel] action to iOS's place: leading when
  /// two buttons sit side by side, last when they stack.
  final bool platformOrder;

  /// Called with the tapped action.
  final ValueChanged<GlassDialogAction> onAction;

  /// A confirmation dialog rather than an alert.
  final bool confirmation;

  /// The rendering path.
  final GlassRenderMode? mode;

  @override
  Widget build(BuildContext context) {
    Color resolve(Color c) => CupertinoDynamicColor.resolve(c, context);
    final secondary = resolve(GlassColors.secondaryLabel);
    final title = this.title;
    final messageSpan = this.messageSpan;
    // Whether a message (plain or rich) is shown.
    final message = this.message ?? (messageSpan == null ? null : '');
    final icon = this.icon;
    final content = this.content;
    final scale =
        MediaQuery.textScalerOf(context).scale(DialogMetrics.titleSize) /
        DialogMetrics.titleSize;
    // At the accessibility sizes an alert stacks its buttons, as iOS's.
    final side =
        !confirmation &&
        actions.length == 2 &&
        scale < DialogMetrics.stackedButtonsTextScale;
    var ordered = actions;
    if (platformOrder) {
      final cancel = [
        for (final a in actions)
          if (a.role == GlassButtonRole.cancel) a,
      ];
      final rest = [
        for (final a in actions)
          if (a.role != GlassButtonRole.cancel) a,
      ];
      ordered = side ? [...cancel, ...rest] : [...rest, ...cancel];
    }
    final buttons = [
      for (final a in ordered)
        GlassDialogButton(
          action: a,
          emphasised: confirmation,
          onTap: () => onAction(a),
        ),
    ];
    final alertText = !confirmation || message != null;
    // At larger Dynamic Type the buttons grow too, so the whole card
    // scrolls, as it does over the keyboard, with a content widget (whose
    // height is not known here) or with more buttons than fit the screen
    // (below); otherwise only its text does.
    final mustScroll =
        content != null ||
        scale > 1 ||
        MediaQuery.viewInsetsOf(context).bottom > 0;
    // The card's height without its text and content, which give way.
    final rows = side ? 1 : ordered.length;
    final fixedHeight =
        DialogMetrics.titleTop +
        DialogMetrics.buttonsGap +
        rows * DialogMetrics.buttonHeight +
        (rows - 1) * DialogMetrics.buttonSpacing +
        DialogMetrics.padding;
    final text = Padding(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: alertText ? DialogMetrics.textInset : 0,
      ),
      child: Column(
        crossAxisAlignment: alertText
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            IconTheme.merge(
              data: IconThemeData(color: resolve(GlassColors.label)),
              child: icon,
            ),
            if (title != null || message != null)
              const SizedBox(height: DialogMetrics.messageGap),
          ],
          if (title != null)
            Text(
              title,
              textAlign: alertText ? TextAlign.start : TextAlign.center,
              style: IOSText.style(
                DialogMetrics.titleSize,
                weight: alertText ? FontWeight.w600 : FontWeight.w400,
                color: resolve(GlassColors.label),
              ),
            ),
          if (title != null && message != null)
            const SizedBox(height: DialogMetrics.messageGap),
          if (message != null)
            Text.rich(
              messageSpan ?? TextSpan(text: message),
              textAlign: alertText ? TextAlign.start : TextAlign.center,
              style: IOSText.style(
                DialogMetrics.messageSize,
                color: secondary,
              ).copyWith(height: 22 / DialogMetrics.messageSize),
              // UIKit adds line spacing below each line, not above the
              // first.
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
              ),
            ),
        ],
      ),
    );
    Widget card(bool scrollsWhole) => GlassGroup(
      mode: mode,
      child: LiquidGlass(
        mode: mode,
        shape: const GlassShape.rect(DialogMetrics.cornerRadius),
        adaptiveForeground: false,
        padding: const EdgeInsets.fromLTRB(
          DialogMetrics.padding,
          DialogMetrics.titleTop,
          DialogMetrics.padding,
          DialogMetrics.padding,
        ),
        child: _scrollable(
          scrollsWhole,
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null || message != null || icon != null) ...[
                // A long text scrolls between its fixed gaps, keeping the
                // buttons on screen, as UIKit's alert does; at larger
                // Dynamic Type the whole card scrolls instead.
                if (scrollsWhole)
                  text
                else
                  Flexible(child: SingleChildScrollView(child: text)),
                // Under a message, UIKit's line spacing below its last
                // line adds to the gap.
                SizedBox(
                  height:
                      (content != null
                          ? DialogMetrics.messageGap
                          : DialogMetrics.buttonsGap) +
                      (message != null
                          ? DialogMetrics.messageButtonsGap -
                                DialogMetrics.buttonsGap
                          : 0),
                ),
              ],
              if (content != null) ...[
                content,
                const SizedBox(height: DialogMetrics.buttonsGap),
              ],
              if (side)
                Row(
                  children: [
                    Expanded(child: buttons[0]),
                    const SizedBox(width: DialogMetrics.buttonSpacing),
                    Expanded(child: buttons[1]),
                  ],
                )
              else
                for (var i = 0; i < buttons.length; i++) ...[
                  if (i > 0)
                    const SizedBox(height: DialogMetrics.buttonSpacing),
                  buttons[i],
                ],
            ],
          ),
        ),
      ),
    );
    final sized = LayoutBuilder(
      builder: (context, constraints) =>
          card(mustScroll || fixedHeight > constraints.maxHeight),
    );
    return SizedBox(
      width: confirmation
          ? DialogMetrics.dialogWidth
          : DialogMetrics.alertWidth,
      // A confirmation dialog floats on a wide, soft shadow; an alert's
      // is lost in its dimmed backdrop.
      child: confirmation
          ? DecoratedBox(
              decoration: const ShapeDecoration(
                shape: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(DialogMetrics.cornerRadius),
                  ),
                ),
                shadows: [
                  BoxShadow(
                    color: GlassColors.dialogShadow,
                    blurRadius: DialogMetrics.shadowBlur,
                  ),
                ],
              ),
              child: sized,
            )
          : sized,
    );
  }

  /// At larger Dynamic Type the card's text and buttons scroll when they
  /// outgrow the screen, as an iOS alert's do. At the default sizes only
  /// the text scrolls.
  static Widget _scrollable(bool scrolls, Widget child) =>
      scrolls ? SingleChildScrollView(child: child) : child;
}
