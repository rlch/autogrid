import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test to demonstrate early collision detection bug.
/// 
/// BUG: When dragging widget down, collision happens at ~50% overlap 
/// instead of respecting the dragPause/delay properly.
/// 
/// Run with: flutter test integration_test/early_collision_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drag item in blue nested grid (sub2) down - collision happens too early', 
      timeout: const Timeout(Duration(seconds: 60)), (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NestedGridExample(),
      ),
    );

    await tester.pumpAndSettle();

    // Find the blue nested grid (sub2) to get its controller
    final sub2GridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub2');
    final sub2Grid = tester.widget<AutoGrid>(sub2GridFinder);
    final sub2Controller = sub2Grid.controller!;

    debugPrint('=== Initial State ===');
    for (final node in sub2Controller.nodes) {
      debugPrint('Node ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    // s2-1 is at x:1, y:1, w:2, h:1 - we'll drag it down
    final s2_0_Initial = sub2Controller.getNode('s2-0')!;
    final s2_1_Initial = sub2Controller.getNode('s2-1')!;
    
    debugPrint('s2-0 initial: (${s2_0_Initial.x}, ${s2_0_Initial.y}) ${s2_0_Initial.w}x${s2_0_Initial.h}');
    debugPrint('s2-1 initial: (${s2_1_Initial.x}, ${s2_1_Initial.y}) ${s2_1_Initial.w}x${s2_1_Initial.h}');

    // Find the "1" text widget that's inside the blue nested grid (s2-1)
    final item1Finder = find.descendant(
      of: sub2GridFinder,
      matching: find.text('1'),
    );
    expect(item1Finder, findsOneWidget, reason: 'Should find s2-1 item with text "1"');
    
    final item1Rect = tester.getRect(item1Finder);
    debugPrint('s2-1 text rect: $item1Rect');

    // Get the nested grid bounds to know how far to drag
    final sub2Rect = tester.getRect(sub2GridFinder);
    debugPrint('Sub2 grid rect: $sub2Rect');

    debugPrint('\n=== Starting Drag DOWN ===');

    // Start drag from center of s2-1
    final startPos = item1Rect.center;
    // Drag down - 1.5x the distance to bottom of grid
    final dragDistance = (sub2Rect.bottom - startPos.dy) * 1.5;
    final endPos = Offset(startPos.dx, startPos.dy + dragDistance);
    debugPrint('Drag distance: $dragDistance px');

    final gesture = await tester.startGesture(startPos);
    await tester.pump(const Duration(milliseconds: 100));

    // Track when collisions happen
    int? firstCollisionStep;
    Offset? firstCollisionPos;

    const steps = 30;
    for (var i = 1; i <= steps; i++) {
      final progress = i / steps;
      final currentPos = Offset.lerp(startPos, endPos, progress)!;
      await gesture.moveTo(currentPos);
      await tester.pump(const Duration(milliseconds: 50));

      final s2_0_Now = sub2Controller.getNode('s2-0')!;
      final s2_1_Now = sub2Controller.getNode('s2-1');
      
      // Check if s2-1 jumped to y=1 (early collision!)
      // We're dragging it down, it shouldn't move to y=1 until much later
      final s2_1_Jumped = s2_1_Now != null && s2_1_Now.y == 1;
      
      final log = 'Step $i (${(progress * 100).toInt()}%): '
          'mouse=${currentPos.dy.toInt()} '
          's2-0=(${s2_0_Now.x},${s2_0_Now.y}) '
          's2-1=${s2_1_Now != null ? "(${s2_1_Now.x},${s2_1_Now.y})" : "LEFT GRID"}';
      
      if (s2_1_Jumped) {
        if (firstCollisionStep == null) {
          firstCollisionStep = i;
          firstCollisionPos = currentPos;
          debugPrint('>>> EARLY COLLISION at step $i (${(progress * 100).toInt()}%)!');
          debugPrint('    Mouse position: $currentPos');
          debugPrint('    s2-1 jumped to y=1 too early!');
        }
        debugPrint('$log [COLLISION!]');
      } else {
        debugPrint(log);
      }
    }

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('\n=== Final State ===');
    for (final node in sub2Controller.nodes) {
      debugPrint('Node ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    debugPrint('\n=== Summary ===');
    if (firstCollisionStep != null) {
      final percentage = (firstCollisionStep / steps * 100).toInt();
      debugPrint('COLLISION detected at step $firstCollisionStep of $steps ($percentage%)');
      debugPrint('Mouse position at collision: $firstCollisionPos');
      debugPrint('This is TOO EARLY - collision should respect proper overlap detection');
      
      // This test EXPECTS to detect the bug - collision happens too early (~50%)
      // With proper behavior, collision should happen later or respect dragPause
      expect(
        firstCollisionStep < steps * 0.8, 
        isTrue, 
        reason: 'BUG CONFIRMED: Collision at ${percentage}% of drag (step $firstCollisionStep), should be later',
      );
    } else {
      debugPrint('No collision detected during drag');
    }
  });

}
