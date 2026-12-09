import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/providers.dart';

class CourseOrder {
  CourseOrder(Map<String, dynamic> j)
    : orderId = j['orderId'] as String,
      amountPaise = (j['amount'] as num).toInt(),
      currency = (j['currency'] as String?) ?? 'INR',
      keyId = j['keyId'] as String,
      courseName = (j['courseName'] as String?) ?? '';
  final String orderId, currency, keyId, courseName;
  final int amountPaise; // Razorpay amounts are in paise
}

class CouponQuote {
  CouponQuote(Map<String, dynamic> j)
    : code = (j['code'] as String?) ?? '',
      discount = (j['discountAmount'] as num?) ?? 0,
      original = (j['originalAmount'] as num?) ?? 0,
      payable = (j['finalAmount'] as num?) ?? 0,
      free = j['free'] == true;
  final String code;
  final num discount, original, payable;

  /// The code covers the whole price: use redeem-coupon, because
  /// create-order refuses a fully covered course.
  final bool free;
}

class PaymentRepository {
  PaymentRepository(this._api);
  final ApiClient _api;

  Future<CouponQuote> quote(String code, String courseId) async => CouponQuote(
    await _api.post(
      '/coupons/quote',
      body: {'code': code, 'courseId': courseId},
    ) as Map<String, dynamic>,
  );

  Future<CourseOrder> createOrder(String courseId, {String? coupon}) async =>
      CourseOrder(
        await _api.post(
          '/payments/course/create-order',
          body: {
            'courseId': courseId,
            if (coupon != null && coupon.isNotEmpty) 'couponCode': coupon,
          },
        ) as Map<String, dynamic>,
      );

  /// The server checks the signature and the saved order amount.
  Future<void> verify({
    required String orderId,
    required String paymentId,
    required String signature,
    required String courseId,
  }) => _api.post(
    '/payments/course/verify',
    body: {
      'razorpayOrderId': orderId,
      'razorpayPaymentId': paymentId,
      'razorpaySignature': signature,
      'courseId': courseId,
    },
  );

  /// Coupon that makes the price zero: enrols without payment.
  Future<void> redeemCoupon(String code, String courseId) => _api.post(
    '/payments/course/redeem-coupon',
    body: {'code': code, 'courseId': courseId},
  );
}

final paymentRepositoryProvider = Provider<PaymentRepository>(
  (ref) => PaymentRepository(ref.watch(apiClientProvider)),
);
