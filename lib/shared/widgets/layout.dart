import 'package:material_ui/material_ui.dart';

class ScreenLayout extends StatelessWidget {
  const ScreenLayout({super.key, required this.child, this.footer});
  final Widget child;
  final Widget? footer;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: LayoutBuilder(
            builder: (context, bounds) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: bounds.maxHeight),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        footer == null ? 24 : 56,
                        16,
                        24,
                      ),
                      child: child,
                    ),
                    if (footer != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                        child: footer,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = EdgeInsets.zero});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outline),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class DividedPanel extends StatelessWidget {
  const DividedPanel({super.key, required this.rows});
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(),
          rows[i],
        ],
      ],
    ),
  );
}
