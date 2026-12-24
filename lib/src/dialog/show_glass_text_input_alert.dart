import 'package:flutter/services.dart'
    show
        LengthLimitingTextInputFormatter,
        TextCapitalization,
        TextInputAction,
        TextInputFormatter;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show DefaultMaterialLocalizations, MaterialLocalizations;

import '../button/glass_button_role.dart';
import '../core/glass_render_mode.dart';
import '../text_field/glass_text_field.dart';
import 'alert_scrolling_content.dart';
import 'glass_alert_action_order.dart';
import 'glass_dialog_action.dart';
import 'show_glass_alert.dart';

/// One text field in a [showGlassTextInputAlert].
///
/// ```dart
/// const GlassAlertTextField(
///   placeholder: 'Count',
///   initialValue: '33',
///   keyboardType: TextInputType.number,
///   maxLength: 5,
/// )
/// ```
@immutable
class GlassAlertTextField {
  /// A field with an optional [placeholder] and starting [initialValue].
  const GlassAlertTextField({
    this.placeholder,
    this.initialValue = '',
    this.keyboardType,
    this.maxLength,
    this.maxLines = 1,
    this.obscureText = false,
    this.textCapitalization = TextCapitalization.none,
    this.autocorrect = true,
    this.inputFormatters,
    this.semanticLabel,
  }) : assert(maxLength == null || maxLength > 0, 'maxLength must be > 0'),
       assert(maxLines > 0, 'maxLines must be > 0');

  /// Grey text shown while the field is empty.
  final String? placeholder;

  /// The text the field starts with, selected so typing replaces it.
  final String initialValue;

  /// The keyboard, such as [TextInputType.number].
  final TextInputType? keyboardType;

  /// The most characters the field takes. Null means no limit.
  final int? maxLength;

  /// Lines the field shows before it scrolls; more than 1 for longer text,
  /// such as the words of a zikr.
  final int maxLines;

  /// Hides what is typed, for a passcode.
  final bool obscureText;

  /// Whether the keyboard starts words or sentences in capitals.
  final TextCapitalization textCapitalization;

  /// Whether the keyboard suggests corrections.
  final bool autocorrect;

  /// Extra formatters, such as `FilteringTextInputFormatter.digitsOnly`.
  final List<TextInputFormatter>? inputFormatters;

  /// What VoiceOver and TalkBack call the field. Defaults to
  /// [placeholder].
  final String? semanticLabel;
}

/// Shows an alert with one or more text fields, like UIAlertController's
/// text fields on iOS and an [AlertDialog] with text fields elsewhere,
/// and completes with what was typed: one string per field, or null when
/// it was cancelled or dismissed.
///
/// [confirmLabel] (default OK) stays greyed out until [canConfirm]
/// accepts the values; without [canConfirm] it waits until every field
/// has something other than spaces in it. Return on the last field's
/// keyboard confirms too, when it may.
///
/// ```dart
/// final values = await showGlassTextInputAlert(
///   context: context,
///   title: 'Your own zikr',
///   fields: const [
///     GlassAlertTextField(placeholder: 'Words', maxLines: 3),
///     GlassAlertTextField(
///       placeholder: 'Repeat',
///       keyboardType: TextInputType.number,
///       maxLength: 4,
///     ),
///   ],
///   confirmLabel: 'Add',
///   canConfirm: (v) => v[0].trim().isNotEmpty && int.tryParse(v[1]) != null,
/// );
/// ```
///
/// For a single field, [showGlassTextPrompt] returns the string itself.
/// [message], [icon], [barrierDismissible], [useRootNavigator] and [mode]
/// are [showGlassAlert]'s.
Future<List<String>?> showGlassTextInputAlert({
  required BuildContext context,
  required String title,
  required List<GlassAlertTextField> fields,
  String? message,
  Widget? icon,
  String? confirmLabel,
  String? cancelLabel,
  bool Function(List<String> values)? canConfirm,
  bool destructive = false,
  bool? barrierDismissible,
  bool useRootNavigator = true,
  GlassRenderMode? mode,
}) async {
  assert(fields.isNotEmpty, 'A text input alert needs at least one field.');
  final l10n =
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ??
      const DefaultMaterialLocalizations();
  final accepts = canConfirm ?? _allFilled;
  final values = [for (final f in fields) f.initialValue];
  // Disposed by the fields' state once the alert has gone, because the
  // buttons still listen while it animates away.
  final valid = ValueNotifier<bool>(accepts(values));
  final confirm = GlassDialogAction(
    label: confirmLabel ?? l10n.okButtonLabel,
    role: destructive ? GlassButtonRole.destructive : GlassButtonRole.none,
    enabled: valid,
  );
  final cancel = GlassDialogAction(
    label: cancelLabel ?? l10n.cancelButtonLabel,
    role: GlassButtonRole.cancel,
  );
  final chosen = await showGlassAlert(
    context: context,
    title: title,
    message: message,
    icon: icon,
    actions: [cancel, confirm],
    actionOrder: GlassAlertActionOrder.platform,
    barrierDismissible: barrierDismissible ?? false,
    useRootNavigator: useRootNavigator,
    mode: mode,
    content: AlertScrollingContent(
      child: _AlertFields(
        fields: fields,
        values: values,
        valid: valid,
        accepts: accepts,
        confirm: confirm,
        mode: mode,
      ),
    ),
  );
  if (!identical(chosen, confirm)) return null;
  return List.unmodifiable(values);
}

