import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test using the actual NestedGridExample.
/// 
/// Run with: flutter test integration_test/drag_below_nested_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drag regular item below nested grids - using actual example', timeout: const Timeout(Duration(seconds: 30)), (tester) async {
    // Track mouse position for visual indicator
    final mousePosition = ValueNotifier<Offset?>(null);

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            const NestedGridExample(),
            // Mouse cursor indicator
            ValueListenableBuilder<Offset?>(
              valueListenable: mousePosition,
              builder: (context, pos, _) {
                if (pos == null) return const SizedBox.shrink();
                return Positioned(
                  left: pos.dx - 15,
                  top: pos.dy - 15,
                  child: IgnorePointer(
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.red.withOpacity(0.5),
                        border: Border.all(color: Colors.red, width: 3),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Find the regular item by looking for "Regular Item" text
    final regularItemFinder = find.text('Regular Item');
    expect(regularItemFinder, findsOneWidget);

    // Get the regular item's parent container
    final regularItem = find.ancestor(
      of: regularItemFinder,
      matching: find.byType(Container),
    ).first;
    final regularRect = tester.getRect(regularItem);

    debugPrint('Regular item rect: $regularRect');

    // First, drag the regular item DOWN to row 4 (below the nested grids)
    debugPrint('\n=== STEP 1: Drag regular item DOWN to row 4 ===');

    final startPos = Offset(regularRect.center.dx, regularRect.center.dy);
    final moveDownTarget = Offset(startPos.dx, startPos.dy + 250);

    var gesture = await tester.startGesture(startPos);
    await tester.pump();

    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(startPos, moveDownTarget, i / 10)!);
      await tester.pump();
    }

    await gesture.up();
    await tester.pumpAndSettle();

    // Now find the regular item again (it moved)
    final regularItemAfterMove = find.ancestor(
      of: find.text('Regular Item'),
      matching: find.byType(Container),
    ).first;
    final regularRectAfterMove = tester.getRect(regularItemAfterMove);

    debugPrint('Regular item after move: $regularRectAfterMove');

    // ========== STEP 2: Drag horizontally with mouse at BOTTOM ==========
    debugPrint('\n=== STEP 2: Drag horizontally with mouse at BOTTOM ===');

    // Find the main AutoGrid to get its controller
    final mainGridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
    final mainGrid = tester.widget<AutoGrid>(mainGridFinder);
    final mainController = mainGrid.controller!;

    // Record initial positions
    final nested1Initial = mainController.getNode('nested-1')!;
    final nested2Initial = mainController.getNode('nested-2')!;
    debugPrint('nested-1 initial: (${nested1Initial.x}, ${nested1Initial.y})');
    debugPrint('nested-2 initial: (${nested2Initial.x}, ${nested2Initial.y})');

    // Start from BOTTOM of regular widget
    final horizontalStart = Offset(regularRectAfterMove.center.dx, regularRectAfterMove.bottom - 5);
    final horizontalTarget = Offset(regularRectAfterMove.center.dx + 400, horizontalStart.dy);

    gesture = await tester.startGesture(horizontalStart);
    await tester.pump();

    // Drag right, checking for collisions
    bool collisionDetected = false;
    for (var i = 1; i <= 20; i++) {
      final currentPos = Offset.lerp(horizontalStart, horizontalTarget, i / 20)!;
      await gesture.moveTo(currentPos);
      mousePosition.value = currentPos;
      await tester.pump();

      final nested1Now = mainController.getNode('nested-1')!;
      final nested2Now = mainController.getNode('nested-2')!;
      final regularNow = mainController.getNode('regular')!;
      
      debugPrint('Step $i: regular=(${regularNow.x},${regularNow.y}) nested-1=(${nested1Now.x},${nested1Now.y}) nested-2=(${nested2Now.x},${nested2Now.y})');
      
      if (nested1Now.y != nested1Initial.y || nested2Now.y != nested2Initial.y ||
          nested1Now.x != nested1Initial.x || nested2Now.x != nested2Initial.x) {
        debugPrint('>>> COLLISION DETECTED at step $i!');
        collisionDetected = true;
      }
    }

    await gesture.up();
    await tester.pumpAndSettle();

    // Final assertions
    final nested1Final = mainController.getNode('nested-1')!;
    final nested2Final = mainController.getNode('nested-2')!;
    
    debugPrint('\n=== FINAL ===');
    debugPrint('nested-1: (${nested1Final.x}, ${nested1Final.y})');
    debugPrint('nested-2: (${nested2Final.x}, ${nested2Final.y})');

    expect(collisionDetected, false, reason: 'Collision should not occur when dragging below nested grids');
    expect(nested1Final.y, 0, reason: 'nested-1 should stay at y=0');
    expect(nested2Final.y, 0, reason: 'nested-2 should stay at y=0');
  });
}
