/// A weighted decision matrix: rate every option on every criterion, say how
/// much each criterion matters, and get a ranked, explainable result.
///
/// * [DecisionMatrix.score] turns the weighted average rating into a number
///   from 0 to 100, whatever rating scale is used.
/// * [DecisionMatrix.ranking] orders the options; options whose scores are
///   equal share a rank (1, 1, 3, ...) instead of one being picked silently.
/// * [DecisionMatrix.contributions] explains a score: how many of its points
///   each criterion brought in.
/// * [DecisionMatrix.tippingPoints] answers "how wrong could my weights be
///   before the winner changes?".
/// * [DecisionMatrix.decide] breaks a tie with a seeded, unbiased pick, so the
///   same inputs and seed give the same answer on every device.
///
/// Everything here is a pure function of its inputs: no clock, no storage, no
/// global random numbers. Written for a decision-helper app, but it knows
/// nothing about any app.
library;

/// One thing the options are judged on, with how much it matters.
///
/// Only the ratio between weights matters: weights of 3 and 1 mean the same as
/// weights of 30 and 10.
final class Criterion {
  const Criterion(this.name, this.weight);

  /// Unique, not blank.
  final String name;

  /// Greater than zero and finite.
  final double weight;
}

/// One thing to choose, with a rating for every criterion.
final class Option {
  /// [ratings] maps each criterion name to this option's rating for it. The map
  /// is copied, so changing it afterwards has no effect.
  Option(this.name, Map<String, double> ratings)
    : ratings = Map.unmodifiable(ratings);

  /// Unique, not blank.
  final String name;

  /// Criterion name -> rating, within the matrix's rating scale.
  final Map<String, double> ratings;
}

/// An option with its score and rank.
final class RankedOption {
  const RankedOption({
    required this.option,
    required this.score,
    required this.rank,
  });

  final Option option;

  /// 0 to 100.
  final double score;

  /// 1 for the best option. Options with equal scores share a rank and the
  /// next rank is skipped: 1, 1, 3.
  final int rank;

  bool get isLeader => rank == 1;
}

/// A weight change that would stop the current winner winning.
final class TippingPoint {
  const TippingPoint({
    required this.criterion,
    required this.challenger,
    required this.weightToFlip,
  });

  /// The criterion whose weight would have to change.
  final Criterion criterion;

  /// The option that would draw level with the winner at [weightToFlip] and
  /// beat it with any weight further in the same direction.
  final Option challenger;

  /// The weight at which the winner and [challenger] have the same score, with
  /// every other weight left as it is. Always greater than zero.
  final double weightToFlip;

  /// True when the weight has to go up, false when it has to go down.
  bool get isIncrease => weightToFlip > criterion.weight;

  /// How far the weight has to move, as a fraction of its current value:
  /// 0.5 means "50 percent higher or lower". Small values mean a fragile win.
  double get relativeChange =>
      (weightToFlip - criterion.weight).abs() / criterion.weight;
}

/// Options rated against weighted criteria. Immutable once built.
final class DecisionMatrix {
  /// Throws [ArgumentError] when the input is not usable: no criteria, fewer
  /// than two options, a blank or repeated name, a weight that is not a finite
  /// number above zero, a rating that is missing, unknown, not finite or
  /// outside [minRating] to [maxRating].
  ///
  /// [tieTolerance] is how many score points (on the 0 to 100 scale) two
  /// options may differ by and still count as tied. The default only absorbs
  /// floating-point noise.
  DecisionMatrix({
    required List<Criterion> criteria,
    required List<Option> options,
    this.minRating = 0,
    this.maxRating = 10,
    this.tieTolerance = 1e-9,
  }) : criteria = List.unmodifiable(criteria),
       options = List.unmodifiable(options) {
    _validate();
  }

  final List<Criterion> criteria;
  final List<Option> options;

  /// The lowest and highest rating an option can get on a criterion.
  final double minRating;
  final double maxRating;

  final double tieTolerance;

  late final double _totalWeight = criteria.fold(
    0.0,
    (sum, c) => sum + c.weight,
  );

  /// All options, best first. Tied options keep the order they were given in.
  late final List<RankedOption> ranking = _rank();

  /// Every option tied for first place: one option, or more when it is a tie.
  List<Option> get leaders => [
    for (final r in ranking)
      if (r.isLeader) r.option,
  ];

