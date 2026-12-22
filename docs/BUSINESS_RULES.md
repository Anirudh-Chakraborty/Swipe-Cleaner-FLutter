# Session rules

| Gesture | Quick Clean | Organize Mode |
| --- | --- | --- |
| Left | Queue deletion | Queue deletion |
| Right | Keep in place | Queue move to chosen folder |
| Up | No decision | Keep in place |
| Down | No decision | Skip for this session |

1. Fix the session order at entry. Record at most one decision per photo. Progress counts reviewed photos, including skips, against the session total.
2. Before applying changes, undo returns the most recently decided photo to the deck and removes its decision from progress and review.
3. Keep and skip leave the original untouched. A skip records that the user deferred sorting the photo.
4. Moves require a selected destination. Recheck access when applying them. Preserve both files on a name collision and report an unresolved move.
5. Review identifies the exact photos and intended actions. Removing a queued change leaves the photo untouched. Leaving or canceling before submission applies nothing.
6. Permanent deletion requires explicit approval of the reviewed selection and any required Android confirmation. If the selection changes, obtain fresh approval. Never treat a dismissed prompt as success.
7. Record completed, canceled, unavailable and failed outcomes separately. Retry only unresolved items after review. Undo applies to pending decisions only.

## Continuing a review

Only keeps (including changes explicitly restored to keep), confirmed deletions, completed moves and photos already in the destination count toward future progress. Undo removes a decision before saving. Skipped, unavailable, failed, cancelled and pending items remain eligible. Save and exit discards queued changes without applying them. Discard leaves prior progress intact.

Continue queries currently accessible photos newest first, including newly visible items. Missing albums and restricted access never erase history. Start Fresh forgets only the selected combination. Clearing every combination requires confirmation in Settings. Neither action resets statistics or changes media.
