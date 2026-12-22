import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../services/gallery_service.dart';
import '../cleaner/clean_session.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.session,
    required this.onResume,
    required this.onDiscard,
  });
  final CleanSession session;
  final VoidCallback onResume, onDiscard;
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  CleanSession get session => widget.session;
  bool results = false, asking = false;
  bool get busy => asking || session.submitting;

  void back() {
    if (busy) return;
    if (results) {
      Navigator.pop(context);
    } else if (session.applied) {
      setState(() => results = true);
    } else if (session.remaining > 0) {
      widget.onResume();
    } else if (session.reviewed > 0) {
      undo();
    } else {
      widget.onResume();
    }
  }

  void undo() {
    session.undo();
    widget.onResume();
  }

  Future<void> confirm(List<int> ids) async {
    if (busy) return;
    if (ids.isEmpty) {
      setState(() => results = true);
      return;
    }
    setState(() => asking = true);
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: Text(
          'Delete ${ids.length} selected ${ids.length == 1 ? 'photo' : 'photos'} from this device? This cannot be undone. Android may ask for approval in several batches.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: remove,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => asking = false);
    if (approved != true) return;
    final request = session.confirm(ids);
    setState(() {});
    await request;
    if (mounted) setState(() => results = true);
  }

  String storage(int bytes) => bytes < 1000
      ? '$bytes B'
      : bytes < 1000000
      ? '${(bytes / 1000).toStringAsFixed(1)} KB'
      : '${(bytes / 1000000).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final ids = session.queue.toList();
    final text = Theme.of(context).textTheme;
    final size = session.estimate(deleted: results);
    return PopScope(
      canPop: results,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: session.submitting
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Processing photos and waiting for Android approval…',
                        ),
                      ],
                    ),
                  )
                : results
                ? ListView(
                    children: [
                      const SizedBox(height: 40),
                      Icon(
                        ids.isEmpty
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        size: 56,
                        color: ids.isEmpty ? keep : organize,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Session results',
                        textAlign: TextAlign.center,
                        style: text.headlineLarge,
                      ),
                      if (size != null)
                        Text(
                          'Estimated space reclaimed · ${storage(size)}',
                          textAlign: TextAlign.center,
                        ),
                      const SizedBox(height: 24),
                      Card(
                        child: Column(
                          children: [
                            for (final row in [
                              ('Photos reviewed', session.reviewed),
                              ('Photos kept', session.kept),
                              (
                                'Photos deleted',
                                session.count(Outcome.deleted),
                              ),
                              ('Cancelled', session.count(Outcome.cancelled)),
                              ('Failed', session.count(Outcome.failed)),
                              (
                                'Already unavailable',
                                session.count(Outcome.unavailable),
                              ),
                            ])
                              ListTile(
                                title: Text(row.$1),
                                trailing: Text(
                                  '${row.$2}',
                                  style: text.titleMedium,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (session.count(Outcome.failed) > 0)
                        const Text(
                          'Some deletions could not be verified. Check photo access before retrying.',
                        ),
                      if (ids.isNotEmpty)
                        OutlinedButton(
                          onPressed: () => setState(() => results = false),
                          child: Text('Review unresolved (${ids.length})'),
                        ),
                      FilledButton(
                        onPressed: back,
                        child: const Text('Return to Home'),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Back',
                            onPressed: back,
                            icon: const Icon(Icons.arrow_back),
                          ),
                          Expanded(
                            child: Text(
                              'Review & Confirm',
                              style: text.headlineMedium,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: CustomScrollView(
                          slivers: [
                            SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!session.applied)
                                    Text(
                                      'Session complete',
                                      style: text.bodySmall,
                                    ),
                                  Text(
                                    ids.length == 1
                                        ? '1 photo selected'
                                        : '${ids.length} photos selected',
                                    style: text.headlineLarge,
                                  ),
                                  Text(
                                    '${session.kept} kept${size == null ? "" : " · Estimated ${storage(size)}"}',
                                  ),
                                  Wrap(
                                    children: [
                                      if (!session.applied)
                                        TextButton(
                                          onPressed: widget.onDiscard,
                                          child: const Text("Return Home"),
                                        ),
                                      if (!session.applied &&
                                          session.reviewed > 0)
                                        TextButton(
                                          onPressed: undo,
                                          child: const Text('Undo'),
                                        ),
                                      if (ids.isNotEmpty)
                                        TextButton(
                                          onPressed: () =>
                                              setState(() => session.restore()),
                                          child: const Text('Deselect all'),
                                        ),
                                    ],
                                  ),
                                  Text(
                                    ids.isEmpty
                                        ? 'No photos selected for deletion.'
                                        : 'Tap a photo to preview. Tap the restore icon to keep it.',
                                    style: text.bodySmall,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ),
                            SliverGrid.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 3,
                                    crossAxisSpacing: 8,
                                    mainAxisSpacing: 8,
                                  ),
                              itemCount: ids.length,
                              itemBuilder: (context, index) {
                                final id = ids[index];
                                return _Tile(
                                  key: ValueKey(id),
                                  session: session,
                                  id: id,
                                  restore: () =>
                                      setState(() => session.restore(id)),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: ids.isEmpty
                              ? null
                              : FilledButton.styleFrom(
                                  backgroundColor: remove,
                                  foregroundColor: Colors.white,
                                ),
                          onPressed: () => confirm(ids),
                          child: Text(
                            ids.isEmpty
                                ? 'Finish session'
                                : ids.length == 1
                                ? 'Delete 1 photo'
                                : 'Delete ${ids.length} photos',
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  const _Tile({
    super.key,
    required this.session,
    required this.id,
    required this.restore,
  });
  final CleanSession session;
  final int id;
  final VoidCallback restore;
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  late final Future<Uint8List?> image = widget.session.gallery.thumbnail(
    widget.id,
  );
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Stack(
      fit: StackFit.expand,
      children: [
        FutureBuilder<Uint8List?>(
          future: image,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              return Icon(
                snapshot.connectionState == ConnectionState.done
                    ? Icons.broken_image_outlined
                    : Icons.image_outlined,
              );
            }
            return GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (dialog) => Dialog(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: InteractiveViewer(
                          child: Image.memory(data, width: double.infinity),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialog),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
              ),
              child: Image.memory(data, fit: BoxFit.cover),
            );
          },
        ),
        Align(
          alignment: Alignment.topRight,
          child: IconButton(
            tooltip: 'Restore photo',
            style: IconButton.styleFrom(
              backgroundColor: Colors.black54,
              foregroundColor: Colors.white,
            ),
            onPressed: widget.restore,
            icon: const Icon(Icons.restore_from_trash),
          ),
        ),
      ],
    ),
  );
}
