import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/providers.dart';
import '../auth/auth_models.dart';

class ProfileRepository {
  ProfileRepository(this._api);
  final ApiClient _api;

  /// Backend limit: 5 MB; jpeg, png, webp or gif.
  static const maxAvatarBytes = 5 * 1024 * 1024;

  static const _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
  };

  /// `PUT /users/me`. Names are 2 to 50 characters; email cannot be changed.
  Future<AuthUser> updateName(String firstName, String lastName) async =>
      AuthUser.fromJson(
        await _api.put(
          '/users/me',
          body: {'firstName': firstName.trim(), 'lastName': lastName.trim()},
        ) as Map<String, dynamic>,
      );

  /// `PATCH /users/me/password`. Existing sessions stay signed in (the server
  /// does not revoke refresh tokens). Accounts created only through Google or
  /// Microsoft have no password and the server has no special message for it.
  Future<void> changePassword(String current, String next) => _api.patch(
    '/users/me/password',
    body: {'currentPassword': current, 'newPassword': next},
  );

  /// Checks the file before sending it. Returns an error message, or null.
  static String? checkAvatar(String filename, int bytes) =>
      switch (avatarProblem(filename, bytes)) {
        ApiErrorKind.avatarType => 'Choose a JPG, PNG, WebP or GIF image.',
        ApiErrorKind.avatarTooBig =>
          'That photo is over 5 MB. Choose a smaller one.',
        ApiErrorKind.avatarEmpty => 'That file is empty.',
        _ => null,
      };

  /// What is wrong with the file, if anything (translated by `errorText`).
  static ApiErrorKind? avatarProblem(String filename, int bytes) {
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';
    if (!_types.containsKey(ext)) return ApiErrorKind.avatarType;
    if (bytes > maxAvatarBytes) return ApiErrorKind.avatarTooBig;
    if (bytes == 0) return ApiErrorKind.avatarEmpty;
    return null;
  }

  /// `POST /users/me/avatar`, multipart, part name `file`.
  Future<AuthUser> uploadAvatar(String filename, List<int> bytes) async {
    final problem = avatarProblem(filename, bytes.length);
    if (problem != null) {
      throw ApiException(checkAvatar(filename, bytes.length)!, kind: problem);
    }
    final ext = filename.split('.').last.toLowerCase();
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType.parse(_types[ext]!),
      ),
    });
    try {
      return AuthUser.fromJson(
        await _api.postForm('/users/me/avatar', form) as Map<String, dynamic>,
      );
    } on ApiException catch (e) {
      // The server's upload validator probably surfaces as a generic 500
      // for a bad file (static reading of the contract), so say something useful.
      if (e.statusCode == 500 || e.statusCode == 413) {
        throw ApiException(
          'We could not upload that photo. Use a JPG, PNG, WebP or GIF under 5 MB.',
          statusCode: e.statusCode,
          kind: ApiErrorKind.photoUpload,
        );
      }
      rethrow;
    }
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);