  /// How many score points the leader is ahead of the next option; 0 when two
  /// or more options are tied for first.
  double get margin =>
      leaders.length > 1 ? 0 : ranking[0].score - ranking[1].score;

  /// The score of the option called [optionName], from 0 to 100: the weighted
  /// average rating, placed on the rating scale.
  double score(String optionName) => _score(_option(optionName));

  /// How many of [optionName]'s score points each criterion brought in, in the
  /// order of [criteria]. The values add up to the score.
  Map<String, double> contributions(String optionName) {
    final option = _option(optionName);
    final span = maxRating - minRating;
    return {
      for (final c in criteria)
        c.name:
            c.weight /
            _totalWeight *
            (option.ratings[c.name]! - minRating) /
            span *
            100,
    };
  }

  /// The weight changes that would dethrone the winner, easiest first.
  ///
  /// For each criterion and each other option this finds the weight at which
  /// that option draws level with the winner, leaving every other weight alone.
  /// Because both options are scored with the same total weight, the scores
  /// cross at exactly one point and it has a closed form, so there is no
  /// searching and no iteration.
  ///
  /// Empty when there is no single winner (a tie has nothing to dethrone) or
  /// when no weight change at all could change the result, which is the case
  /// when the winner is rated at least as high as everyone else on every
  /// criterion. Criteria that cannot matter (the winner and the challenger are
  /// rated the same) are skipped.
  List<TippingPoint> tippingPoints() {
    final lead = leaders;
    if (lead.length != 1) return const [];
    final winner = lead.single;

    final found = <({TippingPoint point, int criterion, int option})>[];
    for (var o = 0; o < options.length; o++) {
      final challenger = options[o];
      if (identical(challenger, winner)) continue;
      for (var c = 0; c < criteria.length; c++) {
        final criterion = criteria[c];
        // winner minus challenger, summed over every criterion except this one.
        var rest = 0.0;
        for (final other in criteria) {
          if (other.name == criterion.name) continue;
          rest +=
              other.weight *
              (winner.ratings[other.name]! - challenger.ratings[other.name]!);
        }
        final slope =
            winner.ratings[criterion.name]! -
            challenger.ratings[criterion.name]!;
        if (slope == 0) continue;
        final weightToFlip = -rest / slope;
        if (!weightToFlip.isFinite || weightToFlip <= 0) continue;
        found.add((
          point: TippingPoint(
            criterion: criterion,
            challenger: challenger,
            weightToFlip: weightToFlip,
          ),
          criterion: c,
          option: o,
        ));
      }
    }
    found.sort((a, b) {
      final byChange = a.point.relativeChange.compareTo(b.point.relativeChange);
      if (byChange != 0) return byChange;
      final byCriterion = a.criterion.compareTo(b.criterion);
      return byCriterion != 0 ? byCriterion : a.option.compareTo(b.option);
    });
    return [for (final f in found) f.point];
  }

  /// The winner. When two or more options are tied for first, picks one of them
  /// with a [SeededRandom] built from [seed]: the same matrix and seed always
  /// give the same option, and every tied option is equally likely over many
  /// seeds. With a single leader the seed is not used.
  Option decide({required int seed}) {
    final lead = leaders;
    return lead.length == 1 ? lead.single : SeededRandom(seed).pick(lead);
  }

  Option _option(String name) {
    for (final option in options) {
      if (option.name == name) return option;
    }
    throw ArgumentError.value(name, 'optionName', 'unknown option');
  }

  double _score(Option option) {
    var sum = 0.0;
    for (final c in criteria) {
      sum += c.weight * option.ratings[c.name]!;
    }
    final mean = sum / _totalWeight;
    final percent = (mean - minRating) / (maxRating - minRating) * 100;
    // Rounding can land a hair outside the range; a score never does.
    return percent.clamp(0.0, 100.0).toDouble();
  }

  List<RankedOption> _rank() {
    final scores = [for (final o in options) _score(o)];
    final order = List<int>.generate(options.length, (i) => i)
      ..sort((a, b) {
        final byScore = scores[b].compareTo(scores[a]);
        return byScore != 0 ? byScore : a.compareTo(b);
      });

    // A group is every option within the tolerance of the group's best score.
    final groups = <List<int>>[];
    var lead = double.nan;
    for (final i in order) {
      if (groups.isEmpty || lead - scores[i] > tieTolerance) {
        groups.add([i]);
        lead = scores[i];
      } else {
        groups.last.add(i);
      }
    }

    final ranked = <RankedOption>[];
    for (final group in groups) {
      group.sort(); // tied options keep the order they were given in
      final rank = ranked.length + 1;
      for (final i in group) {
        ranked.add(
          RankedOption(option: options[i], score: scores[i], rank: rank),
        );
      }
    }
    return List.unmodifiable(ranked);
  }

