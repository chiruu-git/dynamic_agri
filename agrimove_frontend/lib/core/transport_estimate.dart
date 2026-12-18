/// The API stores all cargo quantities in metric tonnes.
double? quantityInTonnes(String text, String unit) {
  final value = double.tryParse(text.trim());
  if (value == null || !value.isFinite || value <= 0) return null;
  final tonnes = switch (unit) {
    'KG' => value / 1000,
    'QUINTAL' => value / 10,
    'TONNE' => value,
    _ => null,
  };
  if (tonnes == null || tonnes < 0.001 || tonnes > 1000) return null;
  return double.parse(tonnes.toStringAsFixed(3));
}

String formatTravelDuration(num seconds) {
  final minutes = (seconds / 60).ceil();
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  if (hours == 0) return '$minutes min';
  if (remainder == 0) return '$hours h';
  return '$hours h $remainder min';
}
