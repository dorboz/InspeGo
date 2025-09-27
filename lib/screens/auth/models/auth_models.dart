class ApiResult<T> {
  final T? data;
  final ApiError? error;
  bool get isOk => error == null;
  ApiResult._({this.data, this.error});
  factory ApiResult.ok(T data) => ApiResult._(data: data);
  factory ApiResult.err(ApiError error) => ApiResult._(error: error);
}

class ApiError {
  final String message;
  final int? status;
  final Map<String, dynamic>? details;
  ApiError({required this.message, this.status, this.details});
  factory ApiError.fromJson(Map<String, dynamic> json) => ApiError(
        message: (json['message'] ?? json['error'] ?? 'Error').toString(),
        status: json['status'] is int ? json['status'] as int : null,
        details: json['errors'] is Map<String, dynamic> ? json['errors'] as Map<String, dynamic> : null,
      );
}

class AuthSuccess {
  final String? token;
  final Map<String, dynamic>? user;
  AuthSuccess({this.token, this.user});
  factory AuthSuccess.fromJson(Map<String, dynamic> json) {
    // la plupart des back renvoient { token, user } ou { data:{token,user}}
    final src = (json['data'] is Map) ? json['data'] as Map<String, dynamic> : json;
    return AuthSuccess(
      token: (src['token'] ?? src['access_token'])?.toString(),
      user: src['user'] is Map<String, dynamic> ? src['user'] as Map<String, dynamic> : null,
    );
  }
}

class SimpleMessage {
  final String message;
  SimpleMessage(this.message);
  factory SimpleMessage.fromJson(Map<String, dynamic> json) =>
      SimpleMessage((json['message'] ?? 'OK').toString());
}