  void _validate() {
    if (!minRating.isFinite || !maxRating.isFinite || minRating >= maxRating) {
      throw ArgumentError(
        'minRating must be below maxRating, and both must be finite '
        '(got $minRating and $maxRating)',
      );
    }
    if (!tieTolerance.isFinite || tieTolerance < 0) {
      throw ArgumentError.value(
        tieTolerance,
        'tieTolerance',
        'must be a finite number, zero or more',
      );
    }
    if (criteria.isEmpty) {
      throw ArgumentError('at least one criterion is needed');
    }
    if (options.length < 2) {
      throw ArgumentError('at least two options are needed to compare');
    }

    final criterionNames = <String>{};
    for (final c in criteria) {
      if (c.name.trim().isEmpty) {
        throw ArgumentError('a criterion name must not be blank');
      }
      if (!criterionNames.add(c.name)) {
        throw ArgumentError('criterion "${c.name}" appears more than once');
      }
      if (!c.weight.isFinite || c.weight <= 0) {
        throw ArgumentError(
          'the weight of "${c.name}" must be a finite number above zero '
          '(got ${c.weight})',
        );
      }
    }

    final optionNames = <String>{};
    for (final option in options) {
      if (option.name.trim().isEmpty) {
        throw ArgumentError('an option name must not be blank');
      }
      if (!optionNames.add(option.name)) {
        throw ArgumentError('option "${option.name}" appears more than once');
      }
      for (final name in criterionNames) {
        if (!option.ratings.containsKey(name)) {
          throw ArgumentError(
            'option "${option.name}" has no rating for "$name"',
          );
        }
      }
      for (final entry in option.ratings.entries) {
        if (!criterionNames.contains(entry.key)) {
          throw ArgumentError(
            'option "${option.name}" rates "${entry.key}", '
            'which is not a criterion',
          );
        }
        final rating = entry.value;
        if (!rating.isFinite || rating < minRating || rating > maxRating) {
          throw ArgumentError(
            'the rating of "${option.name}" for "${entry.key}" must be '
            'between $minRating and $maxRating (got $rating)',
          );
        }
      }
    }
  }
}

/// A small, seeded, platform-independent random number generator, used to
/// break ties fairly.
///
/// Dart's own seeded `Random` is not promised to give the same numbers on every
/// platform or SDK version. This is the classic "minimal standard" generator
/// (multiplier 16807, modulus 2^31 - 1), whose intermediate products stay below
/// 2^53, so it gives identical results on the Dart VM, in the browser and in
/// compiled apps.
///
/// It is for picking between a few options, not for security.
final class SeededRandom {
  /// Any [seed] is fine, including zero and negative numbers. Seeds that differ
  /// by a multiple of 2147483646 give the same sequence.
  ///
  /// The first [warmUp] outputs are thrown away, because the first outputs of
  /// this kind of generator for neighbouring seeds are closely related.
  SeededRandom(int seed, {int warmUp = 8}) : _state = seed % _count + 1 {
    RangeError.checkNotNegative(warmUp, 'warmUp');
    for (var i = 0; i < warmUp; i++) {
      nextRaw();
    }
  }

  static const int _modulus = 2147483647;
  static const int _multiplier = 16807;
  static const int _count = _modulus - 1;

  int _state;

  /// The next raw output, from 1 to 2147483646.
  int nextRaw() => _state = _state * _multiplier % _modulus;

  /// A whole number from 0 up to, but not including, [max]; every number is
  /// equally likely. [max] must be from 1 to 2147483646.
  ///
  /// Draws that would favour small numbers (the leftover at the top of the
  /// generator's range when it does not divide evenly by [max]) are skipped.
  int nextInt(int max) {
    RangeError.checkValueInInterval(max, 1, _count, 'max');
    final limit = _count - _count % max;
    while (true) {
      final draw = nextRaw() - 1; // 0 to _count - 1
      if (draw < limit) return draw % max;
    }
  }

  /// One of [items], each equally likely.
  T pick<T>(List<T> items) {
    if (items.isEmpty) throw ArgumentError('there is nothing to pick from');
    return items[nextInt(items.length)];
  }
}
