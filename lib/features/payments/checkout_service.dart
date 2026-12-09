import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../core/api/api_exception.dart';
import 'payment_repository.dart';
import 'pending_payment.dart';

/// Opens Razorpay Checkout for a server-created order and verifies the result
/// on the server. Only the public key id ever reaches the app.
class CheckoutService {
  CheckoutService(this._payments, this._pending);
  final PaymentRepository _payments;
  final PendingPaymentStore _pending;

  Future<void> payForCourse({
    required String courseId,
    String? coupon,
    String? email,
    String? name,
  }) async {
    final order = await _payments.createOrder(courseId, coupon: coupon);
    final rp = Razorpay();
    final done = Completer<PaymentSuccessResponse>();
    rp.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      (PaymentSuccessResponse r) => done.complete(r),
    );
    rp.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      done.completeError(ApiException(r.message ?? 'Payment was cancelled.'));
    });
    rp.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    try {
      rp.open({
        'key': order.keyId,
        'order_id': order.orderId,
        'amount': order.amountPaise,
        'currency': order.currency,
        'name': 'Dev Flow Academy',
        'description': order.courseName,
        'prefill': {'email': email ?? '', 'name': name ?? ''},
      });
      final r = await done.future;
      final paid = PendingPayment(
        orderId: r.orderId ?? order.orderId,
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
        courseId: courseId,
      );
      // Written BEFORE verifying: money has moved, so the app must be able to
      // finish the job even if it dies or loses the network from here on.
      await _pending.add(paid);
      try {
        await _payments.verify(
          orderId: paid.orderId,
          paymentId: paid.paymentId,
          signature: paid.signature,
          courseId: courseId,
        );
        await _pending.remove(paid.paymentId);
      } catch (e) {
        if (isDefinitiveRejection(e)) {
          await _pending.remove(paid.paymentId);
          rethrow;
        }
        throw ApiException(
          'Your payment went through, but we could not confirm it yet. '
          'Do not pay again: we will finish enrolling you automatically '
          'when you are back online.',
        );
      }
    } finally {
      rp.clear();
    }
  }
}
