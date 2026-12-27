import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'models/place.dart';
import 'pages/home_page.dart';
import 'services/background.dart';
import 'services/saved_reports.dart';
import 'services/saved_settings.dart';
import 'state/app_settings.dart';
import 'theme/sky_palette.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/Newsreader-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Newsreader'], license);
  });
  // The start screen stays until this is read, so that the first page already
  // shows the weather.
  final reading = readSavedState();
  final readingSettings = readSettings().then(
    (settings) => appSettings.value = settings,
  );
  final saved = await reading
      .then<SavedState?>((saved) => saved)
      .timeout(const Duration(seconds: 1), onTimeout: () => null);
  await readingSettings.timeout(
    const Duration(seconds: 1),
    onTimeout: () => appSettings.value,
  );
  runApp(WeatherApp(saved: saved, readSaved: () => reading));
  // The widget may have been added or removed in the meantime.
  AppLifecycleListener(onResume: syncOutside);
  appSettings.addListener(syncOutside);
  syncOutside();
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key, this.saved, required this.readSaved});

  final SavedState? saved;
  final Future<SavedState> Function() readSaved;

  @override
  Widget build(BuildContext context) {
    return SettingsScope(
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Minimalist Weather',
          locale: SettingsScope.of(context).language.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          debugShowCheckedModeBanner: false,
          theme: SkyPalette.neutral.theme,
          home: HomePage(
            saved: saved,
            readSaved: readSaved,
            writeReport: _writeReport,
          ),
        ),
      ),
    );
  }
}

Future<void> _writeReport(Place? place, SavedReport? report) async {
  await writeSavedReport(place, report);
  if (place == null) await syncOutside();
}
