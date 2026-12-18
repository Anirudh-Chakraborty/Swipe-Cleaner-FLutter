# Design handoff

All nine Stitch frames use a 390 × 884 reference canvas. Use the matching frame in [the inventory](SCREEN_INVENTORY.md) for each Flutter view. Treat the canvas as a comparison size and accommodate Android system insets and text scaling in implementation.

The design provides separate Quick Clean and Folder Swipe Mode frames. Compare the visible actions against the gesture table in [the business rules](../docs/BUSINESS_RULES.md). Review and summary serve different purposes: review presents pending decisions, while summary reports outcomes.

Typography, color, spacing, assets and component states await inspection of the individual frames. The source register records the verified project.
