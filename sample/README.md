# Decision matrix (sample module)

A small, dependency-free Dart package that scores options against weighted criteria.
It is a pure function of its inputs: no storage, no network, no clock, no global random numbers.

Think of "which way to travel", "which offer to take" or "which feature to build first". A naive version
adds up the ratings and shows the top number, so a near-tie looks like a clear win, a tie is settled by
whichever option happens to be first in the list, and nobody can tell how much of the answer depends on
guessed weights. This module keeps those things honest:

- **A score from 0 to 100 on any rating scale.** The weighted average rating is placed on the scale you give it
  (1 to 5, 0 to 10, -5 to 5), and rounding can never push a score outside 0 to 100.
- **Only the ratio between weights matters.** Weights of 3 and 1 mean the same as 30 and 10.
- **Ties are shown, not hidden.** Options with equal scores share a rank (1, 1, 3). Floating-point noise does not
  break a tie, and tied options keep the order they were given in.
- **Explains itself.** `contributions` splits a score into the points each criterion brought in; the parts add up
  to the score.
- **Says how fragile a win is.** `tippingPoints` lists, easiest first, the weight changes that would make the
  winner lose: "if Cost mattered a third less, the Car would catch up". Because two options are always scored
  with the same total weight, their scores cross at exactly one weight and it has a closed form, so there is no
  searching. A test checks the result on 300 generated matrices.
- **Breaks a tie fairly and repeatably.** `decide(seed: ...)` returns the winner; on a tie it picks one of the tied
  options with a seeded generator. The same matrix and seed always give the same option, and over many seeds each
  tied option is equally likely (draws that would favour small numbers are skipped, so there is no modulo bias).
- **Same answer on every device.** The generator is the classic "minimal standard" one (multiplier 16807,
  modulus 2^31 - 1). Its products stay below 2^53, so it gives identical numbers on the Dart VM, in a browser and
  in compiled apps. Dart's own seeded `Random` is not promised to do that. It is for choosing between a few options,
  not for security.
- **Bad input is refused, not guessed at.** No criteria, fewer than two options, a blank or repeated name, a weight
  that is not a number above zero, a missing or unknown rating, or a rating outside the scale all throw an
  `ArgumentError` that says which one.

Written fresh for this showcase. It is generic, uses no product data and is not code from DecideMate.

## Use

```dart
import 'package:decision_matrix_sample/decision_matrix.dart';

final matrix = DecisionMatrix(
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
); // ratings from 0 to 10 unless you pass minRating and maxRating

for (final r in matrix.ranking) {
  print('${r.rank}. ${r.option.name}  ${r.score.toStringAsFixed(1)}');
}
// 1. Train  68.3
// 2. Car  65.0
// 3. Bus  61.7

print(matrix.margin);                    // 3.33...  points ahead of the runner-up
print(matrix.contributions('Train'));    // {Cost: 30.0, Comfort: 26.67, Speed: 11.67}

final fragile = matrix.tippingPoints().first;
print('${fragile.criterion.name} would have to go '
    '${fragile.isIncrease ? 'up' : 'down'} to ${fragile.weightToFlip} '
    'for ${fragile.challenger.name} to catch up');
// Cost would have to go down to 2.0 for Car to catch up

// A tie is settled by the seed, the same way every time:
final lunch = DecisionMatrix(
  criteria: const [Criterion('Taste', 1)],
  options: [
    Option('Pizza', {'Taste': 8}),
    Option('Tacos', {'Taste': 8}),
    Option('Soup', {'Taste': 5}),
  ],
);
print(lunch.leaders.map((o) => o.name)); // (Pizza, Tacos)
print(lunch.decide(seed: 42).name);      // Tacos, every time for seed 42
```

## Test

Dart 3.8 or newer:

```bash
dart pub get
dart test
```

## Files

| File | What it is |
|---|---|
| `lib/decision_matrix.dart` | `DecisionMatrix`, `Criterion`, `Option`, `RankedOption`, `TippingPoint`, `SeededRandom` |
| `test/decision_matrix_test.dart` | 71 tests: input checks, scores by hand and on other scales, contributions, ranking and ties, margin, tipping points (hand-checked list plus a 300-matrix property check), tie-breaking, and the generator (published check values, range, evenness, skipped draws) |
| `pubspec.yaml` | Package definition; the only dependency is `test`, for development |
| `analysis_options.yaml` | Strict analyzer settings |
