import 'dart:convert';

import 'package:adaptive_liquid_glass/src/core/glass_constants.dart';
import 'package:adaptive_liquid_glass/src/core/glass_json.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

final _base = GlassConstants.standard.regular;

const _knots = [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8];

void main() {
  group('number', () {
    test('reads a double', () {
      expect(GlassJson.number({'a': 1.5}, 'a', 9), 1.5);
    });

    test('reads an int as a double', () {
      final v = GlassJson.number({'a': 2}, 'a', 9);
      expect(v, 2.0);
      expect(v, isA<double>());
    });

    test('falls back when the key is absent', () {
      expect(GlassJson.number({}, 'a', 9), 9);
    });

    test('falls back when the value is null', () {
      expect(GlassJson.number({'a': null}, 'a', 9), 9);
    });

    test('keeps zero and negative values', () {
      expect(GlassJson.number({'a': 0}, 'a', 9), 0);
      expect(GlassJson.number({'a': -0.25}, 'a', 9), -0.25);
    });

    test('throws on a wrong type rather than guessing', () {
      expect(
        () => GlassJson.number({'a': '1.5'}, 'a', 9),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => GlassJson.number({'a': true}, 'a', 9),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('knots', () {
    test('reads nine numbers, ints included', () {
      final k = GlassJson.knots(
        {
          'k': [0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 1],
        },
        'k',
        _knots,
      );
      expect(k, [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 1.0]);
      expect(k.last, isA<double>());
    });

    test('the result cannot be changed', () {
      final k = GlassJson.knots({'k': List<double>.of(_knots)}, 'k', _knots);
      expect(() => k[0] = 5, throwsUnsupportedError);
    });

    test('falls back when absent or null', () {
      expect(GlassJson.knots({}, 'k', _knots), same(_knots));
      expect(GlassJson.knots({'k': null}, 'k', _knots), same(_knots));
    });

    test('falls back on an empty list', () {
      expect(GlassJson.knots({'k': <Object?>[]}, 'k', _knots), same(_knots));
    });

    test('falls back on the wrong length', () {
      expect(
        GlassJson.knots({'k': _knots.sublist(0, 8)}, 'k', _knots),
        same(_knots),
      );
      expect(
        GlassJson.knots(
          {
            'k': [..._knots, 1.0],
          },
          'k',
          _knots,
        ),
        same(_knots),
      );
    });

    test('falls back when an entry is not a number', () {
      final bad = <Object?>[..._knots.sublist(0, 8), '1'];
      expect(GlassJson.knots({'k': bad}, 'k', _knots), same(_knots));
      final hole = <Object?>[..._knots.sublist(0, 8), null];
      expect(GlassJson.knots({'k': hole}, 'k', _knots), same(_knots));
    });

    test('falls back when the value is not a list', () {
      expect(GlassJson.knots({'k': 0.5}, 'k', _knots), same(_knots));
      expect(GlassJson.knots({'k': '0,1'}, 'k', _knots), same(_knots));
      expect(GlassJson.knots({'k': {}}, 'k', _knots), same(_knots));
    });
  });

  group('color', () {
    const fallback = Color(0xFF123456);

    test('falls back when absent or null', () {
      expect(GlassJson.color({}, 'c', fallback), fallback);
      expect(GlassJson.color({'c': null}, 'c', fallback), fallback);
    });

    test('reads #RRGGBB with or without the hash, any case', () {
      expect(
        GlassJson.color({'c': '#FF8000'}, 'c', fallback),
        const Color(0xFFFF8000),
      );
      expect(
        GlassJson.color({'c': 'ff8000'}, 'c', fallback),
        const Color(0xFFFF8000),
      );
    });

    test('drops alpha from #AARRGGBB and ints', () {
      expect(
        GlassJson.color({'c': '#80FF8000'}, 'c', fallback),
        const Color(0xFFFF8000),
      );
      expect(
        GlassJson.color({'c': 0x00FF8000}, 'c', fallback),
        const Color(0xFFFF8000),
      );
      expect(GlassJson.color({'c': 0}, 'c', fallback), const Color(0xFF000000));
    });

    test('rejects other string lengths', () {
      for (final v in ['', '#', '#FFF', '#FF800', '#FF80000', '#FF8000000']) {
        expect(
          () => GlassJson.color({'c': v}, 'c', fallback),
          throwsFormatException,
          reason: v,
        );
      }
    });

    test('rejects non-hex digits', () {
      expect(
        () => GlassJson.color({'c': '#GG0000'}, 'c', fallback),
        throwsFormatException,
      );
    });

    test('rejects wrong types, naming the key', () {
      for (final v in <Object>[
        1.5,
        true,
        <int>[255, 0, 0],
        <String, int>{},
      ]) {
        expect(
          () => GlassJson.color({'tint': v}, 'tint', fallback),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'message',
              startsWith('tint:'),
            ),
          ),
          reason: '$v',
        );
      }
    });
  });

  group('hex', () {
    test('writes upper-case #RRGGBB, zero-padded', () {
      expect(GlassJson.hex(const Color(0xFFFF8000)), '#FF8000');
      expect(GlassJson.hex(const Color(0xFF00000A)), '#00000A');
      expect(GlassJson.hex(const Color(0xFF000000)), '#000000');
    });

    test('drops alpha', () {
      expect(GlassJson.hex(const Color(0x00FFFFFF)), '#FFFFFF');
    });

    test('round-trips through color', () {
      for (final c in const [
        Color(0xFF000000),
        Color(0xFFFFFFFF),
        Color(0xFF0A0B0C),
        Color(0xFFABCDEF),
      ]) {
        expect(
          GlassJson.color(
            {'c': GlassJson.hex(c)},
            'c',
            const Color(0x00000000),
          ),
          c,
        );
      }
    });
  });

  group('equals', () {
    test('empty maps are equal', () {
      expect(GlassJson.equals({}, {}), isTrue);
    });

    test('compares lists by contents', () {
      expect(
        GlassJson.equals(
          {
            'k': [1.0, 2.0],
          },
          {
            'k': [1.0, 2.0],
          },
        ),
        isTrue,
      );
      expect(
        GlassJson.equals(
          {
            'k': [1.0, 2.0],
          },
          {
            'k': [2.0, 1.0],
          },
        ),
        isFalse,
      );
    });

    test('differs on a missing, extra or changed key', () {
      expect(GlassJson.equals({'a': 1}, {'b': 1}), isFalse);
      expect(GlassJson.equals({'a': 1}, {'a': 1, 'b': 2}), isFalse);
      expect(GlassJson.equals({'a': 1}, {'a': 2}), isFalse);
    });

    test('a key holding null differs from an absent key', () {
      expect(GlassJson.equals({'a': null}, {'b': null}), isFalse);
    });

    test('a list never equals a non-list', () {
      expect(
        GlassJson.equals(
          {
            'a': [1],
          },
          {'a': 1},
        ),
        isFalse,
      );
      expect(
        GlassJson.equals(
          {'a': 1},
          {
            'a': [1],
          },
        ),
        isFalse,
      );
    });

    test('compares nested maps by contents', () {
      Map<String, Object?> of(int b) => {
        'a': {
          'b': b,
          'c': [1, 2],
        },
      };
      expect(GlassJson.equals(of(1), of(1)), isTrue);
      expect(GlassJson.equals(of(1), of(2)), isFalse);
    });

    test('survives a JSON round-trip', () {
      final a = _base.toJson();
      final b = (jsonDecode(jsonEncode(a)) as Map).cast<String, Object?>();
      expect(GlassJson.equals(a, b), isTrue);
    });
  });

  group('variant', () {
    test('missing key gives the base', () {
      expect(GlassJson.variant({}, 'regular', _base), _base);
    });

    test('null value gives the base', () {
      expect(GlassJson.variant({'regular': null}, 'regular', _base), _base);
    });

    test('an empty map gives the base', () {
      expect(
        GlassJson.variant({'regular': <String, Object?>{}}, 'regular', _base),
        _base,
      );
    });

    test('present keys override, the rest come from the base', () {
      final v = GlassJson.variant(
        {
          'regular': {'blurSigma': 7, 'toneKnots': _knots},
        },
        'regular',
        _base,
      );
      expect(v.blurSigma, 7);
      expect(v.blurSigma, isNot(_base.blurSigma));
      expect(v.toneKnots, _knots);
      expect(v.rimMix, _base.rimMix);
      expect(v.tintStrength, _base.tintStrength);
    });

    test('a malformed knot list keeps the base knots', () {
      final v = GlassJson.variant(
        {
          'regular': {'toneKnots': <double>[]},
        },
        'regular',
        _base,
      );
      expect(v.toneKnots, _base.toneKnots);
    });

    test('round-trips through toJson', () {
      final j = {'regular': _base.toJson()};
      expect(
        GlassJson.variant(j, 'regular', GlassConstants.standard.clearDark),
        _base,
      );
    });

    test('a non-map value throws', () {
      expect(
        () => GlassJson.variant({'regular': 3}, 'regular', _base),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
