import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test: Drag nested-2 (blue) INTO nested-1 (green), then drag it back out
/// and move it horizontally. The collision algorithm doesn't trigger properly.
///
/// Run with: flutter test integration_test/drag_into_nested_then_out_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drag nested-2 into nested-1, then out and horizontal - collision bug',
      timeout: const Timeout(Duration(seconds: 60)), (tester) async {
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

    // Find the main AutoGrid to get its controller
    final mainGridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
    final mainGrid = tester.widget<AutoGrid>(mainGridFinder);
    final mainController = mainGrid.controller!;

    // Find sub1 (green nested grid)
    final sub1GridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub1');
    final sub1Grid = tester.widget<AutoGrid>(sub1GridFinder);
    final sub1Controller = sub1Grid.controller!;

    // Record initial positions
    final nested1Initial = mainController.getNode('nested-1')!;
    final nested2Initial = mainController.getNode('nested-2')!;
    final regularInitial = mainController.getNode('regular')!;

    debugPrint('=== INITIAL STATE ===');
    debugPrint('nested-1: (${nested1Initial.x}, ${nested1Initial.y}, w=${nested1Initial.w}, h=${nested1Initial.h})');
    debugPrint('nested-2: (${nested2Initial.x}, ${nested2Initial.y}, w=${nested2Initial.w}, h=${nested2Initial.h})');
    debugPrint('regular: (${regularInitial.x}, ${regularInitial.y}, w=${regularInitial.w}, h=${regularInitial.h})');
    debugPrint('sub1 nodes: ${sub1Controller.nodes.map((n) => n.id).toList()}');

    // Find nested-2 (blue) item
    final nested2Finder = find.byWidgetPredicate((w) =>
        w is Container && w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == Colors.blue.shade100);
    expect(nested2Finder, findsOneWidget);
    final nested2Rect = tester.getRect(nested2Finder);
    debugPrint('nested-2 rect: $nested2Rect');

    // Find nested-1 (green) item
    final nested1Finder = find.byWidgetPredicate((w) =>
        w is Container && w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == Colors.green.shade100);
    expect(nested1Finder, findsOneWidget);
    final nested1Rect = tester.getRect(nested1Finder);
    debugPrint('nested-1 rect: $nested1Rect');

    // ========== STEP 1: Drag nested-2 INTO nested-1 ==========
    debugPrint('\n=== STEP 1: Drag nested-2 INTO nested-1 ===');

    // Start from bottom of nested-2 and drag quickly into nested-1
    final startPos = Offset(nested2Rect.center.dx, nested2Rect.bottom - 20);
    // Target: center of nested-1 (green grid)
    final intoNestedTarget = nested1Rect.center;

    var gesture = await tester.startGesture(startPos);
    await tester.pump();

    // Drag quickly into nested-1 (fewer steps = faster)
    for (var i = 1; i <= 5; i++) {
      final currentPos = Offset.lerp(startPos, intoNestedTarget, i / 5)!;
      await gesture.moveTo(currentPos);
      mousePosition.value = currentPos;
      await tester.pump(const Duration(milliseconds: 20));
    }

    // Hold position and wait for dragPause to trigger (nested grids have 3s pause)
    debugPrint('Holding position, waiting for dragPause to trigger...');
    await tester.pump(const Duration(seconds: 4));

    // Check if nested-2 is now in sub1
    debugPrint('After waiting:');
    debugPrint('main nodes: ${mainController.nodes.map((n) => n.id).toList()}');
    debugPrint('sub1 nodes: ${sub1Controller.nodes.map((n) => n.id).toList()}');

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('\n=== AFTER STEP 1 (drop into nested-1) ===');
    debugPrint('main nodes: ${mainController.nodes.map((n) => n.id).toList()}');
    debugPrint('sub1 nodes: ${sub1Controller.nodes.map((n) => n.id).toList()}');

    // Verify nested-2 transferred to sub1
    final nested2InSub1 = sub1Controller.getNode('nested-2');
    if (nested2InSub1 != null) {
      debugPrint('nested-2 successfully moved to sub1: (${nested2InSub1.x}, ${nested2InSub1.y})');
    } else {
      debugPrint('WARNING: nested-2 did NOT move to sub1');
    }

    // ========== STEP 2: Drag nested-2 OUT of nested-1 ==========
    debugPrint('\n=== STEP 2: Drag nested-2 OUT of nested-1 ===');

    // nested-2 is now inside sub1 - we need to find it there
    // The nested-2 content is still a blue container, but now wrapped inside sub1
    // Let's find all blue containers and pick the one that's a AutoGridItem child
    final allBlueContainers = find.byWidgetPredicate((w) =>
        w is Container && w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).color == Colors.blue.shade100);
    
    debugPrint('Found ${allBlueContainers.evaluate().length} blue containers');
    
    // Get the rect of the first blue container (which should be nested-2's content)
    Rect dragStartRect;
    if (allBlueContainers.evaluate().isNotEmpty) {
      dragStartRect = tester.getRect(allBlueContainers.first);
      debugPrint('Found blue container at: $dragStartRect');
    } else {
      // Fall back to nested-1's area if we can't find blue container
      dragStartRect = nested1Rect;
      debugPrint('Using nested-1 rect as fallback');
    }
    
    debugPrint('Drag start rect: $dragStartRect');

    // Target: drag out and ONE column to the right (x=7 -> x=8)
    final mainGridRect = tester.getRect(mainGridFinder);
    final cellWidth = mainGridRect.width / 12;
    
    // Original nested-2 was at x=7, target x=8 (center of column 8 + half width)
    final outTarget = Offset(mainGridRect.left + cellWidth * 8.5, mainGridRect.top + 150);

    gesture = await tester.startGesture(dragStartRect.center);
    await tester.pump();

    // Quick drag - just move to target
    await gesture.moveTo(outTarget);
    mousePosition.value = outTarget;
    await tester.pump();

    debugPrint('After drag:');
    for (final node in mainController.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y})');
    }

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('\n=== FINAL STATE ===');
    for (final node in mainController.nodes) {
      debugPrint('${node.id}: (${node.x}, ${node.y}, w=${node.w}, h=${node.h})');
    }

    // Check for overlaps
    final nodes = mainController.nodes.toList();
    bool hasOverlap = false;
    for (var i = 0; i < nodes.length; i++) {
      for (var j = i + 1; j < nodes.length; j++) {
        final a = nodes[i];
        final b = nodes[j];
        // Check if a and b overlap
        final aRight = a.x + a.w;
        final aBottom = a.y + a.h;
        final bRight = b.x + b.w;
        final bBottom = b.y + b.h;

        if (a.x < bRight && aRight > b.x && a.y < bBottom && aBottom > b.y) {
          debugPrint('OVERLAP DETECTED: ${a.id} and ${b.id}');
          hasOverlap = true;
        }
      }
    }

    expect(hasOverlap, false, reason: 'No nodes should overlap after drag operations');
  });
}
