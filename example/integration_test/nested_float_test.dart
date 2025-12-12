import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Test float:false packing in the actual NestedGridExample
/// 
/// Run: flutter test integration_test/nested_float_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('float:false in green nested grid (sub1) - drag s1-0 down and release', 
      timeout: const Timeout(Duration(seconds: 30)), (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NestedGridExample(),
      ),
    );
    await tester.pumpAndSettle();

    // Find the green nested grid (sub1)
    final sub1GridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub1');
    final sub1Grid = tester.widget<AutoGrid>(sub1GridFinder);
    final sub1Controller = sub1Grid.controller!;

    debugPrint('=== Initial State (sub1) ===');
    debugPrint('float=${sub1Controller.float}');
    for (final node in sub1Controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    // Verify float is false
    expect(sub1Controller.float, isFalse);

    // Get initial y of s1-0
    final initialY = sub1Controller.getNode('s1-0')!.y;
    debugPrint('s1-0 initial y=$initialY');

    // Find the "0" text widget inside s1-0
    final item0Finder = find.descendant(
      of: sub1GridFinder,
      matching: find.text('0'),
    );
    expect(item0Finder, findsOneWidget);

    final itemRect = tester.getRect(item0Finder);
    final gridRect = tester.getRect(sub1GridFinder);
    debugPrint('Item rect: $itemRect');
    debugPrint('Grid rect: $gridRect');

    // Drag down within the grid
    final startPos = itemRect.center;
    final endPos = Offset(startPos.dx, startPos.dy + 80); // Drag down ~2 rows
    debugPrint('Dragging from $startPos to $endPos');

    final gesture = await tester.startGesture(startPos);
    await tester.pump(const Duration(milliseconds: 100));

    const steps = 20;
    for (var i = 1; i <= steps; i++) {
      final progress = i / steps;
      final currentPos = Offset.lerp(startPos, endPos, progress)!;
      await gesture.moveTo(currentPos);
      await tester.pump(const Duration(milliseconds: 50));
      
      final node = sub1Controller.getNode('s1-0')!;
      debugPrint('Step $i (${(progress * 100).toInt()}%): y=${node.y} moving=${node.moving}');
    }

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('=== After Release ===');
    for (final node in sub1Controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    final finalY = sub1Controller.getNode('s1-0')!.y;
    debugPrint('s1-0 final y=$finalY');

    // With float=false, item should pack back to original row (or top)
    expect(finalY, equals(initialY), 
        reason: 'With float=false, item should pack back to y=$initialY after release');
  });
}
