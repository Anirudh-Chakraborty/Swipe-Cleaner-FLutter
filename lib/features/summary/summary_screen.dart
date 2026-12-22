import 'package:material_ui/material_ui.dart';

import '../../models/session_summary.dart';
import '../../shared/widgets/layout.dart';
import '../../core/theme/app_theme.dart';
import '../../services/local_state.dart';

String sessionTime(BuildContext context, DateTime date) {
  final labels = MaterialLocalizations.of(context);
  return '${labels.formatMediumDate(date)}, ${date.year} · ${TimeOfDay.fromDateTime(date).format(context)}';
}

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({
    super.key,
    required this.summary,
    this.retry,
    this.again,
  });
  final SessionSummary summary;
  final VoidCallback? retry, again;
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = summary;
    final pending = s.cancelled + s.failed;
    return ScreenLayout(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          const SizedBox(height: 16),
          Icon(
            pending == 0 ? Icons.check_circle_outline : Icons.info_outline,
            color: pending == 0 ? keep : organize,
            size: 56,
          ),
          Text(
            'Session results',
            textAlign: TextAlign.center,
            style: text.headlineLarge,
          ),
          Text(
            sessionTime(context, s.completed),
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
          if (s.bytes != null)
            Panel(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Estimated space reclaimed', style: text.bodySmall),
                  Text(formatBytes(s.bytes!), style: text.headlineLarge),
                ],
              ),
            ),
          DividedPanel(
            rows: [
              for (final row in [
                ('Photos reviewed', s.reviewed),
                ('Photos kept', s.kept),
                ('Photos deleted', s.deleted),
                ('Cancelled', s.cancelled),
                ('Failed', s.failed),
                ('Already unavailable', s.unavailable),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(row.$1)),
                      Text('${row.$2}', style: text.titleMedium),
                    ],
                  ),
                ),
            ],
          ),
          if (LocalScope.of(context)?.saveFailed == true)
            const Text('Could not save local statistics.'),
          if (retry != null && pending > 0) ...[
            if (s.failed > 0)
              const Text(
                'Some deletions could not be verified. Check photo access before retrying.',
              ),
            OutlinedButton(
              onPressed: retry,
              child: Text('Review unresolved ($pending)'),
            ),
          ],
          if (again != null)
            FilledButton(
              onPressed: again,
              child: const Text('Start Another Session'),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Return to Home'),
          ),
        ],
      ),
    );
  }
}
