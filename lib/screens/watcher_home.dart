import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/platform_service.dart';
import 'settings_section.dart';

class WatcherHome extends StatefulWidget {
  const WatcherHome({super.key});

  @override
  State<WatcherHome> createState() => _WatcherHomeState();
}

class _WatcherHomeState extends State<WatcherHome> {
  static const _channel = MethodChannel('aion_watcher/screen_capture');

  bool _isWatching = false;
  String _status = 'Idle';
  String _alarmMode = 'both';

  late final PlatformService _platformService;

  @override
  void initState() {
    super.initState();
    _platformService = PlatformService(channel: _channel);
    _platformService.onCaptchaDetected = _onCaptchaDetected;
    _loadAlarmMode();
  }

  Future<void> _loadAlarmMode() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _alarmMode = prefs.getString('alarm_mode') ?? 'both';
    });
  }

  Future<void> _saveAlarmMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alarm_mode', mode);
    await _platformService.setAlarmMode(mode);
  }

  void _onCaptchaDetected() {
    setState(() {
      _status = '⚠️ CAPTCHA DETECTED!';
    });
  }

  Future<void> _startWatching() async {
    try {
      await _platformService.setAlarmMode(_alarmMode);
      final started = await _platformService.startCapture();
      if (started) {
        setState(() {
          _isWatching = true;
          _status = 'Watching for captcha...';
        });
      }
    } on PlatformException catch (e) {
      setState(() => _status = 'Error: ${e.message}');
    }
  }

  Future<void> _stopWatching() async {
    await _platformService.stopCapture();
    setState(() {
      _isWatching = false;
      _status = 'Stopped';
    });
  }

  void _resetStatus() {
    if (_isWatching) {
      setState(() => _status = 'Watching for captcha...');
    } else {
      setState(() => _status = 'Idle');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aion Captcha Watcher'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Icon(
              _isWatching ? Icons.visibility : Icons.visibility_off,
              size: 80,
              color: _isWatching ? Colors.green : Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              _status,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _status.contains('CAPTCHA')
                    ? Colors.orange
                    : Colors.white70,
              ),
              textAlign: TextAlign.center,
            ),
            if (_status.contains('CAPTCHA')) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: _resetStatus,
                child: const Text('Reset / Resume'),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isWatching ? _stopWatching : _startWatching,
                icon: Icon(_isWatching ? Icons.stop : Icons.play_arrow),
                label: Text(
                  _isWatching ? 'Stop Watching' : 'Start Watching',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isWatching ? Colors.red : Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Grant screen capture permission when prompted',
              style: TextStyle(fontSize: 12, color: Colors.white54),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            SettingsSection(
              selectedMode: _alarmMode,
              onModeChanged: (mode) {
                setState(() => _alarmMode = mode);
                _saveAlarmMode(mode);
              },
            ),
          ],
        ),
      ),
    );
  }
}
