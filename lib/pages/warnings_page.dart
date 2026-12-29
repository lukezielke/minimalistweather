import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/weather.dart';
import '../models/weather_warning.dart';
import '../text/formats.dart';
import '../text/story_writer.dart';
import '../theme/sky_palette.dart';
import '../widgets/back_to.dart';
import '../widgets/sky_page.dart';

/// The official warnings for one place, in the words of the DWD.
class WarningsPage extends StatelessWidget {
  const WarningsPage({
    super.key,
    required this.palette,
    required this.weather,
    required this.warnings,
    required this.city,
  });

  final SkyPalette palette;
  final Weather weather;
  final List<WeatherWarning> warnings;
  final String city;

  @override
  Widget build(BuildContext context) => SkyPage(
    palette: palette,
    child: Builder(builder: _buildContent),
  );

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final texts = AppLocalizations.of(context);
    final secondary = theme.textTheme.bodyLarge!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          28,
          24,
          28,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BackTo(city),
            const SizedBox(height: 14),
            for (final warning in warnings) ...[
              _Warning(warning, weather: weather),
              const SizedBox(height: 40),
            ],
            // The DWD asks for this next to its texts.
            Semantics(
              link: true,
              child: InkWell(
                onTap: () => launchUrl(
                  Uri.https('www.dwd.de', '/warnungen'),
                  mode: LaunchMode.externalApplication,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(texts.warningSource, style: secondary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning(this.warning, {required this.weather});

  final WeatherWarning warning;
  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = AppLocalizations.of(context);
    final formats = Formats.of(context);
    final official = warning.texts[formats.languageCode];
    String at(DateTime local) =>
        '${formats.weekday(local)}, ${formats.time(local)}';
    final start = weather.localTime(warning.start);
    final end = switch (warning.end) {
      final end? => weather.localTime(end),
      null => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            capitalize(formats.writer.warning(warning)),
            style: theme.textTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          [
            texts.warningLevel(warning.level),
            if (end == null)
              texts.warningFrom(at(start))
            else if (DateUtils.isSameDay(start, end))
              '${at(start)} – ${formats.time(end)}'
            else
              '${at(start)} – ${at(end)}',
          ].join('\n'),
          style: theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final text in [?official?.description, ?official?.instruction])
          if (text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(text.trim(), style: theme.textTheme.bodyLarge),
            ),
      ],
    );
  }
}
