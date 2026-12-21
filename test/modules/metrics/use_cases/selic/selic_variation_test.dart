import 'package:flutter_test/flutter_test.dart';
import 'package:real_calc/modules/metrics/domain/entities/selic_point.dart';
import 'package:real_calc/modules/metrics/use_cases/selic/selic_variation.dart';

void main() {
  const variation = SelicVariation();

  List<SelicPoint> points(List<double> values) {
    return [
      for (var i = 0; i < values.length; i++)
        SelicPoint(date: DateTime(2026, 10, i + 1), value: values[i]),
    ];
  }

  test('compara com a última taxa diferente da atual', () {
    expect(variation.calculate(points([10, 10.5, 10.5, 10.5])), 0.5);
  });

  test('queda dá variação negativa', () {
    expect(variation.calculate(points([15, 14.75])), -0.25);
  });

  test('arredonda para duas casas decimais', () {
    expect(variation.calculate(points([10.1, 10.3])), 0.2);
  });

  test('sem taxa diferente, a variação é zero', () {
    expect(variation.calculate(points([15, 15, 15])), 0);
    expect(variation.calculate(points([15])), 0);
    expect(variation.calculate([]), 0);
  });
}
