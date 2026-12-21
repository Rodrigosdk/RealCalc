class SelicPoint {
  final DateTime date;
  final double value;

  const SelicPoint({required this.date, required this.value});

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SelicPoint && other.date == date && other.value == value;
  }

  @override
  int get hashCode {
    return Object.hash(date, value);
  }
}
