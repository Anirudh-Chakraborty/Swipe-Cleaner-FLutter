import 'package:flutter/gestures.dart' show DeviceGestureSettings;

import '../review/review_screen.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../services/gallery_service.dart';
import 'clean_session.dart';
import '../../services/local_state.dart';

class QuickClean extends StatefulWidget {
  const QuickClean({
    super.key,
    required this.gallery,
    required this.source,
    required this.total,
    this.albumId,
    this.destination,
  });
  final GalleryService gallery;
  final String source;
  final int total;
  final String? albumId;
  final Destination? destination;
  @override
  State<QuickClean> createState() => _QuickCleanState();
}

class _QuickCleanState extends State<QuickClean>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final session = CleanSession(
    widget.gallery,
    widget.source,
    widget.total,
    albumId: widget.albumId,
    destination: widget.destination,
  );
  late final motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 210),
  );
  Offset drag = Offset.zero;
  Uint8List? bytes;
  String? error;
  bool finished = false, leaving = false, loading = false;
  int generation = 0;
  // Only recompute decision totals when loading a card, never on animation frames.
  String counts = '';
  String decisionCounts() {
    final marked = session.marked.length;
    if (!session.organizing) {
      return '${session.reviewed - marked} kept · $marked marked for deletion';
    }
    final moving = session.moves.length;
    return '$moving ${moving == 1 ? "move" : "moves"} · $marked ${marked == 1 ? "deletion" : "deletions"} · ${session.kept} kept · ${session.skipped} skipped';
  }

  bool get ready =>
      bytes != null && !loading && !motion.isAnimating && !leaving && !finished;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) start();
    });
  }

  bool starting = true;
  Future<void> start() async {
    final state = LocalScope.of(context);
    final key = session.checkpointKey;
    final count = state?.reviewedCount(key) ?? 0;
    if (state != null && count > 0) {
      final resume = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Review Progress'),
          content: Text('Previously reviewed: $count'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Start Fresh'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Continue where you left off'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (resume == null) {
        Navigator.pop(context);
        return;
      }
      if (resume) {
        session.previouslyReviewed = state.reviewedIds(key);
      } else {
        await state.clearProgress(key);
        if (!mounted) return;
        if (state.saveFailed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not reset review progress')),
          );
          Navigator.pop(context);
          return;
        }
      }
    }
    starting = false;
    load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    session.close();
    motion.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !starting && !finished) {
      session.clearCache();
      load();
    }
  }

  Future<void> load() async {
    final token = ++generation;
    counts = decisionCounts();
    motion.stop();
    setState(() {
      drag = Offset.zero;
      bytes = null;
      error = null;
      loading = true;
      finished = false;
    });
    String? issue;
    Uint8List? photo;
    try {
      if (await widget.gallery.access() == PhotoAccess.denied) {
        issue = 'Photo access revoked';
      } else {
        if (!mounted || token != generation) return;
        await session.loadPage();
        if (!mounted || token != generation) return;
        if (session.current != null) {
          photo = await session.preview();
          if (photo == null || photo.isEmpty) {
            photo = null;
            issue = await widget.gallery.access() == PhotoAccess.denied
                ? 'Photo access revoked'
                : 'Preview unavailable';
          }
        }
      }
    } catch (_) {
      issue = 'Could not load photos';
    }
    if (!mounted || token != generation) return;
    setState(() {
      loading = false;
      error = issue;
      bytes = photo;
      finished =
          issue == null && session.remaining == 0 && session.reviewed > 0;
    });
  }

  Future<void> slide(Choice? choice) async {
    if (!ready) return;
    final id = session.current!;
    final end = choice == null
        ? Offset.zero
        : session.organizing && (choice == Choice.keep || choice == Choice.skip)
        ? Offset(
            drag.dx,
            MediaQuery.sizeOf(context).height *
                (choice == Choice.keep ? -1 : 1),
          )
        : Offset(
            MediaQuery.sizeOf(context).width *
                (choice == Choice.delete ? -1.3 : 1.3),
            drag.dy,
          );
    final start = drag;
    void move() {
      setState(() {
        drag = Offset.lerp(start, end, Curves.easeOut.transform(motion.value))!;
      });
    }

    motion.addListener(move);
    try {
      await motion.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    } finally {
      if (mounted) motion.removeListener(move);
    }
    if (!mounted || leaving) return;
    if (choice != null) {
      session.decide(id, choice);
      load();
    } else {
      setState(() {
        drag = Offset.zero;
      });
    }
  }

  Choice? direction(double threshold, [Offset speed = Offset.zero]) {
    final vertical = drag.dy.abs() > drag.dx.abs() * 1.25;
    if (vertical && !session.organizing) return null;
    if (!vertical && drag.dx.abs() <= drag.dy.abs() * 1.25) return null;
    final delta = vertical ? drag.dy : drag.dx;
    final velocity = vertical ? speed.dy : speed.dx;
    final fling =
        delta.abs() > 24 &&
        delta * velocity > 0 &&
        velocity.abs() > 900 &&
        velocity.abs() > (vertical ? speed.dx : speed.dy).abs();
    if (delta.abs() <= threshold && !fling) return null;
    if (vertical) return delta < 0 ? Choice.keep : Choice.skip;
    return delta < 0
        ? Choice.delete
        : session.organizing
        ? Choice.move
        : Choice.keep;
  }

  void release(DragEndDetails details) => slide(
    direction(
      MediaQuery.sizeOf(context).width * .28,
      details.velocity.pixelsPerSecond,
    ),
  );
  Future<void> exit() async {
    if (leaving) return;
    motion.stop();
    setState(() {
      leaving = true;
      drag = Offset.zero;
    });
    final state = LocalScope.of(context);
    final canSave = state != null && session.resolvedIds.isNotEmpty;
    bool save = false;
    final leave =
        session.reviewed == 0 ||
        await showDialog<bool>(
              context: context,
              builder: (dialog) => AlertDialog(
                scrollable: true,
                title: Text(canSave ? 'Leave session?' : 'Discard decisions?'),
                content: Text(
                  canSave
                      ? 'Save kept photos as reviewed. Pending changes will be discarded. Your photos will stay unchanged.'
                      : 'Your photos will stay unchanged.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Cancel'),
                  ),
                  if (canSave)
                    FilledButton(
                      onPressed: () {
                        save = true;
                        Navigator.pop(dialog, true);
                      },
                      child: const Text('Save and exit'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, true),
                    child: const Text('Discard'),
                  ),
                ],
              ),
            ) ==
            true;
    if (!mounted) return;
    if (save && state != null) {
      await state.savePosition(session);
      if (!mounted) return;
      if (state.saveFailed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save progress')),
        );
        setState(() => leaving = false);
        return;
      }
    }
    if (leave) {
      Navigator.pop(context);
    } else {
      setState(() {
        leaving = false;
      });
    }
  }

  Widget problem(String message) => Center(
    child: SingleChildScrollView(
      child: Column(
        children: [
          Text(message),
          TextButton(
            onPressed: () {
              session.clearCache();
              load();
            },
            child: const Text('Retry'),
          ),
          if (message == 'Photo access revoked')
            TextButton(
              onPressed: widget.gallery.openSettings,
              child: const Text('Open settings'),
            ),
          if (message == 'Preview unavailable')
            TextButton(
              onPressed: () {
                session.omitUnavailable();
                load();
              },
              child: const Text('Skip unavailable photo'),
            ),
        ],
      ),
    ),
  );

  Widget card() {
    if (starting) return const SizedBox.shrink();
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null) return problem(error!);
    if (bytes == null) return const Center(child: Text('No photos available'));
    final intent = direction(10);
    final color = switch (intent) {
      Choice.delete => remove,
      Choice.keep => keep,
      Choice.move => organize,
      _ => Colors.blueGrey,
    };
    return GestureDetector(
      key: ValueKey(session.current),
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (event) {
        if (ready) {
          setState(() {
            drag += event.delta;
          });
        }
      },
      onPanCancel: () => slide(null),
      onPanEnd: release,
      child: Transform.translate(
        offset: drag,
        child: Transform.rotate(
          angle: (drag.dx / 2300).clamp(-.16, .16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                ),
                Image.memory(
                  bytes!,
                  fit: BoxFit.contain,
                  semanticLabel: 'Photo preview',
                  errorBuilder: (_, _, _) {
                    final token = generation;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && generation == token) {
                        setState(() {
                          bytes = null;
                          error = 'Preview unavailable';
                        });
                      }
                    });
                    return const SizedBox();
                  },
                ),
                if (intent != null)
                  ColoredBox(
                    color: color.withValues(alpha: .23),
                    child: Center(
                      child: Container(
                        color: color,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          intent.name.toUpperCase(),
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(color: Colors.white),
                        ),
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (finished) {
      return ReviewScreen(session: session, onResume: load, onDiscard: exit);
    }

    final busy = motion.isAnimating || leaving;
    final undo = TextButton.icon(
      onPressed: session.reviewed == 0 || busy || loading
          ? null
          : () {
              session.undo();
              load();
            },
      icon: const Icon(Icons.undo),
      label: const Text('Undo'),
    );
    Widget action(Choice choice, Color color, String label, IconData icon) =>
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
          ),
          onPressed: ready ? () => slide(choice) : null,
          icon: Icon(icon),
          label: Text(label),
        );
    return PopScope(
      canPop: session.reviewed == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) exit();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LayoutBuilder(
              builder: (context, box) {
                final height =
                    (box.maxHeight -
                            (session.organizing ? 350 : 240) *
                                MediaQuery.textScalerOf(context).scale(1))
                        .clamp(200.0, double.infinity);
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: exit,
                            tooltip: 'Back',
                            icon: const Icon(Icons.arrow_back),
                          ),
                          Expanded(
                            child: Text(
                              session.organizing ? 'Organize' : 'Quick Clean',
                              style: text.headlineMedium,
                            ),
                          ),

                          TextButton(
                            onPressed: busy
                                ? null
                                : () {
                                    generation++;
                                    session.clearCache();
                                    setState(() {
                                      bytes = null;
                                      finished = true;
                                      loading = false;
                                    });
                                  },
                            child: const Text('Finish'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${widget.source} · ${session.reviewed} of ${session.total} reviewed',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: session.progress),
                      const SizedBox(height: 16),
                      if (session.organizing)
                        Text('Move to ${widget.destination!.path}'),
                      SizedBox(
                        height: height,
                        child: session.organizing
                            ? MediaQuery(
                                data: MediaQuery.of(context).copyWith(
                                  gestureSettings: const DeviceGestureSettings(
                                    touchSlop: 5,
                                  ),
                                ),
                                child: card(),
                              )
                            : card(),
                      ),
                      const SizedBox(height: 12),
                      Text(counts, style: text.bodyMedium),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          action(
                            Choice.delete,
                            remove,
                            'Delete',
                            Icons.delete_outline,
                          ),
                          if (session.organizing) ...[
                            action(
                              Choice.move,
                              organize,
                              'Move',
                              Icons.folder_open,
                            ),
                            action(
                              Choice.skip,
                              Colors.blueGrey,
                              'Skip',
                              Icons.arrow_downward,
                            ),
                          ],
                          undo,

                          action(Choice.keep, keep, 'Keep', Icons.check),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
