import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/place.dart';
import '../models/weather_story.dart';
import '../services/open_meteo.dart' as open_meteo;
import '../state/app_settings.dart';
import '../state/place_weather.dart';
import '../state/places.dart';
import '../l10n/app_localizations.dart';
import '../text/formats.dart';
import '../theme/sky_palette.dart';
import '../widgets/loading_dots.dart';
import '../widgets/reveal.dart';
import '../widgets/sky_page.dart';
import 'settings_page.dart';

/// Lists the saved cities and finds new ones.
///
/// Closes with the [PlaceWeather] the user picked, or null.
class CitiesPage extends StatefulWidget {
  const CitiesPage({
    super.key,
    required this.places,
    required this.shown,
    this.search = _search,
  });

  final Places places;

  /// The place that is currently open.
  final PlaceWeather shown;

  /// Replaced by tests.
  final Future<List<Place>> Function(String name) search;

  static Future<List<Place>> _search(String name) => open_meteo.searchPlaces(
    name,
    languageCode: appSettings.value.language.code,
  );

  @override
  State<CitiesPage> createState() => _CitiesPageState();
}

class _CitiesPageState extends State<CitiesPage> {
  /// Waits for a pause in typing before searching.
  static const _searchDelay = Duration(milliseconds: 350);

  final _query = TextEditingController();

  /// How long removing a city can be undone.
  static const _undoTime = Duration(seconds: 5);

  Timer? _searchTimer;
  Timer? _undoTimer;

  /// Null while searching.
  List<Place>? _results;
  bool _searchFailed = false;

  bool get _isSearching => _query.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    for (final place in widget.places.items) {
      place.loadIfStale();
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _undoTimer?.cancel();
    widget.places.forgetRemoved();
    _query.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _searchTimer?.cancel();
    setState(() {
      _results = null;
      _searchFailed = false;
    });
    if (_isSearching) _searchTimer = Timer(_searchDelay, _search);
  }

  Future<void> _search() async {
    final query = _query.text;
    try {
      final results = await widget.search(query.trim());
      // The user may have typed on in the meantime.
      if (mounted && query == _query.text) setState(() => _results = results);
    } catch (_) {
      if (mounted && query == _query.text) setState(() => _searchFailed = true);
    }
  }

  void _remove(PlaceWeather item) {
    _undoTimer?.cancel();
    widget.places.remove(item);
    // With a screen reader, it can take longer to get to the button.
    if (MediaQuery.accessibleNavigationOf(context)) return;
    _undoTimer = Timer(_undoTime, () => setState(widget.places.forgetRemoved));
  }

  void _undoRemove() {
    _undoTimer?.cancel();
    widget.places.undoRemove();
  }

  void _add(Place place) {
    final index = widget.places.add(place);
    Navigator.of(context).pop(widget.places.items[index]);
  }

