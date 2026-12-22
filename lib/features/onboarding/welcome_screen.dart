import '../../services/local_state.dart';

import 'package:material_ui/material_ui.dart';

import '../../services/gallery_service.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/layout.dart';
import '../home/home_screen.dart';
import 'permissions_prompt.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.gallery});
  final GalleryService gallery;
  Future<void> _continue(BuildContext context) async {
    final proceed = await showDialog<bool>(
      context: context,
      barrierColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0xb3121213)
          : const Color(0x661c1c1e),
      builder: (_) => const PermissionsPrompt(),
    );
    if (context.mounted && proceed == true) {
      final state = LocalScope.of(context);
      final request = !(state?.onboarded ?? false);
      state?.finishOnboarding();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HomeScreen(gallery: gallery, requestAccess: request),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final prompting = ModalRoute.isCurrentOf(context) == false;
    return ScreenLayout(
      footer: Opacity(
        opacity: prompting ? 0.4 : 1,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              onPressed: () => _continue(context),
              child: const Text('Continue'),
            ),
            if (!prompting) ...[
              const SizedBox(height: 8),
              Text(
                'Requires local media permission to read your gallery',
                style: text.labelSmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
      child: Opacity(
        opacity: prompting ? 0.4 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Panel(
              child: Image.asset(
                'assets/swipe_cleaner.webp',
                width: 48,
                height: 48,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(height: 12),
            Text('Swipe Cleaner', style: text.headlineLarge),
            const SizedBox(height: 4),
            Text(
              'Declutter and organize your Android photo gallery with fast, deliberate gestures.',
              style: text.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (!prompting) ...[
              const SizedBox(height: 24),
              const DividedPanel(
                rows: [
                  _Feature(
                    Icons.west,
                    remove,
                    'Swipe to clean',
                    'Swipe left to mark for deletion, right to keep, and confirm in one batch.',
                  ),
                  _Feature(
                    Icons.folder_open,
                    organize,
                    'Sort into folders',
                    'Move photos directly into albums without leaving the viewer.',
                  ),
                  _Feature(
                    Icons.lock_outline,
                    keep,
                    '100% on-device',
                    'No accounts, no cloud uploads, and no ads. Your photos stay local.',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature(this.icon, this.color, this.title, this.description);
  final IconData icon;
  final Color color;
  final String title, description;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Icon(icon, color: color, size: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(description, style: text.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
