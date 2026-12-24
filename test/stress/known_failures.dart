/// Failures of Flutter's own that the stress test goes on past.
library;

/// Matches a failure's signature and detail to why it is not this
/// package's: each is in Flutter's widgets alone (3.50.3).
final Map<RegExp, String> knownFailures = {
  // The assertion only: a release build closes the new route, as asked.
  RegExp(r"'scope != null'.* at ModalRoute\.willPop"):
      'A barrier tapped in the frame that pushed another route on top.',
  RegExp(r'^Null check .* at RenderViewportBase\.getOffsetToReveal'):
      'Tab from a focused row that is kept alive below the view and has '
      'moved to another index: its layout offset is null.',
  RegExp(r"'_hold == null'"):
      'A tap on a snapping DraggableScrollableSheet as it snaps: its scroll '
      'position (Material sheets only) never lets go of the hold.',
  RegExp(r"_DropdownButtonState|'_dropdownRoute == null'"):
      "Material's dropdown: Enter while its menu is open, or leaving the "
      'tree with the menu open.',
  RegExp(r'widget was:\s+\w+\s+\w+:file:\S+/material_ui-'):
      "A layout inside one of Material's own pickers.",
  RegExp(r'DoubleTapGestureRecognizer\.dispose'):
      "Material's time picker drops its double tap while a tap waits for it.",
};

/// Whether the failure of [signature] and [detail] is a known one.
bool isKnown(String signature, String detail) =>
    knownFailures.keys.any((k) => k.hasMatch(signature) || k.hasMatch(detail));
