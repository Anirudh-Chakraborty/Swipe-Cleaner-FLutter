import 'package:material_ui/material_ui.dart';

import '../../services/local_state.dart';
import '../../models/session_summary.dart';
import '../../shared/widgets/layout.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.openSettings});
  final VoidCallback openSettings;

  Future<void> clearProgress(BuildContext context, LocalState state) async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Clear all review progress?'),
        content: const Text(
          'Both modes will start fresh for every album and destination. Photos, statistics and preferences stay unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (clear == true) await state.clearProgress();
  }

  Future<void> confirmReset(BuildContext context, LocalState state) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Reset session statistics?'),
        content: const Text(
          'This clears the previous summary and all totals. Your photos and preferences stay unchanged.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (approved == true) await state.reset();
  }

  @override
  Widget build(BuildContext context) {
    final state = LocalScope.of(context)!;
    final text = Theme.of(context).textTheme;
    Widget section(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(title, style: text.labelSmall),
        DividedPanel(rows: rows),
      ],
    );
    final options = {
      ThemeMode.light: 'Light',
      ThemeMode.dark: 'Dark',
      ThemeMode.system: 'System',
    };
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 18 ||
        MediaQuery.sizeOf(context).width < 350;
    return ScreenLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          Row(
            children: [
              const BackButton(),
              Expanded(child: Text('Settings', style: text.headlineMedium)),
            ],
          ),
          section('Appearance', [
            Flex(
              direction: large ? Axis.vertical : Axis.horizontal,
              children: [
                for (final option in options.entries)
                  Flexible(
                    flex: large ? 0 : 1,
                    fit: FlexFit.tight,
                    child: Semantics(
                      selected: state.mode == option.key,
                      child: state.mode == option.key
                          ? FilledButton(
                              onPressed: () {},
                              child: Text(option.value),
                            )
                          : TextButton(
                              onPressed: () => state.select(option.key),
                              child: Text(option.value),
                            ),
                    ),
                  ),
              ],
            ),
          ]),
          section('Review Progress', [
            ListTile(
              title: const Text('Clear saved review progress'),
              onTap: () => clearProgress(context, state),
            ),
          ]),
          section('Session statistics', [
            ListTile(
              title: const Text('Completed sessions'),
              trailing: Text('${state.sessions}'),
            ),
            ListTile(
              title: const Text('Photos organized'),
              trailing: Text('${state.moved}'),
            ),
            ListTile(
              title: const Text('Photos deleted'),
              trailing: Text('${state.deleted}'),
            ),
            ListTile(
              title: const Text('Estimated space reclaimed'),
              subtitle: Text(
                state.bytes == null ? 'Unavailable' : formatBytes(state.bytes!),
              ),
            ),
            TextButton(
              onPressed: state.sessions == 0
                  ? null
                  : () => confirmReset(context, state),
              child: const Text('Reset session statistics'),
            ),
          ]),
          section('Device & privacy', [
            ListTile(
              title: const Text('Manage photo permissions'),
              trailing: const Icon(Icons.open_in_new),
              onTap: openSettings,
            ),
            const ListTile(
              title: Text('Privacy information'),
              subtitle: Text(
                'Photos stay on your device. Only preferences and session totals are saved. No uploads or tracking.',
              ),
            ),
            ListTile(
              title: const Text('About Swipe Cleaner'),
              subtitle: Text(
                'Version ${state.version} · Offline gallery cleaner for Android',
              ),
            ),
          ]),
          if (state.saveFailed) const Text('Could not save local preferences.'),
        ],
      ),
    );
  }
}
