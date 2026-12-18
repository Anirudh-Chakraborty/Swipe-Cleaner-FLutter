# Planned architecture

Flutter owns the session. Android owns access to shared media and any required consent dialogs.

| Existing location | Responsibility |
| --- | --- |
| lib/features/home, cleaner, organizer | Start a session, choose a destination and translate gestures into decisions. |
| lib/models | Represent stable photo IDs, mode, ordered decisions, destination and per-item outcomes in Dart. |
| lib/features/review, summary | Display proposed changes and report verified results. |
| lib/services | List accessible media, fetch bounded thumbnails and submit a reviewed batch through an injectable gallery interface. |
| lib/core/theme, lib/shared/widgets | Share Stitch-derived styling and recurring controls. |

Keep the session list and decision history in one Dart state owner. Derive the cursor, progress and review queues from that history. Widgets submit actions to the owner. Undo removes the latest decision. Keep pending state in memory for the initial implementation.

Use a Flutter platform channel when native support is required. Java receives media identifiers and the reviewed operation, calls Android media APIs and returns per-item outcomes to Dart. Keep thumbnail loading off the UI thread. Allow one active submission at a time and reconcile results before offering a retry. Use a fake gallery service in Dart tests.
