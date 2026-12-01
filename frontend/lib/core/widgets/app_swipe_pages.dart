import 'package:flutter/material.dart';

/// Tab pages that can be changed by swiping sideways, kept in sync with a
/// bottom navigation bar. Every page stays alive, so switching tabs keeps
/// filters, scroll positions and loaded data (like the IndexedStack it
/// replaces).
class AppSwipePages extends StatefulWidget {
  /// Page currently selected in the bottom navigation bar.
  final int index;

  /// Called when the user swipes to another page.
  final ValueChanged<int> onPageChanged;
  final List<Widget> children;

  const AppSwipePages({
    super.key,
    required this.index,
    required this.onPageChanged,
    required this.children,
  });

  @override
  State<AppSwipePages> createState() => _AppSwipePagesState();
}

class _AppSwipePagesState extends State<AppSwipePages> {
  late final PageController _controller = PageController(
    initialPage: widget.index,
  );

  @override
  void didUpdateWidget(covariant AppSwipePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A tap on the bottom bar changes [index]: move the pages to it.
    if (!_controller.hasClients) return;
    final current = _controller.page?.round() ?? _controller.initialPage;
    if (widget.index != current) {
      _controller.animateToPage(
        widget.index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _controller,
      onPageChanged: (page) {
        if (page != widget.index) widget.onPageChanged(page);
      },
      children: [
        for (final child in widget.children) _KeepAlivePage(child: child),
      ],
    );
  }
}

class _KeepAlivePage extends StatefulWidget {
  final Widget child;

  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
