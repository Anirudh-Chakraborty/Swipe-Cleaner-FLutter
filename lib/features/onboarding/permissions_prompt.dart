import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/layout.dart';

class PermissionsPrompt extends StatelessWidget {
  const PermissionsPrompt({super.key});
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
                'Photo access',
                style: text.titleMedium,
                textAlign: TextAlign.center,
              ),
              Text(
                'Swipe Cleaner needs photo access to count photos and albums on this device. Nothing is uploaded.',
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Continue to gallery'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Not now"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
