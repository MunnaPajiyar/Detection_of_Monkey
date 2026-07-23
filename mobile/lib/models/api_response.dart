/// Wraps the Flask backend's standard `{success, message, data, meta}` envelope.
class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final Map<String, dynamic>? meta;
  final Map<String, dynamic>? errors;

  ApiResponse({required this.success, required this.message, this.data, this.meta, this.errors});

  factory ApiResponse.fromJson(Map<String, dynamic> json, T Function(dynamic) parseData) {
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: json['data'] != null ? parseData(json['data']) : null,
      meta: json['meta'] as Map<String, dynamic>?,
      errors: json['errors'] as Map<String, dynamic>?,
    );
  }
}

/// Thrown by ApiService on any non-2xx response or network failure.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException(this.message, {this.statusCode, this.errors});

  @override
  String toString() => message;
}
