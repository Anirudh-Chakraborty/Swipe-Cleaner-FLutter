import 'package:material_ui/material_ui.dart';

import '../../services/gallery_service.dart';
import '../../shared/widgets/layout.dart';
import '../cleaner/quick_clean.dart';

class Organizer extends StatefulWidget {
  const Organizer(this.gallery, {super.key});
  final FolderGallery gallery;
  @override
  State<Organizer> createState() => _OrganizerState();
}

class _OrganizerState extends State<Organizer> {
  late Future<List<Album>> albums = widget.gallery.albums();
  Album? source;
  Destination? target;
  void refresh() => setState(() {
    source = null;
    target = null;
    albums = widget.gallery.albums();
  });
  Future<void> create(List<Album> rows) async {
    String name = '';
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) {
          final valid =
              validFolder(name) &&
              !rows.any(
                (a) =>
                    a.path.toLowerCase() ==
                    'pictures/swipe cleaner/${name.toLowerCase()}/',
              );
          return AlertDialog(
            scrollable: true,
            title: const Text('New folder'),
            content: TextField(
              autofocus: true,
              maxLength: 64,
              onChanged: (v) => update(() => name = v),
              decoration: InputDecoration(
                labelText: 'Folder name',
                errorText: name.isEmpty || valid
                    ? null
                    : 'Use a unique, safe folder name',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(ctx, name) : null,
                child: const Text('Create'),
              ),
            ],
          );
        },
      ),
    );
    if (mounted && value != null) {
      setState(
        () => target = (path: 'Pictures/Swipe Cleaner/$value/', create: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return ScreenLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Row(
            children: [
              const BackButton(),
              Expanded(
                child: Text('Organize Photos', style: theme.headlineMedium),
              ),
            ],
          ),
          FutureBuilder<List<Album>>(
            future: albums,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Column(
                  children: [
                    Text(
                      snapshot.hasError
                          ? 'Check photo access. Moving requires Android 11 or newer.'
                          : 'No photos available',
                    ),
                    TextButton(onPressed: refresh, child: const Text('Retry')),
                  ],
                );
              }
              final rows = snapshot.data!;
              final all = (
                path: 'All Photos',
                count: rows.fold<int>(0, (n, a) => n + a.count),
                id: '',
                writable: false,
              );
              final selected = source ?? all;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text('Source album', style: theme.titleMedium),
                  Panel(
                    child: DropdownButton<Album>(
                      isExpanded: true,
                      itemHeight: null,
                      value: selected,
                      items: [
                        for (final a in [all, ...rows])
                          DropdownMenuItem(
                            value: a,
                            child: Text('${a.path} · ${a.count}'),
                          ),
                      ],
                      onChanged: (a) => setState(() => source = a),
                    ),
                  ),
                  Text('Move to', style: theme.titleMedium),
                  if (target != null)
                    Text(target!.path, style: theme.titleMedium),
                  OutlinedButton.icon(
                    onPressed: () => create(rows),
                    icon: const Icon(Icons.create_new_folder_outlined),
                    label: const Text('New folder'),
                  ),
                  Text(
                    'Folders are created with the first move. Empty folders may not appear in other gallery apps. Only primary storage in Pictures and DCIM is supported.',
                    style: theme.bodySmall,
                  ),
                  FilledButton(
                    onPressed: target == null
                        ? null
                        : () async {
                            final again = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => QuickClean(
                                  gallery: widget.gallery,
                                  source: selected.path,
                                  total: selected.count,
                                  albumId: selected.id.isEmpty
                                      ? null
                                      : selected.id,
                                  destination: target,
                                ),
                              ),
                            );
                            if (!context.mounted) return;
                            if (again == true) {
                              refresh();
                            } else {
                              Navigator.pop(context);
                            }
                          },
                    child: const Text('Start organizing'),
                  ),
                  for (final a in rows.where((a) => a.writable))
                    Panel(
                      child: ListTile(
                        leading: const Icon(Icons.folder_open),
                        title: Text(a.path),
                        selected: target?.path == a.path,
                        onTap: () => setState(
                          () => target = (path: a.path, create: false),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
