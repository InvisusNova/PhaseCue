import 'package:flutter/material.dart';

import 'app.dart';
import 'data/db/database_helper.dart';
import 'data/repositories/phasecue_repository.dart';
import 'services/file_storage_service.dart';
import 'services/home_widget_sync_service.dart';
import 'services/notification_service.dart';
import 'state/phasecue_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dbHelper = DatabaseHelper();
  final repository = PhaseCueRepository(dbHelper);
  final store = PhaseCueStore(
    realRepository: repository,
    fileStorage: FileStorageService(),
    notificationService: NotificationService(),
    homeWidgetSync: HomeWidgetSyncService(),
  );

  await store.initialize();

  runApp(PhaseCueApp(store: store));
}