/// [showGlassTextInputAlert] with one field: completes with what was
/// typed, or null when cancelled.
///
/// ```dart
/// final name = await showGlassTextPrompt(
///   context: context,
///   title: 'Rename',
///   initialValue: list.name,
///   maxLength: 40,
///   confirmLabel: 'Save',
/// );
/// ```
///
/// [canConfirm] defaults to "not empty or spaces".
Future<String?> showGlassTextPrompt({
  required BuildContext context,
  required String title,
  String? message,
  Widget? icon,
  String? placeholder,
  String initialValue = '',
  TextInputType? keyboardType,
  int? maxLength,
  int maxLines = 1,
  bool obscureText = false,
  TextCapitalization textCapitalization = TextCapitalization.none,
  List<TextInputFormatter>? inputFormatters,
  String? confirmLabel,
  String? cancelLabel,
  bool Function(String value)? canConfirm,
  bool destructive = false,
  bool? barrierDismissible,
  bool useRootNavigator = true,
  GlassRenderMode? mode,
}) async {
  final values = await showGlassTextInputAlert(
    context: context,
    title: title,
    message: message,
    icon: icon,
    fields: [
      GlassAlertTextField(
        placeholder: placeholder,
        initialValue: initialValue,
        keyboardType: keyboardType,
        maxLength: maxLength,
        maxLines: maxLines,
        obscureText: obscureText,
        textCapitalization: textCapitalization,
        inputFormatters: inputFormatters,
      ),
    ],
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    canConfirm: canConfirm == null ? null : (v) => canConfirm(v.single),
    destructive: destructive,
    barrierDismissible: barrierDismissible,
    useRootNavigator: useRootNavigator,
    mode: mode,
  );
  return values?.single;
}

bool _allFilled(List<String> values) =>
    values.every((v) => v.trim().isNotEmpty);

class _AlertFields extends StatefulWidget {
  const _AlertFields({
    required this.fields,
    required this.values,
    required this.valid,
    required this.accepts,
    required this.confirm,
    required this.mode,
  });

  final List<GlassAlertTextField> fields;
  final List<String> values;
  final ValueNotifier<bool> valid;
  final bool Function(List<String>) accepts;
  final GlassDialogAction confirm;
  final GlassRenderMode? mode;

  @override
  State<_AlertFields> createState() => _AlertFieldsState();
}

class _AlertFieldsState extends State<_AlertFields> {
  late final List<TextEditingController> _controllers = [
    for (var i = 0; i < widget.fields.length; i++)
      TextEditingController(text: widget.fields[i].initialValue)
        ..selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.fields[i].initialValue.length,
        )
        // A listener, not onChanged, so the clear button counts too.
        ..addListener(() => _changed(i)),
  ];
  late final List<FocusNode> _focus = [
    for (final _ in widget.fields) FocusNode(),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    widget.valid.dispose();
    super.dispose();
  }

  void _changed(int i) {
    final text = _controllers[i].text;
    if (widget.values[i] == text) return;
    widget.values[i] = text;
    widget.valid.value = widget.accepts(widget.values);
  }

  void _submitted(int i) {
    if (i < _focus.length - 1) {
      _focus[i + 1].requestFocus();
    } else if (widget.valid.value &&
        // A second Return while the alert closes must not pop the page.
        (ModalRoute.isCurrentOf(context) ?? true)) {
      Navigator.of(context).pop(widget.confirm);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = widget.fields;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < fields.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          GlassTextField(
            controller: _controllers[i],
            focusNode: _focus[i],
            autofocus: i == 0,
            placeholder: fields[i].placeholder,
            keyboardType: fields[i].keyboardType,
            maxLines: fields[i].obscureText ? 1 : fields[i].maxLines,
            obscureText: fields[i].obscureText,
            textCapitalization: fields[i].textCapitalization,
            autocorrect: fields[i].autocorrect,
            textInputAction: fields[i].maxLines > 1
                ? TextInputAction.newline
                : i < fields.length - 1
                ? TextInputAction.next
                : TextInputAction.done,
            inputFormatters: [
              if (fields[i].maxLength case final max?)
                LengthLimitingTextInputFormatter(max),
              ...?fields[i].inputFormatters,
            ],
            semanticLabel: fields[i].semanticLabel ?? fields[i].placeholder,
            clearButton: !fields[i].obscureText && fields[i].maxLines == 1,
            mode: widget.mode,
            onSubmitted: (_) => _submitted(i),
          ),
        ],
      ],
    );
  }
}
