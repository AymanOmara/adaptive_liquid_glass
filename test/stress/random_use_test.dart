@Timeout(Duration(hours: 2))
library;

import 'package:flutter_test/flutter_test.dart';

import 'known_failures.dart';
import 'stress_driver.dart';

/// Random use of a random mix of the package's components.
///
/// ```sh
/// flutter test test/stress                        # the fixed seeds
/// flutter test test/stress/random_use_test.dart \
///   --dart-define=STRESS_SEEDS=300 --dart-define=STRESS_STEPS=120
/// flutter test test/stress/random_use_test.dart \
///   --dart-define=STRESS_FROM=42 --dart-define=STRESS_SEEDS=1
/// ```
///
/// A failure prints its seed and the fewest steps that still show it.
/// `STRESS_KNOWN=true` also reports the bugs in `known_failures.dart`.
const _from = int.fromEnvironment('STRESS_FROM', defaultValue: 1);
const _seeds = int.fromEnvironment('STRESS_SEEDS', defaultValue: 12);
const _steps = int.fromEnvironment('STRESS_STEPS', defaultValue: 60);
const _known = bool.fromEnvironment('STRESS_KNOWN');

/// The message and the frames that are the package's.
String _brief(String detail) {
  final lines = detail.split('\n');
  return [
    ...lines.take(30),
    ...lines
        .skip(30)
        .where((l) => l.contains('adaptive_liquid_glass/'))
        .take(12),
  ].join('\n');
}

/// What earlier seeds of this process reported: once each is enough.
final _reported = <String>{};

void main() {
  setUpAll(loadRealFonts);

  for (var seed = _from; seed < _from + _seeds; seed++) {
    testWidgets('random use, seed $seed', (t) async {
      final platform = platformFor(seed);
      final run = StressRun(
        t,
        platform,
        ignore: (s, detail) =>
            _reported.contains(s) || (!_known && isKnown(s, detail)),
      );
      final steps = stepsFor(seed, _steps);
      final reports = <String>[];
      while (reports.length < 8) {
        final failure = await run.run(steps);
        if (failure == null) break;
        final fewest = await shrink(
          run,
          steps.take(failure.at + 1).toList(),
          failure.signature,
        );
        _reported.add(failure.signature);
        reports.add(
          'SEED $seed (${platform.name}), step ${failure.at}\n'
          'SIGNATURE ${failure.signature}\n'
          'STEPS (${fewest.length})\n${fewest.join('\n')}\n'
          'DETAIL\n${_brief(failure.detail)}\nEND',
        );
      }
      if (reports.isNotEmpty) fail(reports.join('\n'));
    });
  }
}
