import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/features/courses/course_models.dart';
import 'package:flutter_test/flutter_test.dart';

Course c(Map<String, dynamic> j) =>
    Course.fromJson({'id': '1', 'title': 't', 'slug': 's', ...j});

void main() {
  test('positive offer price replaces price', () {
    final x = c({'price': 999, 'offerPrice': 499});
    expect(x.effectivePrice, 499);
    expect(x.hasOffer, isTrue);
    expect(x.free, isFalse);
  });

  test('free when isFree or effective price is 0', () {
    expect(c({'isFree': true, 'price': 999}).free, isTrue);
    expect(c({'price': 0}).free, isTrue);
    expect(c({'price': 999, 'offerPrice': 0}).effectivePrice, 999);
  });

  test('accepts prices sent as numbers or strings', () {
    expect(c({'price': '1499.50'}).price, 1499.5);
  });

  test('asObjectList accepts page objects and bare arrays', () {
    expect(
      asObjectList({
        'content': [
          {'a': 1},
        ],
        'page': 0,
      }),
      hasLength(1),
    );
    expect(
      asObjectList([
        {'a': 1},
        {'a': 2},
      ]),
      hasLength(2),
    );
    expect(asObjectList(null), isEmpty);
  });
}
