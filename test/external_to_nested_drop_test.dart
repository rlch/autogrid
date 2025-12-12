import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Replicates the nested_grid_example.dart structure exactly
void main() {
  group('External drop into nested grid - duplication bug', () {
    testWidgets('replicates nested_grid_example exactly', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
        ),
      );

      final subController1 = AutoGridController(
        options: const AutoGridOptions(
          margin: 4,
          column: 5, // Simulating inheritParentColumns
        ),
      );

      // Add initial items like the example
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);

      // Track drops
      final Map<String, Widget> droppedWidgets = {};
      int mainDropCount = 0;
      int subDropCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                // Sidebar with external draggable - like basic_demo.dart
                SizedBox(
                  width: 200,
                  child: Column(
                    children: [
                      const Text('Sidebar'),
                      AutoGridDraggable(
                        data: const AutoGridDragData(
                          id: 'widget-1',
                          w: 1,
                          h: 1,
                          extra: {'label': 'Test Widget'},
                        ),
                        feedback: Container(
                          width: 150,
                          height: 60,
                          color: Colors.blue.shade200,
                          child: const Center(child: Text('Dragging...')),
                        ),
                        child: Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade300),
                          ),
                          child: const Text('Drag Me'),
                        ),
                      ),
                    ],
                  ),
                ),
                // Main grid area - exactly like nested_grid_example.dart
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: ListenableBuilder(
                      listenable: mainController,
                      builder: (context, _) {
                        return Container(
                          height: 400,
                          decoration: BoxDecoration(
                            color: Colors.yellow.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.yellow.shade300),
                          ),
                          child: AutoGrid(
                            id: 'main',
                            controller: mainController,
                            options: const AutoGridOptions(
                              column: 12,
                              margin: 8,
                              minRow: 6,
                            ),
                            acceptExternalDrag: true,
                            acceptWidgets: true,
                            onExternalDrop: (data, node) {
                              mainDropCount++;
                              debugPrint('MAIN GRID DROP: ${data.id} at (${node.x}, ${node.y}) - COUNT: $mainDropCount');
                              final widget = Container(
                                color: Colors.orange,
                                child: Text('Main: ${data.id}'),
                              );
                              droppedWidgets[data.id] = widget;
                              return widget;
                            },
                            children: [
                              // Regular item
                              AutoGridItem(
                                id: 'regular',
                                x: 0,
                                y: 0,
                                w: 2,
                                h: 2,
                                child: Container(
                                  color: Colors.orange.shade100,
                                  child: const Text('Regular'),
                                ),
                              ),
                              // Nested grid 1 - exactly like example
                              AutoGridItem(
                                id: 'nested-1',
                                x: 2,
                                y: 0,
                                w: 5,
                                h: 4,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: Colors.green.shade300),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: SingleChildScrollView(
                                      child: ListenableBuilder(
                                        listenable: subController1,
                                        builder: (context, _) {
                                          return AutoGrid(
                                            id: 'sub1',
                                            controller: subController1,
                                            options: const AutoGridOptions(
                                              margin: 4,
                                              column: 5,
                                            ),
                                            acceptExternalDrag: true,
                                            acceptWidgets: true,
                                            onExternalDrop: (data, node) {
                                              subDropCount++;
                                              debugPrint('SUB-GRID 1 DROP: ${data.id} at (${node.x}, ${node.y}) - COUNT: $subDropCount');
                                              return Container(
                                                color: Colors.green.shade200,
                                                child: Text('Sub: ${data.id}'),
                                              );
                                            },
                                            children: subController1.nodes.map((node) {
                                              return AutoGridItem.fromNode(
                                                node: node,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.shade200,
                                                    borderRadius: BorderRadius.circular(4),
                                                    border: Border.all(color: Colors.green.shade400),
                                                  ),
                                                  child: Center(child: Text(node.id)),
                                                ),
                                              );
                                            }).toList(),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Dynamically dropped items - exactly like example
                              ...mainController.nodes
                                  .where((n) => droppedWidgets.containsKey(n.id))
                                  .map((node) => AutoGridItem.fromNode(
                                        node: node,
                                        child: droppedWidgets[node.id]!,
                                      )),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Initial state
      expect(mainController.nodes.length, 2, reason: 'Main has regular + nested-1');
      expect(subController1.nodes.length, 2, reason: 'Sub has s1-0 + s1-1');
      expect(mainDropCount, 0);
      expect(subDropCount, 0);

      // Find draggable and sub-grid
      final draggable = find.text('Drag Me');
      expect(draggable, findsOneWidget);

      final subGrid = find.byWidgetPredicate(
        (w) => w is AutoGrid && w.id == 'sub1',
      );
      expect(subGrid, findsOneWidget);

      // Get positions
      final dragStart = tester.getCenter(draggable);
      final dropTarget = tester.getCenter(subGrid);
      debugPrint('Drag from $dragStart to $dropTarget');

      // Perform drag exactly like user would
      final gesture = await tester.startGesture(dragStart);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Move to sub-grid
      await gesture.moveTo(dropTarget);
      await tester.pump(const Duration(milliseconds: 200));
      
      // CHECK FOR PLACEHOLDER DUPLICATION DURING DRAG
      final placeholders = find.byWidgetPredicate((w) {
        if (w is Container && w.decoration is BoxDecoration) {
          final dec = w.decoration as BoxDecoration;
          return dec.color != null && 
                 dec.color!.alpha < 255 && 
                 dec.border != null;
        }
        return false;
      });
      debugPrint('Placeholders during drag: ${placeholders.evaluate().length}');
      expect(placeholders, findsOneWidget,
          reason: 'BUG: Multiple placeholders visible! Both grids showing placeholder.');
      
      // Drop
      await gesture.up();
      await tester.pumpAndSettle();

      // THE BUG ASSERTIONS:
      debugPrint('=== RESULTS ===');
      debugPrint('mainDropCount: $mainDropCount');
      debugPrint('subDropCount: $subDropCount');
      debugPrint('mainController.nodes: ${mainController.nodes.map((n) => n.id).toList()}');
      debugPrint('subController1.nodes: ${subController1.nodes.map((n) => n.id).toList()}');

      // Check drop counts
      expect(subDropCount, 1,
          reason: 'Sub-grid should receive exactly 1 drop');
      expect(mainDropCount, 0,
          reason: 'BUG: Main grid also received a drop! Widget is duplicated.');

      // Check controller state
      expect(subController1.nodes.any((n) => n.id == 'widget-1'), true,
          reason: 'widget-1 should be in sub-grid');
      expect(mainController.nodes.any((n) => n.id == 'widget-1'), false,
          reason: 'BUG: widget-1 is also in main grid!');

      // Visual check - the dropped widget renders via _droppedWidgets which is
      // filtered by widget.children, so we check node.id text instead
      expect(find.text('widget-1'), findsOneWidget,
          reason: 'Dropped widget should appear once in sub-grid');
    });
  });
}
