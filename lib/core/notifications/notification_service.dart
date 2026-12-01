abstract interface class AppNotificationService {
  Future<void> initialize();

  Future<void> show({
    required String title,
    required String body,
    String? payload,
    int? id,
  });

  Future<void> schedule({
    required int id,
    required DateTime scheduledAt,
    required String title,
    required String body,
    String? payload,
  });

  Future<void> cancel(int id);

  Future<void> cancelAll();
}
