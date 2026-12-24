import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'store.dart';
import 'ui.dart';
import 'package:timezone/data/latest.dart' as tz;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  final store = AppStore(await SharedPreferences.getInstance(), FitnessApi());
  await store.init();
  runApp(RepTogetherApp(store: store));
}
