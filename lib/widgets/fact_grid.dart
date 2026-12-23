import 'package:flutter/material.dart';

/// Labelled values in two columns.
class FactGrid extends StatelessWidget {
  const FactGrid(this.facts, {super.key});

  final List<(String label, String value)> facts;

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

  final (String, String) fact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, value) = fact;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: theme.textTheme.titleLarge),
        ],
      ),
    );
  }
}
