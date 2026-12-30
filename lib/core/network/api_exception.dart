import 'package:dio/dio.dart';

/// Custom exception class for API errors with user-friendly messages
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  final dynamic data;

  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.data,
  });

  /// Creates an ApiException from a DioException with user-friendly message
  factory ApiException.fromDioError(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;

    // Handle different error types
    String message;
    String? code;

    // Try to extract error info from response data
    if (data is Map<String, dynamic>) {
      message = data['message']?.toString() ??
                data['error']?.toString() ??
                data['detail']?.toString() ??
                'Une erreur est survenue';
      code = data['code']?.toString();
    } else if (data is String && data.isNotEmpty) {
      message = data;
    } else {
      message = _getDefaultMessage(statusCode);
    }

    // Enhance message based on status code
    if (statusCode != null) {
      message = _enhanceMessage(message, statusCode, code);
    }

    return ApiException(
      message: message,
      statusCode: statusCode,
      code: code,
      data: data,
    );
  }

  /// Default messages for common HTTP status codes
  static String _getDefaultMessage(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Requête invalide. Vérifiez vos données.';
      case 401:
        return 'Session expirée. Veuillez vous reconnecter.';
      case 403:
        return 'Vous n\'êtes pas autorisé à effectuer cette action.';
      case 404:
        return 'Ressource introuvable.';
      case 409:
        return 'Conflit : cette ressource existe déjà.';
      case 422:
        return 'Données invalides. Vérifiez les champs requis.';
      case 429:
        return 'Trop de requêtes. Veuillez patienter.';
      case 500:
        return 'Erreur serveur. Veuillez réessayer plus tard.';
      case 502:
      case 503:
      case 504:
        return 'Service indisponible. Veuillez réessayer plus tard.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Erreur serveur. Veuillez réessayer plus tard.';
        }
        return 'Une erreur est survenue. Veuillez réessayer.';
    }
  }

  /// Enhances error message based on status code and error code
  static String _enhanceMessage(String message, int statusCode, String? code) {
    // Handle specific error codes
    if (code != null) {
      switch (code.toLowerCase()) {
        case 'invalid_credentials':
        case 'wrong_password':
        case 'user_not_found':
          return 'Email ou mot de passe incorrect.';
        case 'account_locked':
          return 'Compte verrouillé. Contactez l\'administrateur.';
        case 'account_disabled':
          return 'Compte désactivé. Contactez l\'administrateur.';
        case 'token_expired':
        case 'unauthorized':
          return 'Session expirée. Veuillez vous reconnecter.';
        case 'forbidden':
        case 'insufficient_permissions':
          return 'Vous n\'avez pas les permissions nécessaires.';
        case 'email_exists':
        case 'duplicate_email':
          return 'Cet email est déjà utilisé.';
        case 'matricule_exists':
          return 'Ce matricule existe déjà.';
        case 'validation_failed':
          return 'Données invalides. Vérifiez les champs requis.';
      }
    }

    // Status code specific enhancements
    switch (statusCode) {
      case 401:
        if (message.toLowerCase().contains('token') ||
            message.toLowerCase().contains('unauthorized') ||
            message.toLowerCase().contains('expired')) {
          return 'Session expirée. Veuillez vous reconnecter.';
        }
        return 'Email ou mot de passe incorrect.';
      case 403:
        return 'Vous n\'êtes pas autorisé à effectuer cette action.';
      case 404:
        return 'Ressource introuvable.';
      case 422:
        if (message.toLowerCase().contains('validation') ||
            message.toLowerCase().contains('invalid')) {
          return 'Données invalides. Vérifiez les champs requis.';
        }
        return message;
    }

    return message;
  }

  @override
  String toString() => 'ApiException: $message (status: $statusCode, code: $code)';
}

/// Helper to safely extract error message from any exception
String getErrorMessage(dynamic error) {
  if (error is ApiException) {
    return error.message;
  }
  if (error is DioException) {
    return ApiException.fromDioError(error).message;
  }
  if (error is Exception) {
    return error.toString().replaceFirst('Exception: ', '');
  }
  return error.toString();
}