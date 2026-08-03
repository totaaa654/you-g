import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/presentation/providers/auth_controller.dart';
import '../storage/token_storage.dart';
import 'dio_client.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>((ref) => const FlutterSecureStorage());

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage(ref.watch(secureStorageProvider)));

// Explicit `Provider<Dio>` type on the declaration itself (not just the constructor call) is
// required here — the initializer closure references `authControllerProvider`, which transitively
// depends back on this provider (authControllerProvider -> authRepositoryProvider ->
// authRemoteDataSourceProvider -> dioProvider). That's fine at runtime (`ref.read` inside the
// closure only resolves once the interceptor actually fires, long after this provider exists),
// but Dart's top-level type inference still walks the whole cycle unless this declaration's type
// is pinned up front.
final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final client = DioClient(
    ref.watch(tokenStorageProvider),
    // `ref.read` here, not `ref.watch` — this only fires later, from inside the interceptor's
    // error handler, well after `dioProvider` itself has finished being built. Reading eagerly
    // (or watching) would recreate the classic circular-dependency chain: authControllerProvider
    // -> authRepositoryProvider -> authRemoteDataSourceProvider -> dioProvider.
    onSessionExpired: () => ref.read(authControllerProvider.notifier).logout(),
  );
  return client.dio;
});
