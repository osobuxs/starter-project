import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/widgets/app_swipe_pages.dart';

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: AppSwipePages(
                index: index,
                onPageChanged: (page) => setState(() => index = page),
                children: const [_Counter('A'), _Counter('B'), _Counter('C')],
              ),
            ),
            BottomNavigationBar(
              currentIndex: index,
              onTap: (page) => setState(() => index = page),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.looks_one), label: 'uno'),
                BottomNavigationBarItem(icon: Icon(Icons.looks_two), label: 'dos'),
                BottomNavigationBarItem(icon: Icon(Icons.looks_3), label: 'tres'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Page with local state, to check pages stay alive.
class _Counter extends StatefulWidget {
  final String name;

  const _Counter(this.name);

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => Center(
        child: TextButton(
          onPressed: () => setState(() => taps++),
          child: Text('${widget.name}$taps'),
        ),
      );
}

void main() {
  testWidgets('swiping changes the selected tab', (tester) async {
    await tester.pumpWidget(const _Host());
    expect(find.text('A0'), findsOneWidget);

    await tester.fling(find.text('A0'), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('B0'), findsOneWidget);
    final bar = tester.widget<BottomNavigationBar>(
      find.byType(BottomNavigationBar),
    );
    expect(bar.currentIndex, 1);
  });

  testWidgets('tapping the bar moves the pages and keeps their state',
      (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.text('A0'));
    await tester.pump();
    expect(find.text('A1'), findsOneWidget);

    await tester.tap(find.text('tres'));
    await tester.pumpAndSettle();
    expect(find.text('C0'), findsOneWidget);

    await tester.tap(find.text('uno'));
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
  });
}
