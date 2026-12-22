import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../models/session_summary.dart';
import '../../services/local_state.dart';
import '../summary/summary_screen.dart';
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

  SessionSummary? summary;
  void finish() {
    final value = SessionSummary.fromSession(session);
    LocalScope.of(context)?.record(value, session);
    setState(() {
      summary = value;
      results = true;
    });
  }

  void back() {
    if (busy) return;
    if (results) {
      Navigator.pop(context);
    } else if (session.applied) {
      finish();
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

  Widget previewGrid(List<int> ids) => SliverGrid.builder(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
        restore: () => setState(() => session.restore(id)),
      );
    },
  );
  Future<void> confirm(List<int> ids, List<int> moves) async {
    if (busy) return;
    if (ids.isEmpty && moves.isEmpty) {
      finish();
      return;
    }
    setState(() => asking = true);
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: Text(moves.isEmpty ? 'Delete permanently?' : 'Confirm changes?'),
        content: Text(
          (moves.isEmpty
                  ? ''
                  : 'Move ${moves.length} to ${session.destination!.path} first. ') +
              (ids.isEmpty
                  ? 'Android may request access.'
                  : 'Delete ${ids.length} selected ${ids.length == 1 ? 'photo' : 'photos'} from this device? This cannot be undone. Android may ask for approval in several batches.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ids.isEmpty ? organize : remove,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(ids.isEmpty ? 'Move photos' : 'Delete permanently'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() => asking = false);
    if (approved != true) return;
    final request = session.confirm(ids, moves);
    setState(() {});
    await request;
    if (mounted) finish();
  }

  @override
  Widget build(BuildContext context) {
    if (results) {
      return SummaryScreen(
        summary: summary!,
        retry: () => setState(() => results = false),
        again: () => Navigator.pop(context, true),
      );
    }
    final ids = session.queue.toList();
    final moves = session.moves.toList();
    final text = Theme.of(context).textTheme;
    final size = session.estimate();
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
                                  if (session.organizing) ...[
                                    Text('Destination', style: text.bodySmall),
                                    Text(
                                      session.destination!.path,
                                      style: text.titleMedium,
                                    ),
                                    Text('Kept · ${session.kept}'),
                                    Text('Skipped · ${session.skipped}'),
                                    Text('Delete', style: text.titleMedium),
                                  ],
                                  if (!session.applied && !session.organizing)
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
                                    '${session.kept} kept${size == null ? "" : " · Estimated ${formatBytes(size)}"}',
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
                            previewGrid(ids),
                            if (session.organizing) ...[
                              SliverToBoxAdapter(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Move · ${moves.length}',
                                      style: text.titleMedium,
                                    ),
                                    if (moves.isNotEmpty)
                                      TextButton(
                                        onPressed: () => setState(
                                          () => session.restore(
                                            null,
                                            Choice.move,
                                          ),
                                        ),
                                        child: const Text('Deselect all moves'),
                                      ),
                                  ],
                                ),
                              ),
                              previewGrid(moves),
                            ],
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
                          onPressed: () => confirm(ids, moves),
                          child: Text(
                            moves.isNotEmpty
                                ? 'Confirm changes'
                                : ids.isEmpty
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
