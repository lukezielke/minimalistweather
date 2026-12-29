import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../text/formats.dart';

/// A labelled value, with a [note] below it if there is more to say.
class Fact {
  const Fact(this.label, this.value, {this.note});

  final String label;
  final String value;
  final String? note;
}

/// The wind in kilometres per hour, and where it comes from if that is known.
///
/// The [gusts] are only mentioned from where the DWD starts to warn of them.
Fact windFact(
  AppLocalizations texts,
  Formats formats,
  double speed, {
  required double? direction,
  required double? gusts,
}) => Fact(
  direction == null || speed < 1 ? texts.wind : formats.writer.wind(direction),
  formats.speed(speed),
  note: gusts == null || gusts < 50 ? null : texts.gusts(formats.speed(gusts)),
);

/// Labelled values in two columns.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key});

  final List<Fact> facts;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 16,
      children: [
        for (var i = 0; i < facts.length; i += 2)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              Expanded(child: _Fact(facts[i])),
              Expanded(
                child: i + 1 < facts.length
                    ? _Fact(facts[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.fact);

  final Fact fact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(fact.label, style: small),
          Text(fact.value, style: theme.textTheme.titleLarge),
          if (fact.note case final note?) Text(note, style: small),
        ],
      ),
    );
  }
}
