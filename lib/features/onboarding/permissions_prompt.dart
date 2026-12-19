import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/layout.dart';

class PermissionsPrompt extends StatelessWidget {
  const PermissionsPrompt({super.key});
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    void preview() => Navigator.pop(context, true);
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(16),
      constraints: const BoxConstraints(maxWidth: 358),
      child: Panel(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xffecf0ff),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    size: 22,
                    color: Color(0xff003064),
                  ),
                ),
              ),
              Text(
                'Allow Swipe Cleaner to access photos and videos on this device?',
                style: text.titleMedium,
                textAlign: TextAlign.center,
              ),
              Text(
                'Swipe Cleaner reads and organizes your gallery locally. Nothing is ever uploaded or shared.',
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
              Text(
                'Preview only. No access will be requested.',
                style: text.labelSmall,
                textAlign: TextAlign.center,
              ),
              FilledButton(onPressed: preview, child: const Text('Allow all')),
              OutlinedButton(
                onPressed: preview,
                child: const Text('Allow limited access'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Don't allow"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
