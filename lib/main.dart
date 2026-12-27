import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/storage/local_storage.dart';
import 'core/services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalStorage.init();
  await SoundService.syncSettings();
  runApp(const OfflineGamesApp());
}