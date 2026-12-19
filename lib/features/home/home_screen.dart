import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/layout.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static const categories = [
    (Icons.photo_library_outlined, 'All Photos', '4,182'),
    (Icons.photo_camera_outlined, 'Camera', '2,640'),
    (Icons.screenshot, 'Screenshots', '618'),
    (Icons.movie_outlined, 'Videos', '194'),
    (Icons.collections_bookmark_outlined, 'Albums', '12'),
  ];
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    void unavailable() {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('This feature is unavailable in the preview.'),
          ),
        );
    }

    Widget section(String name, Widget content) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(name, style: text.labelSmall),
        content,
      ],
    );
    return ScreenLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Swipe Cleaner', style: text.headlineLarge),
                    Text('Preview · Sample data', style: text.labelSmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: unavailable,
                icon: const Icon(Icons.settings_outlined, size: 22),
              ),
            ],
          ),
          const _StorageCard(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: unavailable,
                icon: const Icon(Icons.swipe_outlined, size: 20),
                label: const Text('Start Cleaning'),
              ),
              OutlinedButton.icon(
                onPressed: unavailable,
                icon: const Icon(Icons.folder_open, color: organize, size: 20),
                label: const Text('Organize Photos'),
              ),
            ],
          ),
          section(
            'Gallery categories',
            DividedPanel(
              rows: [
                for (final (icon, name, count) in categories)
                  InkWell(
                    onTap: unavailable,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(icon, size: 20, color: muted),
                          const SizedBox(width: 12),
                          Expanded(child: Text(name)),
                          Text(count, style: text.bodySmall),
                          const SizedBox(width: 8),
                          Icon(Icons.chevron_right, size: 18, color: muted),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          section(
            'Previous session',
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                    children: [
                      const Text('150 photos reviewed'),
                      Text('Dec 16 · Camera', style: text.bodySmall),
                    ],
                  ),
                  Text(
                    '1.24 GB freed',
                    style: text.labelLarge?.copyWith(color: keep),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    Widget pair(Widget left, Widget right) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [left, right],
    );
    Widget statistic(IconData icon, String count, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(count, style: text.titleMedium),
              Text(label, style: text.labelSmall),
            ],
          ),
        ),
      ],
    );
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          pair(
            Text('Device storage', style: text.labelSmall),
            Text('99.6 / 128 GB used', style: text.labelSmall),
          ),
          pair(
            Text('28.4 GB free', style: text.headlineMedium),
            Text('On-device only', style: text.bodySmall),
          ),
          LinearProgressIndicator(
            value: .75,
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            backgroundColor: theme.colorScheme.surfaceContainer,
          ),
          Column(
            spacing: 4,
            children: [
              const Divider(),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: statistic(Icons.photo_outlined, '4,182', 'Photos'),
                  ),
                  Expanded(
                    child: statistic(Icons.videocam_outlined, '194', 'Videos'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
