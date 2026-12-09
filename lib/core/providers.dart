import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'api/api_client.dart';
import 'config.dart';
import 'storage/token_store.dart';

final tokenStoreProvider =
    Provider<TokenStore>((ref) => SecureTokenStore());

/// Set by the auth controller so a failed refresh logs the user out.
final sessionExpiredProvider = StateProvider<void Function()?>((ref) => null);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    tokens: ref.watch(tokenStoreProvider),
    onSessionExpired: () => ref.read(sessionExpiredProvider)?.call(),
  );
});
