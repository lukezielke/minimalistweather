import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'chevron.dart';

/// Closes a page about [city].
class BackTo extends StatelessWidget {
  const BackTo(this.city, {super.key});

  final String city;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).backTo(city),
      excludeSemantics: true,
      onTap: () => Navigator.of(context).pop(),
      child: InkWell(
        onTap: () => Navigator.of(context).pop(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Chevron(AxisDirection.left, color: color),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  city,
                  style: theme.textTheme.bodyLarge!.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
