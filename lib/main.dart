import 'package:flutter/material.dart';
import 'screens/watcher_home.dart';

void main() {
  runApp(const AionWatcherApp());
}

class AionWatcherApp extends StatelessWidget {
  const AionWatcherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aion Captcha Watcher',
      theme: ThemeData.dark(),
      home: const WatcherHome(),
    );
  }
}
