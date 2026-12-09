import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../core/api/api_exception.dart';
import 'payment_repository.dart';

/// Opens Razorpay Checkout for a server-created order and verifies the result
/// on the server. Only the public key id ever reaches the app.
class CheckoutService {
  CheckoutService(this._payments);
  final PaymentRepository _payments;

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
      await _payments.verify(
        orderId: r.orderId ?? order.orderId,
        paymentId: r.paymentId ?? '',
        signature: r.signature ?? '',
        courseId: courseId,
      );
    } finally {
      rp.clear();
    }
  }
}
