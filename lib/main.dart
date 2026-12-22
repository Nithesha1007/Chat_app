import 'package:flutter/material.dart';
import 'package:namma_chat/app.dart';
import 'package:namma_chat/injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(const NammaChatApp());
}
