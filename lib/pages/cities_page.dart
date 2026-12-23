import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../models/place.dart';
import '../models/weather_story.dart';
import '../services/open_meteo.dart' as open_meteo;
import '../state/place_weather.dart';
import '../state/places.dart';
import '../theme/sky_palette.dart';
import '../widgets/format.dart';
import '../widgets/loading_dots.dart';
import '../widgets/sky_page.dart';

/// Lists the saved cities and finds new ones.
///
/// Closes with the [PlaceWeather] the user picked, or null.
class CitiesPage extends StatefulWidget {
  const CitiesPage({
    super.key,
    required this.places,
    required this.shown,
    this.search = open_meteo.searchPlaces,
  });

  final Places places;

  /// The place that is currently open.
  final PlaceWeather shown;

  /// Replaced by tests.
  final Future<List<Place>> Function(String name) search;

  @override
  State<CitiesPage> createState() => _CitiesPageState();
}

class _CitiesPageState extends State<CitiesPage> {
  /// Waits for a pause in typing before searching.
  static const _searchDelay = Duration(milliseconds: 350);

  final _query = TextEditingController();
  Timer? _searchTimer;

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

  void _add(Place place) {
    final index = widget.places.add(place);
    Navigator.of(context).pop(widget.places.items[index]);
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.shown.report;
    final hours = report?.weather.next24Hours(clock.now());
    return SkyPage(
      palette: hours == null
          ? SkyPalette.neutral
          : SkyPalette.of(kindOfNext(hours), isDay: hours.first.isDay),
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
                    child: Text('Cities', style: theme.textTheme.headlineSmall),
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
                  child: const Text('Done'),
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
                labelText: 'Search for a city',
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
                  : _SavedCities(places: widget.places, shown: widget.shown),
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
    if (failed) return const _Hint('The search failed. Are you online?');
    if (results == null) {
      return const Align(alignment: Alignment.topCenter, child: LoadingDots());
    }
    if (results.isEmpty) return const _Hint('No city found.');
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
  const _SavedCities({required this.places, required this.shown});

  final Places places;
  final PlaceWeather shown;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: places,
      builder: (context, _) {
        final items = places.items;
        return ListView.builder(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => _SavedCity(
            items[index],
            key: ObjectKey(items[index]),
            isShown: items[index] == shown,
            onRemove: () => places.remove(items[index]),
          ),
        );
      },
    );
  }
}

class _SavedCity extends StatelessWidget {
  const _SavedCity(
    this.weather, {
    super.key,
    required this.isShown,
    required this.onRemove,
  });

  final PlaceWeather weather;
  final bool isShown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: weather,
      builder: (context, _) {
        final hours = weather.report?.weather.next24Hours(clock.now());
        final city = weather.city;
        final isLocation = weather.place == null;
        return _Row(
          title: city ?? 'My location',
          subtitle: [
            if (isLocation && city != null) 'My location',
            if (hours != null) summarizeNext(hours),
            if (weather.errorMessage != null) 'Not available',
          ].join(' · '),
          value: hours == null ? '' : formatDegrees(hours.first.temperature),
          isShown: isShown,
          onTap: () => Navigator.of(context).pop(weather),
          onRemove: isLocation ? null : onRemove,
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
              tooltip: 'Remove $title',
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
