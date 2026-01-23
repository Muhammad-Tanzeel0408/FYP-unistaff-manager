import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:go_router/go_router.dart';
import '../services/storage_service.dart';

class ErrorHandler {
  static GlobalKey<ScaffoldMessengerState>? scaffoldMessengerKey;
  static GoRouter? _router;
  static StorageService? _storageService;
  static VoidCallback? _onUnauthorized;

  static void init(
    GlobalKey<ScaffoldMessengerState> scaffoldKey, {
    GoRouter? router,
    StorageService? storageService,
    VoidCallback? onUnauthorized,
  }) {
    scaffoldMessengerKey = scaffoldKey;
    if (router != null) _router = router;
    if (storageService != null) _storageService = storageService;
    if (onUnauthorized != null) _onUnauthorized = onUnauthorized;
  }

  static void setRouter(GoRouter router) {
    _router = router;
  }

  static void setOnUnauthorized(VoidCallback callback) {
    _onUnauthorized = callback;
  }

  static void showError(String message, {Duration? duration}) {
    scaffoldMessengerKey?.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: duration ?? const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static void showSuccess(String message, {Duration? duration}) {
    scaffoldMessengerKey?.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: duration ?? const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static void showInfo(String message, {Duration? duration}) {
    scaffoldMessengerKey?.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.blue,
        duration: duration ?? const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static String _getErrorMessage(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timeout. Please check your internet connection.';

        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          final message =
              error.response?.data?['message'] ??
              error.response?.data?['error'] ??
              error.message;

          if (statusCode != null) {
            switch (statusCode) {
              case 400:
                return message ?? 'Bad request. Please check your input.';
              case 401:
                return 'Unauthorized. Please login again.';
              case 403:
                return 'Access denied. You don\'t have permission.';
              case 404:
                return 'Resource not found.';
              case 409:
                return 'Conflict. This resource already exists.';
              case 422:
                return message ?? 'Validation error. Please check your input.';
              case 500:
                return 'Server error. Please try again later.';
              case 502:
                return 'Bad gateway. Please try again later.';
              case 503:
                return 'Service unavailable. Please try again later.';
              default:
                return message ?? 'An error occurred (Status: $statusCode)';
            }
          }
          return message ?? 'An error occurred';

        case DioExceptionType.cancel:
          return 'Request cancelled.';

        case DioExceptionType.connectionError:
          return 'No internet connection. Please check your network.';

        case DioExceptionType.badCertificate:
          return 'Certificate error. Please contact support.';

        case DioExceptionType.unknown:
        default:
          return error.message ?? 'An unexpected error occurred.';
      }
    }

    if (error is Exception) {
      return error.toString().replaceAll('Exception: ', '');
    }

    return error.toString();
  }

  static Future<void> handleError(dynamic error) async {
    // Handle 401 Unauthorized - clear storage and navigate to login
    if (error is DioException) {
      final statusCode = error.response?.statusCode;
      if (statusCode == 401) {
        // Get the response message
        final message =
            error.response?.data?['message'] ??
            error.response?.data?['error'] ??
            'Session expired. Please login again.';

        // Clear storage
        if (_storageService != null) {
          await _storageService!.clearAll();
        }

        // Call the unauthorized callback (which will logout and trigger router redirect)
        if (_onUnauthorized != null) {
          _onUnauthorized!();
        }

        // Navigate to login using router if available
        if (_router != null) {
          _router!.go('/login');
        }

        showError(message);
        return;
      }
    }

    final message = _getErrorMessage(error);
    showError(message);
  }
}
