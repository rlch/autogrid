import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:example/examples/nested_grid_example.dart';
import 'package:autogrid/autogrid.dart';

/// Test that empty padding row is created below a dragged node.
/// 
/// Green nested grid (sub1) has full-width widgets stacked vertically:
/// - s1-0 at (x:0, y:0)
/// - s1-1 at (x:1, y:0) 
/// - etc.
/// 
/// Drag s1-0 down. When at y=1, row 2 should be EMPTY (padding).
/// Without padding fix, other widgets would pack into row 2.
/// 
/// Run: flutter test integration_test/padding_below_drag_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drag s2-1 to row 2 creates empty row 3', 
      timeout: const Timeout(Duration(seconds: 30)), (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NestedGridExample(),
      ),
    );
    await tester.pumpAndSettle();

    // Find the blue nested grid (sub2)
    final sub2GridFinder = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub2');
    final sub2Grid = tester.widget<AutoGrid>(sub2GridFinder);
    final controller = sub2Grid.controller!;

    debugPrint('=== Initial State ===');
    for (final node in controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    // Find s2-1 (the "1" text widget)
    final item1Finder = find.descendant(
      of: sub2GridFinder,
      matching: find.text('1'),
    );
    expect(item1Finder, findsOneWidget);

    final itemRect = tester.getRect(item1Finder);
    final gridRect = tester.getRect(sub2GridFinder);
    final cellHeight = gridRect.height / 4;
    
    debugPrint('s2-1 rect: $itemRect');
    debugPrint('cellHeight: $cellHeight');

    // Drag s2-1 down 1 row (from y=0 to y=1)
    final startPos = itemRect.center;
    final endPos = Offset(startPos.dx, startPos.dy + cellHeight * 1.5);
    
    debugPrint('Dragging s2-1 from $startPos to $endPos');

    final gesture = await tester.startGesture(startPos);
    await tester.pump(const Duration(milliseconds: 500));

    // Drag slowly so user can verify visually
    const steps = 20;
    int? dragY;
    bool paddingRowEmpty = true;
    int? paddingRow;
    
    for (var i = 1; i <= steps; i++) {
      final progress = i / steps;
      final currentPos = Offset.lerp(startPos, endPos, progress)!;
      await gesture.moveTo(currentPos);
      await tester.pump(const Duration(milliseconds: 200));
      
      final node = controller.getNode('s2-1')!;
      debugPrint('Step $i: s2-1.y=${node.y}, moving=${node.moving}');
      
      // Check when node reaches y=1 and is moving
      if (node.y == 1 && node.moving) {
        dragY = node.y;
        paddingRow = node.y + node.h; // row 2
        
        // Check grid row count - should include padding row
        final gridRowCount = controller.engine.getRow();
        debugPrint('At y=1: paddingRow=$paddingRow, gridRowCount=$gridRowCount');
        
        // Grid should extend to at least paddingRow + 1 (i.e., row 3 means rows 0,1,2 exist)
        paddingRowEmpty = gridRowCount > paddingRow!;
      }
    }

    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('=== Final State ===');
    for (final node in controller.nodes) {
      debugPrint('  ${node.id}: (${node.x}, ${node.y}) ${node.w}x${node.h}');
    }

    expect(dragY, 1, reason: 's2-1 should reach y=1 during drag');
    expect(paddingRowEmpty, isTrue, reason: 'Row $paddingRow (below s2-1) should be empty during drag');
  });
}
