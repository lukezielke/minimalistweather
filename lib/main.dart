import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'services/saved_reports.dart';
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
  final saved = await reading
      .then<SavedState?>((saved) => saved)
      .timeout(const Duration(seconds: 1), onTimeout: () => null);
  runApp(WeatherApp(saved: saved, readSaved: () => reading));
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key, this.saved, required this.readSaved});

  final SavedState? saved;
  final Future<SavedState> Function() readSaved;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Minimalist Weather',
      debugShowCheckedModeBanner: false,
      theme: SkyPalette.neutral.theme,
      home: HomePage(saved: saved, readSaved: readSaved),
    );
  }
}
