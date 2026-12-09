import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_exception.dart';
import '../../core/app_state.dart';
import 'payment_repository.dart';

/// A payment Razorpay has accepted but the server has not confirmed yet.
/// Kept on the device so a killed app or a dropped connection cannot lose a
/// paid-for course: `POST /payments/course/verify` is idempotent, so it is
/// always safe to send again. (The signature is useless without the server's
/// secret, so storing it is not sensitive.)
class PendingPayment {
  const PendingPayment({
    required this.orderId,
    required this.paymentId,
    required this.signature,
    required this.courseId,
  });

  final String orderId, paymentId, signature, courseId;

  Map<String, String> toJson() => {
    'orderId': orderId,
    'paymentId': paymentId,
    'signature': signature,
    'courseId': courseId,
  };

  static PendingPayment? fromJson(Object? j) {
    if (j is! Map) return null;
    String? s(String k) =>
        j[k] is String && (j[k] as String).isNotEmpty ? j[k] as String : null;
    final o = s('orderId'), p = s('paymentId'), g = s('signature');
    final c = s('courseId');
    if (o == null || p == null || g == null || c == null) return null;
    return PendingPayment(orderId: o, paymentId: p, signature: g, courseId: c);
  }
}

class PendingPaymentStore {
  PendingPaymentStore(this._prefs);
  final SharedPreferences _prefs;
  static const _key = 'pending_payments_v1';

  List<PendingPayment> all() {
    try {
      final raw = _prefs.getString(_key);
      if (raw == null) return [];
      return [
        for (final j in jsonDecode(raw) as List) ?PendingPayment.fromJson(j),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> add(PendingPayment p) =>
      _write([...all().where((x) => x.paymentId != p.paymentId), p]);

  Future<void> remove(String paymentId) =>
      _write(all().where((x) => x.paymentId != paymentId).toList());

  Future<void> _write(List<PendingPayment> list) => list.isEmpty
      ? _prefs.remove(_key)
      : _prefs.setString(_key, jsonEncode([for (final p in list) p.toJson()]));
}

final pendingPaymentStoreProvider = Provider<PendingPaymentStore>(
  (ref) => PendingPaymentStore(ref.watch(sharedPrefsProvider)),
);

/// Whether a failed verify can never succeed on retry. The server answers a
/// definite "no" (bad signature, wrong amount, wrong order) with 400; network
/// errors, 401, 429 and 5xx are worth retrying.
bool isDefinitiveRejection(Object e) =>
    e is ApiException && e.statusCode == 400;

class PaymentRecovery {
  PaymentRecovery(this._payments, this._store);
  final PaymentRepository _payments;
  final PendingPaymentStore _store;

  /// Re-sends every unconfirmed payment. Returns the course ids that are now
  /// confirmed. Never throws.
  Future<List<String>> run() async {
    final confirmed = <String>[];
    for (final p in _store.all()) {
      try {
        await _payments.verify(
          orderId: p.orderId,
          paymentId: p.paymentId,
          signature: p.signature,
          courseId: p.courseId,
        );
        await _store.remove(p.paymentId);
        confirmed.add(p.courseId);
      } catch (e) {
        if (isDefinitiveRejection(e)) await _store.remove(p.paymentId);
      }
    }
    return confirmed;
  }
}

final paymentRecoveryProvider = Provider<PaymentRecovery>(
  (ref) => PaymentRecovery(
    ref.watch(paymentRepositoryProvider),
    ref.watch(pendingPaymentStoreProvider),
  ),
);
