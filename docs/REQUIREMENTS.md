# Product requirements

Swipe Cleaner helps a person sort photos available on their Android device without an account or network connection.

## V1 · Quick Clean

Start a session from accessible local photos. Present one photo at a time with progress through the session. A left swipe queues deletion and a right swipe keeps the original. Undo restores the previous photo and its prior progress.

Show the deletion queue before applying changes. Let the user remove items and explicitly confirm the remaining batch. Obtain Android system confirmation wherever required. Finish with a summary of kept photos and actual deletion outcomes. An empty queue can finish without a deletion prompt.

## V2 · Organize Mode

Let the user select or create a writable destination folder before sorting. Swipe left to queue deletion, right to queue a move into the selected folder, up to keep the original in place, and down to skip the decision. Support undo, review pending moves and deletions, and summarize completed actions and skips.

## Acceptance across modes

Handle an empty gallery, limited or revoked access, disappearing photos and canceled system prompts. Users can leave review without modifying the gallery. Failed operations remain distinguishable from successful changes.

## Persistent review progress

Quick Clean and Organize Mode offer Continue where you left off and Start Fresh only for a saved source, mode and destination. Show the historical reviewed count. Save completed reviews offline and offer Save and exit for early keeps. Settings can clear all review progress after confirmation. Both resets preserve photos, statistics and preferences.
