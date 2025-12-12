import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test to reproduce widget duplication when dragging at the boundary
/// between a widget and empty cells WITHIN a nested grid.
///
/// Bug: When mouse is at the boundary between s2-1 ("1" widget) and the empty 
/// cells below it inside the blue nested grid, dragging creates a duplicate widget.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('dragging at boundary between widget and empty cells inside nested grid should not duplicate', (tester) async {
    // Setup controllers matching NestedGridExample
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );
    final subController2 = AutoGridController(
      options: const AutoGridOptions(margin: 4, inheritParentColumns: true),
    );

    // Main grid: just the nested-2 container
    mainController.addWidget(id: 'nested-2', x: 0, y: 0, w: 5, h: 4);

    // Blue nested grid (sub2) items:
    // s2-0: tall item on left (x:0, y:0, w:1, h:2)
    // s2-1: the "1" widget (x:1, y:1, w:2, h:1) - ends at y=2
    // Empty cells below s2-1 at y=2+
    subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);
    subController2.addWidget(id: 's2-1', x: 1, y: 1, w: 2, h: 1);

    Widget buildSubGridItem(String id, MaterialColor color) {
      return Container(
        key: ValueKey('subitem_$id'),
        decoration: BoxDecoration(
          color: color.shade200,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: color.shade400),
        ),
        child: Center(
          child: Text(
            id.split('-').last,
            style: TextStyle(fontWeight: FontWeight.bold, color: color.shade800),
          ),
        ),
      );
    }

    Widget buildNestedGrid2() {
      return Container(
        key: const ValueKey('nested_grid_2'),
        decoration: BoxDecoration(
          color: Colors.blue.shade100,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.blue.shade300),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: SingleChildScrollView(
            child: ListenableBuilder(
              listenable: subController2,
              builder: (context, _) {
                return AutoGrid(
                  id: 'sub2',
                  controller: subController2,
                  options: const AutoGridOptions(
                    margin: 4,
                    inheritParentColumns: true,
                    dragPause: Duration(seconds: 3),
                  ),
                  acceptExternalDrag: true,
                  acceptWidgets: true,
                  children: subController2.nodes.map((node) {
                    return AutoGridItem.fromNode(
                      node: node,
                      child: buildSubGridItem(node.id, Colors.blue),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: 400,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.yellow.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListenableBuilder(
                  listenable: mainController,
                  builder: (context, _) {
                    return AutoGrid(
                      id: 'main',
                      controller: mainController,
                      options: const AutoGridOptions(
                        column: 12,
                        margin: 8,
                        minRow: 6,
                      ),
                      acceptExternalDrag: true,
                      acceptWidgets: true,
                      children: mainController.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: buildNestedGrid2(),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Record initial state
    final initialMainNodes = mainController.nodes.length;
    final initialSub2Nodes = subController2.nodes.length;
    
    debugPrint('=== Test: Drag at boundary inside nested grid ===');
    debugPrint('Initial main nodes: $initialMainNodes');
    debugPrint('Initial sub2 nodes: $initialSub2Nodes (${subController2.nodes.map((n) => "${n.id}@(${n.x},${n.y})").toList()})');

    // Find the "1" widget (s2-1) inside the nested grid
    final s2_1_Finder = find.byKey(const ValueKey('subitem_s2-1'));
    expect(s2_1_Finder, findsOneWidget);
    final s2_1_Rect = tester.getRect(s2_1_Finder);
    
    debugPrint('s2-1 ("1" widget) rect: $s2_1_Rect');

    // The drag should start at the boundary:
    // - Just below the bottom edge of s2-1
    // - This is where the empty cells inside the nested grid begin
    // - Horizontally centered on s2-1
    final startPoint = Offset(
      s2_1_Rect.center.dx,           // Center of s2-1 horizontally
      s2_1_Rect.bottom + 2,          // Just below s2-1's bottom edge (in empty area)
    );
    
    debugPrint('Starting drag from: $startPoint (just below s2-1, in empty nested grid area)');
    
    // Drag downward into the empty area
    final endPoint = Offset(
      startPoint.dx,
      startPoint.dy + 50,
    );
    
    debugPrint('Ending drag at: $endPoint');
    
    // Perform the drag
    await tester.timedDragFrom(
      startPoint,
      endPoint - startPoint,
      const Duration(milliseconds: 500),
    );
    
    await tester.pumpAndSettle();
    
    // Check for duplication
    final finalMainNodes = mainController.nodes.length;
    final finalSub2Nodes = subController2.nodes.length;
    
    debugPrint('Final state:');
    debugPrint('  Main grid nodes: $finalMainNodes');
    debugPrint('  Sub2 nodes: $finalSub2Nodes (${subController2.nodes.map((n) => "${n.id}@(${n.x},${n.y})").toList()})');
    
    // No duplication should occur
    expect(finalMainNodes, equals(initialMainNodes),
      reason: 'Main grid node count changed - possible duplication!');
    expect(finalSub2Nodes, equals(initialSub2Nodes),
      reason: 'Nested grid node count changed - possible duplication!');

    // Cleanup
    mainController.dispose();
    subController2.dispose();
  });
}
