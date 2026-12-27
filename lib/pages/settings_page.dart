import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_localizations.dart';
import '../models/settings.dart';
import '../services/background.dart';
import '../state/app_settings.dart';
import '../text/formats.dart';
import '../theme/sky_palette.dart';
import '../widgets/chevron.dart';
import '../widgets/sky_page.dart';

/// Language, units, where the data comes from, and the licences.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.palette});

  final SkyPalette palette;

  @override
  Widget build(BuildContext context) => SkyPage(
    palette: palette,
    child: Builder(builder: _buildContent),
  );

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final texts = AppLocalizations.of(context);
    final settings = SettingsScope.of(context);
    final units = settings.units;
    final localizations = MaterialLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Semantics(
                button: true,
                label: localizations.backButtonTooltip,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Chevron(AxisDirection.left),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text(texts.settings, style: theme.textTheme.headlineSmall),
            ),
            const SizedBox(height: 24),
            _Choice(
              texts.language,
              options: {
                for (final language in Language.values)
                  language: language.label,
              },
              selected: settings.language,
              onSelected: (language) => changeSettings(
                appSettings.value.copyWith(language: language),
              ),
            ),
            _Choice(
              texts.temperature,
              options: const {false: '°C', true: '°F'},
              selected: units.isFahrenheit,
              onSelected: (isFahrenheit) => changeSettings(
                appSettings.value.copyWith(isFahrenheit: isFahrenheit),
              ),
            ),
            _Choice(
              texts.wind,
              options: const {false: 'km/h', true: 'mph'},
              selected: units.isMiles,
              onSelected: (isMiles) =>
                  changeSettings(appSettings.value.copyWith(isMiles: isMiles)),
            ),
            _Choice(
              texts.precipitation,
              options: const {false: 'mm', true: 'in'},
              selected: units.isInches,
              onSelected: (isInches) => changeSettings(
                appSettings.value.copyWith(isInches: isInches),
              ),
            ),
            if (hasOutside) ...[
              const SizedBox(height: 36),
              const _OutsideSettings(),
            ],
            const SizedBox(height: 36),
            _Row(
              texts.weatherCredit,
              onTap: () => launchUrl(
                Uri.https('open-meteo.com'),
                mode: LaunchMode.externalApplication,
              ),
            ),
            _Row(
              texts.licences,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Minimalist Weather',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              texts.otherCredits,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The widget, the morning message, and whether they follow the user.
class _OutsideSettings extends StatefulWidget {
  const _OutsideSettings();

  @override
  State<_OutsideSettings> createState() => _OutsideSettingsState();
}

class _OutsideSettingsState extends State<_OutsideSettings> {
  late final AppLifecycleListener _lifecycleListener;
  OutsideStatus _status = (
    hasWidget: false,
    canNotify: false,
    followsLocation: false,
  );

  @override
  void initState() {
    super.initState();
    // The user may come back from the home screen or the system settings.
    _lifecycleListener = AppLifecycleListener(onResume: _readStatus);
    _readStatus();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  Future<void> _readStatus() async {
    try {
      final status = await readOutsideStatus();
      if (mounted) setState(() => _status = status);
    } catch (error, stackTrace) {
      log('No status', error: error, stackTrace: stackTrace);
    }
  }

  Future<void> _pickTime(int? current) async {
    final minutes = current ?? 7 * 60;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (time == null || !await askToNotify()) return;
    await changeSettings(
      appSettings.value.withMessage(time.hour * 60 + time.minute),
    );
    await _readStatus();
  }

  @override
  Widget build(BuildContext context) {
    final texts = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (:hasWidget, :canNotify, :followsLocation) = _status;
    // Without the permission, there are no messages.
    final minutes = canNotify ? SettingsScope.of(context).messageMinutes : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Row(
          texts.widget,
          value: hasWidget ? texts.added : texts.add,
          onTap: addWidget,
        ),
        _Choice(
          texts.morningMessage,
          options: {
            false: texts.off,
            true: minutes == null
                ? texts.on
                : Formats.of(
                    context,
                  ).time(DateTime.utc(2000, 1, 1, minutes ~/ 60, minutes % 60)),
          },
          selected: minutes != null,
          onSelected: (isOn) => isOn
              ? _pickTime(minutes)
              : changeSettings(appSettings.value.withMessage(null)),
        ),
        if (hasWidget || minutes != null) ...[
          _Choice(
            texts.followLocation,
            options: {false: texts.off, true: texts.on},
            selected: followsLocation,
            onSelected: (isOn) async {
              if (isOn == followsLocation) return;
              await (isOn ? askToFollowLocation() : openAppSettings());
              await _readStatus();
            },
          ),
          const SizedBox(height: 14),
          Text(
            texts.followLocationHint,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// A setting with all its [options] side by side. The picked one is bold, as in the
/// list of cities.
class _Choice<T> extends StatelessWidget {
  const _Choice(
    this.label, {
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      // The options move below the label if the text is large.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8, right: 16),
            child: Text(label, style: theme.textTheme.bodyLarge),
          ),
          Wrap(
            children: [
              for (final MapEntry(key: value, value: name) in options.entries)
                Semantics(
                  label: '$label, $name',
                  inMutuallyExclusiveGroup: true,
                  checked: value == selected,
                  excludeSemantics: true,
                  onTap: () => onSelected(value),
                  child: InkWell(
                    onTap: () => onSelected(value),
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 59,
                      ),
                      padding: const EdgeInsets.only(left: 14),
                      child: Align(
                        alignment: Alignment.centerRight,
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          name,
                          style: theme.textTheme.bodyLarge!.copyWith(
                            color: value == selected
                                ? colors.onSurface
                                : colors.onSurfaceVariant,
                            fontVariations: value == selected
                                ? const [FontVariation('wght', 600)]
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.text, {this.value, required this.onTap});

  final String text;

  /// Shown on the right.
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            spacing: 14,
            children: [
              Expanded(
                // The value moves below the text if that is large.
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 14,
                  children: [
                    Text(text, style: theme.textTheme.bodyLarge),
                    if (value case final value?)
                      Text(
                        value,
                        style: theme.textTheme.bodyLarge!.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const Chevron(AxisDirection.right),
            ],
          ),
        ),
      ),
    );
  }
}
