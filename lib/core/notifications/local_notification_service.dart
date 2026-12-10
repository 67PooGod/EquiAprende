import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:equiaprende/domain/models/guardian_notification.dart';

class LocalNotificationService {
  LocalNotificationService();

  static const MethodChannel _channel =
      MethodChannel('cl.equiaprende.app/notifications');

  final List<GuardianNotification> _dispatched = <GuardianNotification>[];

  List<GuardianNotification> get dispatchedNotifications =>
      List<GuardianNotification>.unmodifiable(_dispatched);

  bool get _canUseAndroidChannel => !kIsWeb && Platform.isAndroid;

  Future<bool> requestPermissionIfNeeded() async {
    if (!_canUseAndroidChannel) {
      return false;
    }
    try {
      final granted = await _channel.invokeMethod<bool>('requestPermission');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> showGuardianNotification(
    GuardianNotification notification,
  ) async {
    _dispatched.add(notification);
    if (_dispatched.length > 50) {
      _dispatched.removeAt(0);
    }

    if (!_canUseAndroidChannel) {
      return;
    }

    final int notificationId =
        ((notification.remoteId.hashCode & 0x7FFFFFFF) % 900000000) + 1000;
    try {
      await _channel.invokeMethod<bool>(
        'showNotification',
        <String, Object?>{
          'id': notificationId,
          'title': notification.title,
          'body': notification.message,
        },
      );
    } catch (_) {
      // Ignorado fuera de entorno nativo Android o sin permisos del sistema.
    }
  }
}
