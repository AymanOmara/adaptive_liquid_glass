/// Failures of Flutter's own that the stress test goes on past.
library;

/// Matches a failure's signature to why it is not this package's. Each was
/// reproduced with Flutter's widgets alone (3.50.3).
final Map<RegExp, String> knownFailures = {
  // The assertion only: a release build closes the new route, as asked.
  RegExp(r"'scope != null'.* at ModalRoute\.willPop"):
      'A barrier tapped in the frame that pushed another route on top.',
  RegExp(r'^Null check .* at RenderViewportBase\.getOffsetToReveal'):
      'Tab from a focused row that is kept alive below the view and has '
      'moved to another index: its layout offset is null.',
};

/// Whether [signature] is a known failure.
bool isKnown(String signature) =>
    knownFailures.keys.any((k) => k.hasMatch(signature));