  void _openSettings() => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => SettingsPage(palette: _palette)),
  );

  SkyPalette get _palette {
    final hours = widget.shown.report?.weather.next24Hours(clock.now());
    return hours == null
        ? SkyPalette.neutral
        : SkyPalette.of(kindOfNext(hours), isDay: hours.first.isDay);
  }

  @override
  Widget build(BuildContext context) {
    return SkyPage(
      palette: _palette,
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          28,
          24,
          28,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      AppLocalizations.of(context).cities,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerRight,
                    textStyle: theme.textTheme.bodyLarge,
                  ),
                  child: Text(AppLocalizations.of(context).done),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _query,
              onChanged: _onQueryChanged,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.words,
              autocorrect: false,
              style: theme.textTheme.titleMedium,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context).searchCity,
                labelStyle: theme.textTheme.bodyLarge!.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: colors.onSurface),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: colors.onSurface, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isSearching
                  ? _SearchResults(
                      results: _results,
                      failed: _searchFailed,
                      onPicked: _add,
                    )
                  : _SavedCities(
                      places: widget.places,
                      shown: widget.shown,
                      onRemove: _remove,
                      onUndo: _undoRemove,
                      onOpenSettings: _openSettings,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.results,
    required this.failed,
    required this.onPicked,
  });

  final List<Place>? results;
  final bool failed;
  final ValueChanged<Place> onPicked;

  @override
  Widget build(BuildContext context) {
    final results = this.results;
    if (failed) return _Hint(AppLocalizations.of(context).searchFailed);
    if (results == null) {
      return const Align(
        alignment: Alignment.topCenter,
        child: Reveal(delay: Duration(milliseconds: 600), child: LoadingDots()),
      );
    }
    if (results.isEmpty) return _Hint(AppLocalizations.of(context).noCityFound);
    return ListView.builder(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      itemCount: results.length,
      itemBuilder: (context, index) => _Row(
        title: results[index].name,
        subtitle: results[index].region,
        onTap: () => onPicked(results[index]),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}

class _SavedCities extends StatelessWidget {
  const _SavedCities({
    required this.places,
    required this.shown,
    required this.onRemove,
    required this.onUndo,
    required this.onOpenSettings,
  });

  final Places places;
  final PlaceWeather shown;
  final ValueChanged<PlaceWeather> onRemove;
  final VoidCallback onUndo;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: places,
      builder: (context, _) {
        final [location, ...cities] = places.itemsAndRemoved;
        return ReorderableListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          header: _SavedCity(location, isShown: location == shown),
          footer: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: TextButton(
                onPressed: onOpenSettings,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                  foregroundColor: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant,
                  textStyle: Theme.of(context).textTheme.bodyLarge,
                ),
                child: Text(AppLocalizations.of(context).settings),
              ),
            ),
          ),
          itemCount: cities.length,
          // The location is not part of these positions.
          onReorderItem: (from, to) => places.move(from + 1, to + 1),
          onReorderStart: (_) => HapticFeedback.selectionClick(),
          proxyDecorator: (child, _, _) => Material(
            color: Theme.of(context).colorScheme.surface,
            child: child,
          ),
          itemBuilder: (context, index) {
            final city = cities[index];
            return city == places.removed
                ? _RemovedCity(
                    city.city ?? '',
                    key: ObjectKey(city),
                    onUndo: onUndo,
                  )
                : _SavedCity(
                    city,
                    key: ObjectKey(city),
                    isShown: city == shown,
                    onRemove: () => onRemove(city),
                  );
          },
        );
      },
    );
  }
}

/// Stands in for a city that was just removed.
class _RemovedCity extends StatelessWidget {
  const _RemovedCity(this.name, {super.key, required this.onUndo});

  final String name;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                AppLocalizations.of(context).removed(name),
                style: theme.textTheme.bodyLarge!.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: onUndo,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              textStyle: theme.textTheme.bodyLarge,
            ),
            child: Text(AppLocalizations.of(context).undo),
          ),
        ],
      ),
    );
  }
}

class _SavedCity extends StatelessWidget {
  const _SavedCity(
    this.weather, {
    super.key,
    required this.isShown,
    this.onRemove,
  });

  final PlaceWeather weather;
  final bool isShown;

  /// Null for the current location, which stays.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: weather,
      builder: (context, _) {
        final hours = weather.report?.weather.next24Hours(clock.now());
        final formats = Formats.of(context);
        final city = weather.city;
        final isLocation = weather.place == null;
        return _Row(
          title: city ?? AppLocalizations.of(context).myLocation,
          subtitle: [
            if (isLocation && city != null)
              AppLocalizations.of(context).myLocation,
            if (hours != null)
              formats.writer.rain(firstRain(hours), formats.time),
            if (weather.error != null)
              AppLocalizations.of(context).notAvailable,
          ].join(' · '),
          value: hours == null ? '' : formats.degrees(hours.first.temperature),
          isShown: isShown,
          onTap: () => Navigator.of(context).pop(weather),
          onRemove: onRemove,
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.value = '',
    this.isShown = false,
    this.onRemove,
  });

  final String title;
  final String subtitle;
  final String value;
  final bool isShown;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                button: true,
                selected: isShown,
                child: InkWell(
                  onTap: onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 72),
                    child: Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: theme.textTheme.titleMedium!.copyWith(
                                  fontVariations: isShown
                                      ? const [FontVariation('wght', 600)]
                                      : null,
                                ),
                              ),
                              if (subtitle.isNotEmpty)
                                Text(
                                  subtitle,
                                  style: theme.textTheme.bodyMedium!.copyWith(
                                    color: secondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Text(value, style: theme.textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // The location has no button, but its temperature still lines up.
          if (onRemove case final onRemove?)
            IconButton(
              onPressed: onRemove,
              tooltip: AppLocalizations.of(context).remove(title),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.close, size: 18, color: secondary),
            )
          else if (value.isNotEmpty)
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}
