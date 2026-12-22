import '../../services/local_state.dart';
import '../../models/session_summary.dart';
import '../summary/summary_screen.dart';
import '../settings/settings_screen.dart';
import '../organizer/organizer.dart';
import '../cleaner/quick_clean.dart';

import 'package:material_ui/material_ui.dart';

import '../../services/gallery_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/layout.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.gallery,
    this.requestAccess = true,
  });
  final GalleryService gallery;
  final bool requestAccess;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  GalleryCounts? counts;
  PhotoAccess? access;
  bool loading = true;
  bool requesting = false;
  Volume? volume;
  int generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh(request: widget.requestAccess);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !requesting) refresh();
  }

  Future<void> refresh({bool request = false}) async {
    final current = ++generation;
    LocalState.storage().then((value) {
      if (mounted && current == generation) setState(() => volume = value);
    });
    setState(() {
      loading = true;
      counts = null;
      access = null;
    });
    PhotoAccess? permission;
    GalleryCounts? data;
    try {
      requesting = request;
      permission = await widget.gallery.access();
      if (request && permission == PhotoAccess.denied && mounted) {
        permission = await widget.gallery.access(request: true);
      }
      requesting = false;
      if (!mounted || current != generation) return;
      if (permission != PhotoAccess.denied) {
        data = await widget.gallery.counts();
      }
    } catch (_) {
      requesting = false;
      try {
        permission = await widget.gallery.access();
      } catch (_) {
        permission = null;
      }
    }
    if (!mounted || current != generation) return;
    setState(() {
      access = permission;
      counts = data;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final local = LocalScope.of(context);
    final last = local?.last;
    final data = counts;
    final categories = [
      (Icons.photo_library_outlined, 'All Photos', data?.photos),
      (Icons.photo_camera_outlined, 'Camera', data?.camera),
      (Icons.screenshot, 'Screenshots', data?.screenshots),
      (Icons.movie_outlined, 'Videos', null),
      (Icons.collections_bookmark_outlined, 'Albums', data?.albums),
    ];
    final status = switch (access) {
      PhotoAccess.denied => 'Photo access denied',
      PhotoAccess.limited => 'Limited photo access',
      PhotoAccess.full => 'Full photo access',
      null => loading ? 'Loading gallery…' : 'Gallery unavailable',
    };
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Future<void> start(String source, int total) async {
      final again = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) =>
              QuickClean(gallery: widget.gallery, source: source, total: total),
        ),
      );
      if (!mounted) return;
      await refresh();
      final currentCounts = counts;
      if (mounted && again == true && currentCounts != null) {
        await start(source, switch (source) {
          'Camera' => currentCounts.camera,
          'Screenshots' => currentCounts.screenshots,
          _ => currentCounts.photos,
        });
      }
    }

    void unavailable() {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('This feature is unavailable for now.')),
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
                    Text(status, style: text.labelSmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: local == null
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SettingsScreen(
                            openSettings: widget.gallery.openSettings,
                          ),
                        ),
                      ),
                icon: const Icon(Icons.settings_outlined, size: 22),
              ),
            ],
          ),
          if (loading)
            const LinearProgressIndicator()
          else if (access == PhotoAccess.denied ||
              access == PhotoAccess.limited ||
              data == null ||
              data.photos == 0)
            Column(
              children: [
                if (access == PhotoAccess.denied) ...[
                  const Text('Allow photo access to see your gallery.'),
                  TextButton(
                    onPressed: () => refresh(request: true),
                    child: const Text('Try again'),
                  ),
                ] else if (data == null) ...[
                  const Text('Could not load photos'),
                  TextButton(onPressed: refresh, child: const Text('Retry')),
                ] else if (data.photos == 0)
                  const Text('No accessible photos'),
                if (access == PhotoAccess.denied ||
                    access == PhotoAccess.limited)
                  OutlinedButton(
                    onPressed: widget.gallery.openSettings,
                    child: const Text('Manage photo access'),
                  ),
              ],
            ),
          _StorageCard(data?.photos, volume),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              FilledButton.icon(
                onPressed: data == null
                    ? unavailable
                    : () => start('All Photos', data.photos),
                icon: const Icon(Icons.swipe_outlined, size: 20),
                label: const Text('Start Cleaning'),
              ),
              OutlinedButton.icon(
                onPressed: data == null || widget.gallery is! FolderGallery
                    ? unavailable
                    : () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                Organizer(widget.gallery as FolderGallery),
                          ),
                        );
                        if (mounted) await refresh();
                      },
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
                    onTap: count == null || name == 'Albums'
                        ? unavailable
                        : () => start(name, count),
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
                          Text(count?.toString() ?? '—', style: text.bodySmall),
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
              child: last == null
                  ? Text('No completed sessions yet', style: text.bodySmall)
                  : InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SummaryScreen(summary: last),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 4,
                        children: [
                          Text(
                            '${last.reviewed} ${last.reviewed == 1 ? 'photo' : 'photos'} reviewed · ${last.deleted} deleted',
                            style: text.titleMedium,
                          ),
                          Text(
                            sessionTime(context, last.completed),
                            style: text.bodySmall,
                          ),
                          if (last.bytes != null)
                            Text(
                              'Estimated ${formatBytes(last.bytes!)} reclaimed',
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard(this.photos, this.volume);
  final Volume? volume;
  final int? photos;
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
            Text('On-device only', style: text.bodySmall),
          ),
          if (volume case final v?) ...[
            Text('Internal data volume', style: text.bodySmall),
            Text(
              '${formatBytes(v.used)} / ${formatBytes(v.total)} used',
              style: text.headlineMedium,
            ),
            LinearProgressIndicator(value: v.fraction),
            pair(
              Text('${formatBytes(v.available)} available'),
              Text('${(100 * v.fraction).toStringAsFixed(1)}% used'),
            ),
          ] else
            const Text('Storage information unavailable'),
          Column(
            spacing: 4,
            children: [
              const Divider(),
              Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: statistic(
                      Icons.photo_outlined,
                      photos?.toString() ?? '—',
                      'Photos',
                    ),
                  ),
                  Expanded(
                    child: statistic(Icons.videocam_outlined, '—', 'Videos'),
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
