import 'package:decision_matrix_sample/decision_matrix.dart';
import 'package:test/test.dart';

void main() {
  // A small, hand-checked example used by several groups.
  //
  // Weights: Cost 3, Comfort 2, Speed 1 (total 6). Ratings are 0 to 10.
  //   Train  6, 8, 7  ->  (18 + 16 + 7) / 6 = 6.8333  ->  68.33
  //   Car    4, 9, 9  ->  (12 + 18 + 9) / 6 = 6.5     ->  65.00
  //   Bus    9, 4, 2  ->  (27 +  8 + 2) / 6 = 6.1667  ->  61.67
  DecisionMatrix example() => DecisionMatrix(
    criteria: const [
      Criterion('Cost', 3),
      Criterion('Comfort', 2),
      Criterion('Speed', 1),
    ],
    options: [
      Option('Train', {'Cost': 6, 'Comfort': 8, 'Speed': 7}),
      Option('Car', {'Cost': 4, 'Comfort': 9, 'Speed': 9}),
      Option('Bus', {'Cost': 9, 'Comfort': 4, 'Speed': 2}),
    ],
  );

  /// Two options rated on one criterion each, for tests about ties and scales.
  DecisionMatrix single(
    List<double> ratings, {
    double min = 0,
    double max = 10,
    double tolerance = 1e-9,
  }) => DecisionMatrix(
    criteria: const [Criterion('Only', 1)],
    options: [
      for (var i = 0; i < ratings.length; i++)
        Option('O$i', {'Only': ratings[i]}),
    ],
    minRating: min,
    maxRating: max,
    tieTolerance: tolerance,
  );

  /// The same matrix with one criterion's weight replaced.
  DecisionMatrix withWeight(
    DecisionMatrix matrix,
    String criterion,
    double weight,
  ) => DecisionMatrix(
    criteria: [
      for (final c in matrix.criteria)
        c.name == criterion ? Criterion(c.name, weight) : c,
    ],
    options: matrix.options,
    minRating: matrix.minRating,
    maxRating: matrix.maxRating,
  );

  group('validation', () {
    test('needs at least one criterion', () {
      expect(
        () => DecisionMatrix(
          criteria: const [],
          options: [Option('A', {}), Option('B', {})],
        ),
        throwsArgumentError,
      );
    });

    test('needs at least two options', () {
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1)],
          options: [
            Option('A', {'Cost': 5}),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects a blank criterion name or option name', () {
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('  ', 1)],
          options: [
            Option('A', {'  ': 5}),
            Option('B', {'  ': 6}),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1)],
          options: [
            Option('', {'Cost': 5}),
            Option('B', {'Cost': 6}),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects a repeated criterion name or option name', () {
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1), Criterion('Cost', 2)],
          options: [
            Option('A', {'Cost': 5}),
            Option('B', {'Cost': 6}),
          ],
        ),
        throwsArgumentError,
      );
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1)],
          options: [
            Option('A', {'Cost': 5}),
            Option('A', {'Cost': 6}),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects a weight that is zero, negative, NaN or infinite', () {
      for (final weight in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => DecisionMatrix(
            criteria: [Criterion('Cost', weight)],
            options: [
              Option('A', {'Cost': 5}),
              Option('B', {'Cost': 6}),
            ],
          ),
          throwsArgumentError,
          reason: 'weight $weight',
        );
      }
    });

    test('rejects a missing rating and names the option and criterion', () {
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1), Criterion('Comfort', 1)],
          options: [
            Option('A', {'Cost': 5, 'Comfort': 5}),
            Option('B', {'Cost': 6}),
          ],
        ),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message,
            'message',
            allOf(contains('"B"'), contains('"Comfort"')),
          ),
        ),
      );
    });

    test('rejects a rating for something that is not a criterion', () {
      expect(
        () => DecisionMatrix(
          criteria: const [Criterion('Cost', 1)],
          options: [
            Option('A', {'Cost': 5, 'Colour': 5}),
            Option('B', {'Cost': 6}),
          ],
        ),
        throwsArgumentError,
      );
    });

    test('rejects ratings outside the scale, NaN and infinity', () {
      for (final rating in [-0.1, 10.1, double.nan, double.infinity]) {
        expect(
          () => DecisionMatrix(
            criteria: const [Criterion('Cost', 1)],
            options: [
              Option('A', {'Cost': rating}),
              Option('B', {'Cost': 5}),
            ],
          ),
          throwsArgumentError,
          reason: 'rating $rating',
        );
      }
    });

    test('accepts ratings exactly at both ends of the scale', () {
      expect(() => single([0, 10]), returnsNormally);
    });

    test('rejects a scale whose ends are equal, reversed or not finite', () {
      expect(() => single([5, 5], min: 5, max: 5), throwsArgumentError);
      expect(() => single([5, 5], min: 10, max: 0), throwsArgumentError);
      expect(() => single([5, 5], max: double.infinity), throwsArgumentError);
    });

    test('rejects a negative or NaN tolerance', () {
      expect(() => single([5, 5], tolerance: -1), throwsArgumentError);
      expect(() => single([5, 5], tolerance: double.nan), throwsArgumentError);
    });

    test('copies its inputs, so later changes to them have no effect', () {
      final criteria = [const Criterion('Cost', 1)];
      final ratings = <String, double>{'Cost': 4};
      final options = [
        Option('A', ratings),
        Option('B', {'Cost': 6}),
      ];
      final matrix = DecisionMatrix(criteria: criteria, options: options);

      ratings['Cost'] = 10;
      criteria.add(const Criterion('Extra', 1));
      options.removeLast();

      expect(matrix.criteria, hasLength(1));
      expect(matrix.options, hasLength(2));
      expect(matrix.score('A'), closeTo(40, 1e-9));
    });

    test('the ratings of an option cannot be changed', () {
      final option = Option('A', {'Cost': 4});
      expect(() => option.ratings['Cost'] = 5, throwsUnsupportedError);
    });
  });

  group('score', () {
    test('the best possible ratings give 100 and the worst give 0', () {
      final matrix = DecisionMatrix(
        criteria: const [Criterion('X', 2), Criterion('Y', 5)],
        options: [
          Option('Best', {'X': 10, 'Y': 10}),
          Option('Worst', {'X': 0, 'Y': 0}),
        ],
      );
      expect(matrix.score('Best'), 100);
      expect(matrix.score('Worst'), 0);
    });

    test('the middle of the scale gives 50', () {
      expect(single([5, 5]).score('O0'), closeTo(50, 1e-9));
    });

    test('matches the hand-checked weighted averages', () {
      final matrix = example();
      expect(matrix.score('Train'), closeTo(68.3333333333, 1e-9));
      expect(matrix.score('Car'), closeTo(65, 1e-9));
      expect(matrix.score('Bus'), closeTo(61.6666666667, 1e-9));
    });

    test('equal weights give the plain average of the ratings', () {
      final matrix = DecisionMatrix(
        criteria: const [
          Criterion('A', 1),
          Criterion('B', 1),
          Criterion('C', 1),
        ],
        options: [
          Option('X', {'A': 3, 'B': 6, 'C': 9}),
          Option('Y', {'A': 0, 'B': 0, 'C': 0}),
        ],
      );
      expect(matrix.score('X'), closeTo(60, 1e-9));
    });

    test('only the ratio between weights matters', () {
      final small = example();
      final large = DecisionMatrix(
        criteria: const [
          Criterion('Cost', 30),
          Criterion('Comfort', 20),
          Criterion('Speed', 10),
        ],
        options: small.options,
      );
      for (final o in small.options) {
        expect(large.score(o.name), closeTo(small.score(o.name), 1e-9));
      }
    });

    test('the order of the criteria does not change a score', () {
      final reordered = DecisionMatrix(
        criteria: const [
          Criterion('Speed', 1),
          Criterion('Cost', 3),
          Criterion('Comfort', 2),
        ],
        options: example().options,
      );
      expect(reordered.score('Train'), closeTo(example().score('Train'), 1e-9));
    });

    test('works on any rating scale', () {
      // 1 to 5: a 3 is the middle, a 5 is the top.
      expect(single([3, 1], min: 1, max: 5).score('O0'), closeTo(50, 1e-9));
      expect(single([5, 1], min: 1, max: 5).score('O0'), closeTo(100, 1e-9));
      // -5 to 5: zero is the middle.
      expect(single([0, 5], min: -5, max: 5).score('O0'), closeTo(50, 1e-9));
      expect(single([-5, 5], min: -5, max: 5).score('O0'), closeTo(0, 1e-9));
    });

    test('never leaves 0 to 100, whatever the rounding does', () {
      // With these weights, (10 * 0.1 + 10 * 0.2 + 10 * 2.3) / 2.6 comes out
      // a hair above 10 in binary floating point, so the raw percentage is
      // 100.00000000000003. The score is held at 100.
      final matrix = DecisionMatrix(
        criteria: const [
          Criterion('A', 0.1),
          Criterion('B', 0.2),
          Criterion('C', 2.3),
        ],
        options: [
          Option('Top', {'A': 10, 'B': 10, 'C': 10}),
          Option('Bottom', {'A': 0, 'B': 0, 'C': 0}),
        ],
      );
      expect(matrix.score('Top'), 100);
      expect(matrix.score('Bottom'), 0);
    });

    test('one criterion: the score is the rating placed on the scale', () {
      final matrix = single([2.5, 7.5]);
      expect(matrix.score('O0'), closeTo(25, 1e-9));
      expect(matrix.score('O1'), closeTo(75, 1e-9));
    });

    test('an unknown option name is an ArgumentError', () {
      expect(() => example().score('Boat'), throwsArgumentError);
    });
  });

  group('contributions', () {
    test('match the hand-checked split of the winner score', () {
      final parts = example().contributions('Train');
      expect(parts['Cost'], closeTo(30, 1e-9)); // 3/6 * 0.6 * 100
      expect(parts['Comfort'], closeTo(26.6666666667, 1e-9)); // 2/6 * 0.8
      expect(parts['Speed'], closeTo(11.6666666667, 1e-9)); // 1/6 * 0.7
    });

    test('add up to the score for every option', () {
      final matrix = example();
      for (final o in matrix.options) {
        final total = matrix
            .contributions(o.name)
            .values
            .fold(0.0, (a, b) => a + b);
        expect(total, closeTo(matrix.score(o.name), 1e-9), reason: o.name);
      }
    });

    test('come back in the order of the criteria', () {
      expect(example().contributions('Car').keys, ['Cost', 'Comfort', 'Speed']);
    });

    test('a criterion rated at the bottom of the scale brings nothing', () {
      final matrix = DecisionMatrix(
        criteria: const [Criterion('A', 1), Criterion('B', 1)],
        options: [
          Option('X', {'A': 0, 'B': 10}),
          Option('Y', {'A': 10, 'B': 0}),
        ],
      );
      final parts = matrix.contributions('X');
      expect(parts['A'], 0);
      expect(parts['B'], closeTo(50, 1e-9));
    });

    test('an unknown option name is an ArgumentError', () {
      expect(() => example().contributions('Boat'), throwsArgumentError);
    });
  });

  group('ranking', () {
    test('orders the options best first with ranks 1, 2, 3', () {
      final ranking = example().ranking;
      expect(ranking.map((r) => r.option.name), ['Train', 'Car', 'Bus']);
      expect(ranking.map((r) => r.rank), [1, 2, 3]);
      expect(ranking.first.score, closeTo(68.3333333333, 1e-9));
    });

    test('does not depend on the order the options were given in', () {
      final shuffled = DecisionMatrix(
        criteria: example().criteria,
        options: example().options.reversed.toList(),
      );
      expect(shuffled.ranking.map((r) => r.option.name), [
        'Train',
        'Car',
        'Bus',
      ]);
    });

    test('tied options share a rank and the next rank is skipped', () {
      final ranking = single([8, 5, 5, 2]).ranking;
      expect(ranking.map((r) => r.option.name), ['O0', 'O1', 'O2', 'O3']);
      expect(ranking.map((r) => r.rank), [1, 2, 2, 4]);
    });

    test('a tie for first gives 1, 1, 3', () {
      final ranking = single([6, 9, 9]).ranking;
      expect(ranking.map((r) => r.rank), [1, 1, 3]);
      expect(ranking.map((r) => r.isLeader), [true, true, false]);
    });

    test('tied options keep the order they were given in', () {
      final ranking = single([5, 5, 8]).ranking;
      expect(ranking.map((r) => r.option.name), ['O2', 'O0', 'O1']);
    });

    test('near-tied options keep their given order, not their noise order', () {
      // O1 scores a hair higher than O0 (by 1e-11 points) but they are tied
      // within the tolerance, so O0 still comes first.
      final ranking = single([5.0, 5.0 + 1e-12]).ranking;
      expect(ranking.map((r) => r.option.name), ['O0', 'O1']);
      expect(ranking.map((r) => r.rank), [1, 1]);
    });

    test('everything tied: all share rank 1', () {
      expect(single([4, 4, 4]).ranking.map((r) => r.rank), [1, 1, 1]);
    });

    test('floating-point noise does not break a tie', () {
      // 0.1 + 0.2 and 0.3 differ by about 5e-17 in binary floating point.
      final noisy = single([0.1 + 0.2, 0.3]);
      expect(noisy.ranking.map((r) => r.rank), [1, 1]);
      final strict = single([0.1 + 0.2, 0.3], tolerance: 0);
      expect(strict.ranking.map((r) => r.rank), [1, 2]);
    });

    test('a wider tolerance groups near-ties from the best score down', () {
      // Scores 70, 69.5, 68: with a tolerance of 1, 69.5 ties the leader and
      // 68 (two points behind it) does not.
      final ranking = single([7, 6.95, 6.8], tolerance: 1).ranking;
      expect(ranking.map((r) => r.rank), [1, 1, 3]);
    });

    test('the list cannot be changed', () {
      expect(() => example().ranking.clear(), throwsUnsupportedError);
    });
  });

  group('leaders and margin', () {
    test('one leader, and the gap to the runner-up', () {
      final matrix = example();
      expect(matrix.leaders.map((o) => o.name), ['Train']);
      expect(matrix.margin, closeTo(3.3333333333, 1e-9));
    });

    test('a tie for first lists every tied option and has no margin', () {
      final matrix = single([3, 9, 9]);
      expect(matrix.leaders.map((o) => o.name), ['O1', 'O2']);
      expect(matrix.margin, 0);
    });

    test('a tie for second does not matter to the margin', () {
      expect(single([9, 4, 4]).margin, closeTo(50, 1e-9));
    });
  });

  group('tippingPoints', () {
    test('lists every weight change that matters, easiest first', () {
      final points = example().tippingPoints();
      expect(
        points.map(
          (p) => (
            p.criterion.name,
            p.challenger.name,
            double.parse(p.weightToFlip.toStringAsFixed(6)),
          ),
        ),
        [
          ('Cost', 'Car', 2.0), // 3 -> 2, down a third
          ('Cost', 'Bus', 4.333333), // 3 -> 13/3, up 44%
          ('Comfort', 'Bus', 1.0), // 2 -> 1, down half
          ('Speed', 'Bus', 0.2), // 1 -> 0.2, down 80%
          ('Comfort', 'Car', 4.0), // 2 -> 4, doubled
          ('Speed', 'Car', 2.0), // 1 -> 2, doubled
        ],
      );
    });

    test('says which way the weight has to go and by how much', () {
      final first = example().tippingPoints().first;
      expect(first.isIncrease, isFalse);
      expect(first.relativeChange, closeTo(1 / 3, 1e-12));

      final second = example().tippingPoints()[1];
      expect(second.isIncrease, isTrue);
      expect(second.relativeChange, closeTo(4 / 9, 1e-12));
    });

    test('at the flip weight the two options score the same', () {
      final matrix = example();
      for (final p in matrix.tippingPoints()) {
        final changed = withWeight(matrix, p.criterion.name, p.weightToFlip);
        expect(
          changed.score('Train'),
          closeTo(changed.score(p.challenger.name), 1e-9),
          reason: '${p.criterion.name} vs ${p.challenger.name}',
        );
      }
    });

    test('just past the nearest flip the winner loses, just short it wins', () {
      final matrix = example();
      final p = matrix.tippingPoints().first;
      final before = withWeight(
        matrix,
        p.criterion.name,
        p.weightToFlip * (p.isIncrease ? 0.999 : 1.001),
      );
      final after = withWeight(
        matrix,
        p.criterion.name,
        p.weightToFlip * (p.isIncrease ? 1.001 : 0.999),
      );
      expect(before.leaders.map((o) => o.name), ['Train']);
      expect(after.leaders.map((o) => o.name), ['Car']);
    });

    test('is empty when two options are tied for first', () {
      expect(single([9, 9, 3]).tippingPoints(), isEmpty);
    });

    test('is empty with a single criterion', () {
      expect(single([9, 3]).tippingPoints(), isEmpty);
    });

    test('is empty when the winner is rated highest on every criterion', () {
      final matrix = DecisionMatrix(
        criteria: const [Criterion('A', 1), Criterion('B', 4)],
        options: [
          Option('Winner', {'A': 9, 'B': 8}),
          Option('Other', {'A': 5, 'B': 8}),
          Option('Last', {'A': 2, 'B': 1}),
        ],
      );
      expect(matrix.leaders.single.name, 'Winner');
      expect(matrix.tippingPoints(), isEmpty);
    });

    test('only lists challengers that could actually overtake', () {
      // "Weak" is behind on both criteria, so no weights could lift it past
      // the winner. Only "Rival" shows up.
      final matrix = DecisionMatrix(
        criteria: const [Criterion('A', 1), Criterion('B', 1)],
        options: [
          Option('Winner', {'A': 9, 'B': 5}),
          Option('Rival', {'A': 3, 'B': 6}),
          Option('Weak', {'A': 1, 'B': 2}),
        ],
      );
      final points = matrix.tippingPoints();
      expect(points, isNotEmpty);
      expect(points.map((p) => p.challenger.name).toSet(), {'Rival'});
    });

    test(
      'skips a criterion where winner and challenger are rated the same',
      () {
        final matrix = DecisionMatrix(
          criteria: const [Criterion('A', 1), Criterion('B', 1)],
          options: [
            Option('Winner', {'A': 9, 'B': 5}),
            Option('Rival', {'A': 3, 'B': 5}),
          ],
        );
        // Only A separates them, and the winner is ahead on it: nothing flips.
        expect(matrix.tippingPoints(), isEmpty);
      },
    );

    test('never reports a weight of zero or less', () {
      final matrix = example();
      for (final p in matrix.tippingPoints()) {
        expect(p.weightToFlip, greaterThan(0));
      }
    });

    test('holds for 300 matrices made from seeds', () {
      var checked = 0;
      for (var seed = 0; seed < 300; seed++) {
        final matrix = _randomMatrix(seed);
        final points = matrix.tippingPoints();
        if (matrix.leaders.length != 1) {
          expect(points, isEmpty, reason: 'seed $seed: a tie has no winner');
          continue;
        }
        if (points.isEmpty) continue;
        checked++;
        final winner = matrix.leaders.single.name;

        // Past every flip point, in its own direction, the winner is no longer
        // the sole leader.
        for (final p in points) {
          final past = withWeight(
            matrix,
            p.criterion.name,
            p.weightToFlip * (p.isIncrease ? 1.0001 : 0.9999),
          );
          final stillWins =
              past.leaders.length == 1 && past.leaders.single.name == winner;
          expect(stillWins, isFalse, reason: 'seed $seed: ${p.criterion.name}');
        }

        // Short of the nearest one, the winner still wins on its own.
        final nearest = points.first;
        final short = withWeight(
          matrix,
          nearest.criterion.name,
          nearest.weightToFlip * (nearest.isIncrease ? 0.9999 : 1.0001),
        );
        expect(short.leaders.map((o) => o.name), [
          winner,
        ], reason: 'seed $seed');

        // The list is sorted easiest first.
        final changes = [for (final p in points) p.relativeChange];
        expect([...changes]..sort(), changes, reason: 'seed $seed');
      }
      expect(
        checked,
        greaterThan(50),
        reason: 'the property must be exercised',
      );
    });
  });

  group('decide', () {
    test('a single leader wins whatever the seed', () {
      final matrix = example();
      for (final seed in [0, 1, -7, 123456789]) {
        expect(matrix.decide(seed: seed).name, 'Train');
      }
    });

    test('a tie is broken the same way every time for the same seed', () {
      final matrix = single([9, 9, 9, 2]);
      for (final seed in [0, 1, 42, -3]) {
        expect(matrix.decide(seed: seed).name, matrix.decide(seed: seed).name);
      }
    });

    test('a tie is only ever broken in favour of a tied option', () {
      final matrix = single([9, 9, 2]);
      for (var seed = 0; seed < 500; seed++) {
        expect(['O0', 'O1'], contains(matrix.decide(seed: seed).name));
      }
    });

    test('over many seeds every tied option is picked about equally often', () {
      final matrix = single([9, 9, 9, 2]);
      final counts = <String, int>{};
      for (var seed = 0; seed < 3000; seed++) {
        counts.update(
          matrix.decide(seed: seed).name,
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
      expect(counts.keys.toSet(), {'O0', 'O1', 'O2'});
      for (final n in counts.values) {
        expect(n, inInclusiveRange(850, 1150)); // 1000 expected
      }
    });
  });

  group('SeededRandom', () {
    test('matches the published sequence of this generator', () {
      // Seed 0 starts the generator at state 1; with no warm-up the outputs
      // are the well-known ones for multiplier 16807, modulus 2^31 - 1.
      final random = SeededRandom(0, warmUp: 0);
      expect(
        [for (var i = 0; i < 5; i++) random.nextRaw()],
        [16807, 282475249, 1622650073, 984943658, 1144108930],
      );
    });

    test('the 10000th output from state 1 is 1043618065', () {
      // The standard check value for this generator.
      final random = SeededRandom(0, warmUp: 0);
      var last = 0;
      for (var i = 0; i < 10000; i++) {
        last = random.nextRaw();
      }
      expect(last, 1043618065);
    });

    test(
      'products stay below 2^53, so the result is the same in a browser',
      () {
        const largestState = 2147483646;
        expect(largestState * 16807, lessThan(9007199254740992));
      },
    );

    test('the same seed gives the same sequence', () {
      final a = SeededRandom(2026);
      final b = SeededRandom(2026);
      expect(
        [for (var i = 0; i < 50; i++) a.nextInt(1000)],
        [for (var i = 0; i < 50; i++) b.nextInt(1000)],
      );
    });

    test('different seeds give different sequences', () {
      final sequences = <String>{};
      for (var seed = 0; seed < 20; seed++) {
        final random = SeededRandom(seed);
        sequences.add(
          [for (var i = 0; i < 5; i++) random.nextInt(1000000)].join(','),
        );
      }
      expect(sequences, hasLength(20));
    });

    test('accepts zero, negative and very large seeds', () {
      for (final seed in [0, -1, -9007199254740991, 9007199254740991]) {
        final random = SeededRandom(seed);
        final value = random.nextInt(10);
        expect(value, inInclusiveRange(0, 9), reason: 'seed $seed');
      }
    });

    test('seeds that differ by the generator period behave the same', () {
      final a = SeededRandom(5);
      final b = SeededRandom(5 + 2147483646);
      expect(a.nextRaw(), b.nextRaw());
    });

    test('the warm-up changes the first outputs', () {
      expect(
        SeededRandom(7, warmUp: 0).nextRaw(),
        isNot(SeededRandom(7).nextRaw()),
      );
      expect(() => SeededRandom(7, warmUp: -1), throwsRangeError);
    });

    test('nextInt(1) is always 0', () {
      final random = SeededRandom(3);
      for (var i = 0; i < 20; i++) {
        expect(random.nextInt(1), 0);
      }
    });

    test(
      'nextInt stays inside its range for small, medium and huge maximums',
      () {
        for (final max in [2, 3, 7, 100, 1500000000, 2147483646]) {
          final random = SeededRandom(max);
          for (var i = 0; i < 300; i++) {
            expect(
              random.nextInt(max),
              inInclusiveRange(0, max - 1),
              reason: 'max $max',
            );
          }
        }
      },
    );

    test('nextInt skips the uneven leftover at the top of the range', () {
      // With a maximum of 1.5 billion, about a third of the raw draws fall in
      // the leftover and must be skipped. Replay the rule by hand and compare.
      const max = 1500000000;
      final random = SeededRandom(11);
      final replay = SeededRandom(11);
      var rawDraws = 0;
      const calls = 200;
      for (var i = 0; i < calls; i++) {
        int expected;
        while (true) {
          final draw = replay.nextRaw() - 1;
          rawDraws++;
          if (draw < max) {
            expected = draw % max;
            break;
          }
        }
        expect(random.nextInt(max), expected);
      }
      expect(rawDraws, greaterThan(calls), reason: 'some draws were skipped');
    });

    test('nextInt rejects a maximum that is out of range', () {
      final random = SeededRandom(1);
      expect(() => random.nextInt(0), throwsRangeError);
      expect(() => random.nextInt(-5), throwsRangeError);
      expect(() => random.nextInt(2147483647), throwsRangeError);
    });

    test('nextInt(6) is spread evenly', () {
      final random = SeededRandom(99);
      final counts = List<int>.filled(6, 0);
      for (var i = 0; i < 6000; i++) {
        counts[random.nextInt(6)]++;
      }
      for (final n in counts) {
        expect(n, inInclusiveRange(850, 1150)); // 1000 expected
      }
    });

    test('pick returns one of the items', () {
      final random = SeededRandom(5);
      const items = ['a', 'b', 'c'];
      for (var i = 0; i < 50; i++) {
        expect(items, contains(random.pick(items)));
      }
    });

    test('pick from one item always returns it, from none is an error', () {
      expect(SeededRandom(5).pick(['only']), 'only');
      expect(() => SeededRandom(5).pick(<int>[]), throwsArgumentError);
    });
  });
}

/// A matrix of 2 to 4 criteria and 2 to 5 options with small whole-number
/// weights and ratings (so ties and flat spots happen), built from a seed.
DecisionMatrix _randomMatrix(int seed) {
  final random = SeededRandom(seed);
  final criteria = [
    for (var i = 0; i < 2 + random.nextInt(3); i++)
      Criterion('C$i', 1.0 + random.nextInt(5)),
  ];
  final options = [
    for (var i = 0; i < 2 + random.nextInt(4); i++)
      Option('O$i', {
        for (final c in criteria) c.name: random.nextInt(11).toDouble(),
      }),
  ];
  return DecisionMatrix(criteria: criteria, options: options);
}
