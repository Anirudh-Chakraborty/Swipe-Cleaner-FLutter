import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../services/gallery_service.dart';
import 'clean_session.dart';

class QuickClean extends StatefulWidget {
  const QuickClean({
    super.key,
    required this.gallery,
    required this.source,
    required this.total,
  });
  final GalleryService gallery;
  final String source;
  final int total;
  @override
  State<QuickClean> createState() => _QuickCleanState();
}

class _QuickCleanState extends State<QuickClean>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final session = CleanSession(
    widget.gallery,
    widget.source,
    widget.total,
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
  bool get ready =>
      bytes != null && !loading && !motion.isAnimating && !leaving && !finished;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    if (state == AppLifecycleState.resumed && !finished) {
      session.clearCache();
      load();
    }
  }

  Future<void> load() async {
    final token = ++generation;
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
        : Offset(
            MediaQuery.sizeOf(context).width *
                (choice == Choice.keep ? 1.3 : -1.3),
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

  void release(DragEndDetails details) {
    final dx = drag.dx;
    final speed = details.velocity.pixelsPerSecond;
    final horizontal = dx.abs() > drag.dy.abs() * 1.25;
    final fling =
        dx.abs() > 24 &&
        dx * speed.dx > 0 &&
        speed.dx.abs() > 900 &&
        speed.dx.abs() > speed.dy.abs();
    final far = dx.abs() > MediaQuery.sizeOf(context).width * .28;
    slide(
      horizontal && (far || fling)
          ? (dx < 0 ? Choice.delete : Choice.keep)
          : null,
    );
  }

  Future<void> exit() async {
    if (leaving) return;
    motion.stop();
    setState(() {
      leaving = true;
      drag = Offset.zero;
    });
    final leave =
        session.reviewed == 0 ||
        await showDialog<bool>(
              context: context,
              builder: (dialog) => AlertDialog(
                title: const Text('Discard decisions?'),
                content: const Text('Your photos will stay unchanged.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialog, false),
                    child: const Text('Cancel'),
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
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return problem(error!);
    if (bytes == null) return const Center(child: Text('No photos available'));
    final left = drag.dx < 0;
    final color = left ? remove : keep;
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
                if (drag.dx.abs() > 10 && drag.dx.abs() > drag.dy.abs() * 1.25)
                  ColoredBox(
                    color: color.withValues(alpha: .23),
                    child: Center(
                      child: Container(
                        color: color,
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          left ? 'DELETE' : 'KEEP',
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
    final marked = session.marked.length;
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
                            240 * MediaQuery.textScalerOf(context).scale(1))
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
                              'Quick Clean',
                              style: text.headlineMedium,
                            ),
                          ),
                          if (!finished)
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
                      if (finished) ...[
                        Text('Session complete', style: text.headlineLarge),
                        const Text('No photos were deleted.'),
                      ] else
                        SizedBox(height: height, child: card()),
                      const SizedBox(height: 12),
                      Text(
                        '${session.reviewed - marked} kept · $marked marked for deletion',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (!finished)
                            action(
                              Choice.delete,
                              remove,
                              'Delete',
                              Icons.delete_outline,
                            ),
                          undo,
                          if (!finished)
                            action(Choice.keep, keep, 'Keep', Icons.check),
                          if (finished)
                            FilledButton(
                              onPressed: exit,
                              child: const Text('Return Home'),
                            ),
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
