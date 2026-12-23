import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'app/data/channel_library.dart';
import 'app/data/reminder_library.dart';
import 'app/data/team_library.dart';
import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  // Favourites + recently watched live for the whole app session.
  Get.put(ChannelLibrary(), permanent: true);
  Get.put(TeamLibrary(), permanent: true);
  Get.put(ReminderLibrary(), permanent: true);
  runApp(const CricketLiveApp());
}

class CricketLiveApp extends StatelessWidget {
  const CricketLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Cricket Live',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.home,
      getPages: AppPages.pages,
    );
  }
}
