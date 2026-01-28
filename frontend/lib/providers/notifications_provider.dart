import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final ApiService _apiService;

  NotificationsNotifier(this._apiService) : super(NotificationsState.initial());

  Future<void> fetchNotifications() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final notifications = await _apiService.getNotifications();
      state = NotificationsState.loaded(notifications);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> markAsRead(List<int> ids) async {
    try {
      await _apiService.markNotificationsRead(ids);
      // Update local state
      final updatedNotifications = state.notifications.map((notification) {
        if (ids.contains(int.tryParse(notification.id))) {
          return AppNotification(
            id: notification.id,
            title: notification.title,
            body: notification.body,
            isRead: true,
            createdAt: notification.createdAt,
          );
        }
        return notification;
      }).toList();
      
      state = state.copyWith(notifications: updatedNotifications);
    } catch (e) {
      // Handle error silently or show a snackbar
    }
  }

  int get unreadCount {
    return state.notifications.where((notification) => !notification.isRead).length;
  }
}

class NotificationsState {
  final bool isLoading;
  final List<AppNotification> notifications;
  final String? error;

  NotificationsState({
    required this.isLoading,
    required this.notifications,
    this.error,
  });

  factory NotificationsState.initial() {
    return NotificationsState(
      isLoading: false,
      notifications: [],
    );
  }

  factory NotificationsState.loading() {
    return NotificationsState(
      isLoading: true,
      notifications: [],
    );
  }

  factory NotificationsState.loaded(List<AppNotification> notifications) {
    return NotificationsState(
      isLoading: false,
      notifications: notifications,
    );
  }

  NotificationsState copyWith({
    bool? isLoading,
    List<AppNotification>? notifications,
    String? error,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      notifications: notifications ?? this.notifications,
      error: error,
    );
  }
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  return NotificationsNotifier(ref.read(apiServiceProvider));
});