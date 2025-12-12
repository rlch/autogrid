import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Compare dragging s2-0 vs s2-1 in blue nested grid
/// 
/// s2-0: (x:0, y:0, w:1, h:2) - tall widget at top-left
/// s2-1: (x:1, y:1, w:2, h:1) - starts at y:1, gets packed to y:0
/// 
/// Key insight: s2-0 works correctly when dragged down, s2-1 jitters
/// Both should behave the same way!
/// 
/// Run: flutter test integration_test/comparison_drag_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<List<int>> dragWidgetDown(WidgetTester tester, String widgetId) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NestedGridExample(),
      ),
    );
    await tester.pumpAndSettle();

    final sub2GridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub2');
    final sub2Grid = tester.widget<AutoGrid>(sub2GridFinder);
    final sub2Controller = sub2Grid.controller!;

    debugPrint('=== Initial State (dragging $widgetId) ===');
    for (final node in sub2Controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    // Get the short ID (e.g., "0" or "1")
    final shortId = widgetId.split('-').last;
    
    // Find the text widget inside the blue nested grid
    final itemFinder = find.descendant(
      of: sub2GridFinder,
      matching: find.text(shortId),
    );
    expect(itemFinder, findsOneWidget, reason: 'Should find $widgetId with text "$shortId"');

    final itemRect = tester.getRect(itemFinder);
    final sub2Rect = tester.getRect(sub2GridFinder);
    
    debugPrint('  Item rect: $itemRect');
    debugPrint('  Grid rect: $sub2Rect');

    final startPos = itemRect.center;
    // Drag 3 rows down (each row is roughly gridHeight / 4 since minRow=4 typically)
    // Use a fixed large distance to ensure we exit the grid
    final cellHeight = sub2Rect.height / 4; // Approximate cell height
    final dragDistance = cellHeight * 3; // 3 rows down
    final endPos = Offset(startPos.dx, startPos.dy + dragDistance);
    debugPrint('  Dragging $dragDistance px (~3 rows)');

    final gesture = await tester.startGesture(startPos);
    await tester.pump(const Duration(milliseconds: 100));

    // Track Y positions during drag
    final yPositions = <int>[];
    
    const steps = 30;
    for (var i = 1; i <= steps; i++) {
      final progress = i / steps;
      final currentPos = Offset.lerp(startPos, endPos, progress)!;
      await gesture.moveTo(currentPos);
      await tester.pump(const Duration(milliseconds: 50));

      final node = sub2Controller.getNode(widgetId);
      final y = node?.y ?? -1;
      yPositions.add(y);
      
      final flags = node != null 
          ? 'moving=${node.moving}, tempRemoved=${node.temporaryRemoved}'
          : 'LEFT GRID';
      debugPrint('Step $i (${(progress * 100).toInt()}%): $widgetId y=$y  [$flags]');
    }

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('=== Final State ===');
    for (final node in sub2Controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    return yPositions;
  }

  testWidgets('drag s2-0 down - should NOT jitter', 
      timeout: const Timeout(Duration(seconds: 30)), (tester) async {
    final yPositions = await dragWidgetDown(tester, 's2-0');
    
    debugPrint('\n=== s2-0 Y positions: $yPositions ===');
    
    // Count how many times y changes
    var changeCount = 0;
    for (var i = 1; i < yPositions.length; i++) {
      if (yPositions[i] != yPositions[i - 1]) {
        changeCount++;
        debugPrint('  Position change at step $i: ${yPositions[i - 1]} -> ${yPositions[i]}');
      }
    }
    debugPrint('Total position changes: $changeCount');
  });

  testWidgets('drag s2-1 down - currently JITTERS (bug)', 
      timeout: const Timeout(Duration(seconds: 30)), (tester) async {
    final yPositions = await dragWidgetDown(tester, 's2-1');
    
    debugPrint('\n=== s2-1 Y positions: $yPositions ===');
    
    // Count how many times y changes
    var changeCount = 0;
    for (var i = 1; i < yPositions.length; i++) {
      if (yPositions[i] != yPositions[i - 1]) {
        changeCount++;
        debugPrint('  Position change at step $i: ${yPositions[i - 1]} -> ${yPositions[i]}');
      }
    }
    debugPrint('Total position changes: $changeCount');
    
    // Compare: s2-0 should have few or no changes, s2-1 might jitter
    // This test documents the bug
  });
}
