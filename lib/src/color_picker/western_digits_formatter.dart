import 'package:flutter/services.dart';

/// Turns the Arabic-Indic and Persian digits an Arabic or Persian keyboard
/// types into 0 to 9, so the colour picker's fields can read them.
/// Internal.
class WesternDigitsFormatter extends TextInputFormatter {
  /// Creates the formatter.
  const WesternDigitsFormatter();

  static final RegExp _digits = RegExp('[\u0660-\u0669\u06F0-\u06F9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(
    // One code unit for one, so the selection stays where it is. Both
    // blocks start on a multiple of 16: the low four bits are the digit.
    text: newValue.text.replaceAllMapped(
      _digits,
      (m) => '${m[0]!.codeUnitAt(0) & 0xF}',
    ),
  );
}
