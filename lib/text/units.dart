/// The units that the user picked. All calculations are metric.
class Units {
  const Units({
    this.isFahrenheit = false,
    this.isMiles = false,
    this.isInches = false,
  });

  static const metric = Units();

  final bool isFahrenheit;
  final bool isMiles;
  final bool isInches;

  /// Converts [celsius] and rounds it.
  int temperature(double celsius) =>
      (isFahrenheit ? celsius * 9 / 5 + 32 : celsius).round();
}
