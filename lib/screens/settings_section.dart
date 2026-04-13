import 'package:flutter/material.dart';

class SettingsSection extends StatelessWidget {
  final String selectedMode;
  final ValueChanged<String> onModeChanged;

  const SettingsSection({
    super.key,
    required this.selectedMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.grey[900],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Alarm Settings',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _AlarmOption(
              value: 'sound',
              groupValue: selectedMode,
              label: '🔔 Sound Only',
              onChanged: onModeChanged,
            ),
            _AlarmOption(
              value: 'vibrate',
              groupValue: selectedMode,
              label: '📳 Vibrate Only',
              onChanged: onModeChanged,
            ),
            _AlarmOption(
              value: 'both',
              groupValue: selectedMode,
              label: '🔔📳 Both (default)',
              onChanged: onModeChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlarmOption extends StatelessWidget {
  final String value;
  final String groupValue;
  final String label;
  final ValueChanged<String> onChanged;

  const _AlarmOption({
    required this.value,
    required this.groupValue,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: groupValue,
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
      activeColor: Colors.green,
      contentPadding: EdgeInsets.zero,
    );
  }
}
