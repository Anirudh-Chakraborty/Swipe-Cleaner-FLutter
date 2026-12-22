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

## Review checkpoints

LocalState adds an optional progress map to the existing SharedPreferences JSON alongside the session summary. Keys encode mode, MediaStore bucket ID (or built-in source name) and normalized destination path. Folder creation and subsequent selection share a key. Values hold inclusive sorted ID ranges, historical count, last resolved media ID and save time in epoch milliseconds. No action payloads are stored.

Only the active checkpoint expands to a set for constant-time membership checks. CleanSession starts at the latest accessible page and discounts reviewed matches as it scans. The remaining count can shrink during paging. This avoids assuming missing IDs are still accessible. Scanning a long reviewed prefix costs one pass over its metadata, with the same three-preview window. MediaStore ID reuse after a database rebuild can require Start Fresh.
