/// Bugs the stress test already found, so that it goes on past them.
library;

/// Matches a failure's signature to the test in `found/` that reproduces
/// it. Delete an entry when its bug is fixed.
final Map<RegExp, String> knownFailures = {};

/// Whether [signature] is a known failure.
bool isKnown(String signature) =>
    knownFailures.keys.any((k) => k.hasMatch(signature));
