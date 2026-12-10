import 'package:flutter/material.dart';
import 'package:equiaprende/app.dart';
import 'package:equiaprende/data/cloud/cloud_sync_client.dart';
import 'package:equiaprende/presentation/controllers/equiaprende_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = EquiAprendeController(
    cloudClient: CloudSyncClient.live(),
    requireAuthentication: true,
    enableAutoPolling: true,
  );
  await controller.initialize();
  runApp(
    EquiAprendeApp(
      controller: controller,
      requireLogin: true,
    ),
  );
}
