import 'package:devflow_academy/core/api/api_client.dart';
import 'package:devflow_academy/core/api/api_exception.dart';
import 'package:devflow_academy/core/storage/token_store.dart';
import 'package:devflow_academy/features/payments/payment_repository.dart';
import 'package:devflow_academy/features/payments/pending_payment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client_test.dart' show FakeAdapter, json200, status;

const _p1 = PendingPayment(
  orderId: 'order_1',
  paymentId: 'pay_1',
  signature: 'sig_1',
  courseId: 'c1',
);
const _p2 = PendingPayment(
  orderId: 'order_2',
  paymentId: 'pay_2',
  signature: 'sig_2',
  courseId: 'c2',
);

Future<PendingPaymentStore> _store([Map<String, Object>? initial]) async {
  SharedPreferences.setMockInitialValues(initial ?? {});
  return PendingPaymentStore(await SharedPreferences.getInstance());
}

PaymentRecovery _recovery(PendingPaymentStore s, FakeAdapter a) =>
    PaymentRecovery(
      PaymentRepository(
        ApiClient(
          baseUrl: 'https://x/api/v1',
          tokens: MemoryTokenStore(),
          adapter: a,
        ),
      ),
      s,
    );

void main() {
  group('store', () {
    test('keeps payments, replaces a repeat of the same payment', () async {
      final s = await _store();
      await s.add(_p1);
      await s.add(_p2);
      await s.add(_p1);
      expect(s.all().map((p) => p.paymentId), ['pay_2', 'pay_1']);
      await s.remove('pay_2');
      expect(s.all().map((p) => p.paymentId), ['pay_1']);
      await s.remove('pay_1');
      expect(s.all(), isEmpty);
    });

    test('corrupt or incomplete data is ignored, never a crash', () async {
      expect(
        (await _store({'pending_payments_v1': 'not json'})).all(),
        isEmpty,
      );
      expect(
        (await _store({'pending_payments_v1': '[{"orderId":"o"},5,null]'}))
            .all(),
        isEmpty,
      );
    });
  });

  group('recovery', () {
    test(
      're-sends the saved payment exactly and forgets it on success',
      () async {
        final s = await _store();
        await s.add(_p1);
        final a = FakeAdapter((_) => json200({'success': true}));
        expect(await _recovery(s, a).run(), ['c1']);
        expect(a.requests.single.path, endsWith('/payments/course/verify'));
        expect(a.requests.single.data, {
          'razorpayOrderId': 'order_1',
          'razorpayPaymentId': 'pay_1',
          'razorpaySignature': 'sig_1',
          'courseId': 'c1',
        });
        expect(s.all(), isEmpty);
      },
    );

    test('offline or a server error keeps it for the next try', () async {
      final s = await _store();
      await s.add(_p1);
      expect(
        await _recovery(s, FakeAdapter((_) => status(500))).run(),
        isEmpty,
      );
      expect(
        await _recovery(s, FakeAdapter((_) => status(401))).run(),
        isEmpty,
      );
      expect(
        await _recovery(s, FakeAdapter((_) => status(429))).run(),
        isEmpty,
      );
      expect(s.all(), hasLength(1));
    });

    test(
      'a definite rejection (400) is dropped so it is not retried forever',
      () async {
        final s = await _store();
        await s.add(_p1);
        final a = FakeAdapter(
          (_) => status(400, {
            'success': false,
            'message': 'Payment verification failed: invalid signature',
          }),
        );
        expect(await _recovery(s, a).run(), isEmpty);
        expect(s.all(), isEmpty);
      },
    );

    test('one failure does not block the others', () async {
      final s = await _store();
      await s.add(_p1);
      await s.add(_p2);
      final a = FakeAdapter(
        (o) => (o.data as Map)['razorpayPaymentId'] == 'pay_1'
            ? status(500)
            : json200({'success': true}),
      );
      expect(await _recovery(s, a).run(), ['c2']);
      expect(s.all().map((p) => p.paymentId), ['pay_1']);
    });
  });

  test('only a 400 counts as a definite rejection', () {
    expect(isDefinitiveRejection(ApiException('x', statusCode: 400)), isTrue);
    for (final c in [401, 429, 500, 503, null]) {
      expect(isDefinitiveRejection(ApiException('x', statusCode: c)), isFalse);
    }
    expect(isDefinitiveRejection(Exception('socket')), isFalse);
  });
}
