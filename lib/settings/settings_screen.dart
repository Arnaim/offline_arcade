import 'package:flutter/material.dart';

import '../core/services/settings_controller.dart';
import '../core/storage/local_storage.dart';

/// Settings tab: theme, sound and data management.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _resetting = false;

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset statistics?'),
        content: const Text(
          'Scores, play time, XP, coins, achievements, history and unlocked cabinet skins will be cleared. '
          'Settings and unfinished game saves are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _resetting = true);
      await LocalStorage.instance.resetStatistics();
      if (mounted) {
        setState(() => _resetting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Statistics reset')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListenableBuilder(
        listenable: SettingsController.instance,
        builder: (context, _) {
          final controller = SettingsController.instance;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Theme',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                            icon: Icon(Icons.brightness_auto),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                            icon: Icon(Icons.light_mode),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                            icon: Icon(Icons.dark_mode),
                          ),
                        ],
                        selected: {controller.themeMode},
                        onSelectionChanged: (selection) =>
                            controller.setThemeMode(selection.first),
                      ),
                      const Divider(height: 32),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Sound effects',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: const Text(
                          'Local game feedback sounds',
                        ),
                        value: controller.soundEnabled,
                        onChanged: controller.setSoundEnabled,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Background music'),
                        subtitle: const Text('Original arcade soundtrack • Android'),
                        value: controller.musicEnabled,
                        onChanged: controller.setMusicEnabled,
                      ),
                      const Text('Music volume'),
                      Slider(value: controller.musicVolume, onChanged: controller.musicEnabled ? controller.setMusicVolume : null,
                        semanticFormatterCallback: (value) => '${(value*100).round()} percent'),
                      const Text('Effects volume'),
                      Slider(value: controller.effectsVolume, onChanged: controller.soundEnabled ? controller.setEffectsVolume : null,
                        semanticFormatterCallback: (value) => '${(value*100).round()} percent'),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Reduce motion'),
                        subtitle: const Text('Disable decorative animations and particles'),
                        value: controller.reducedMotion,
                        onChanged: controller.setReducedMotion,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Vibration'),
                        subtitle: const Text('Haptic feedback while playing'),
                        value: controller.hapticsEnabled,
                        onChanged: controller.setHapticsEnabled,
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Data',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Everything is stored on this device. '
                        'The app never connects to the internet.',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _resetting ? null : _confirmReset,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(
                          _resetting ? 'Resetting…' : 'Reset statistics',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Offline Arcade',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A minimalist collection of puzzle and logic games. '
                        'Works fully offline — in airplane mode, without Wi-Fi '
                        'or mobile data.',
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Version 2.0.0-dev.2',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}