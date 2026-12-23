import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home_page.dart';
import 'theme/sky_palette.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/Newsreader-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Newsreader'], license);
  });
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Minimalist Weather',
      debugShowCheckedModeBanner: false,
      theme: SkyPalette.neutral.theme,
      home: const HomePage(),
    );
  }
}
