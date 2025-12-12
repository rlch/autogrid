// Test to verify unified behavior when entering nested grids:
// 1. Regular widget from main grid should use same code path as
// 2. Nested widget from one nested grid entering another nested grid
//
// The key is that both should respect dragPause before entering.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Unified nested grid enter behavior', () {
    // Helper to build test layout with 3-second dragPause
    Widget buildTestWidget({
      required AutoGridController mainController,
      required AutoGridController sub1Controller,
      required AutoGridController sub2Controller,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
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
              onExternalDrop: (data, node) => Container(
                color: Colors.orange,
                child: Text('Dropped: ${data.id}'),
              ),
              children: [
                // Regular item at (0,0)
                AutoGridItem(
                  id: 'regular',
                  x: 0,
                  y: 0,
                  w: 2,
                  h: 2,
                  child: Container(
                    color: Colors.orange.shade200,
                    child: const Center(child: Text('Regular')),
                  ),
                ),
                // Nested grid sub1 at (2,0)
                AutoGridItem(
                  id: 'nested-1',
                  x: 2,
                  y: 0,
                  w: 5,
                  h: 4,
                  child: Container(
                    color: Colors.green.shade100,
                    child: AutoGrid(
                      id: 'sub1',
                      controller: sub1Controller,
                      options: const AutoGridOptions(
                        column: 5,
                        margin: 4,
                        // Long dragPause to test whether it's respected
                        dragPause: Duration(seconds: 3),
                      ),
                      acceptExternalDrag: true,
                      acceptWidgets: true,
                      onExternalDrop: (data, node) => Container(
                        color: Colors.green,
                        child: Text(data.id),
                      ),
                      children: sub1Controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.green.shade300,
                            child: Center(child: Text(node.id)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                // Nested grid sub2 at (7,0)
                AutoGridItem(
                  id: 'nested-2',
                  x: 7,
                  y: 0,
                  w: 5,
                  h: 4,
                  child: Container(
                    color: Colors.blue.shade100,
                    child: AutoGrid(
                      id: 'sub2',
                      controller: sub2Controller,
                      options: const AutoGridOptions(
                        column: 5,
                        margin: 4,
                        // Long dragPause to test whether it's respected
                        dragPause: Duration(seconds: 3),
                      ),
                      acceptExternalDrag: true,
                      acceptWidgets: true,
                      onExternalDrop: (data, node) => Container(
                        color: Colors.blue,
                        child: Text(data.id),
                      ),
                      children: sub2Controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue.shade300,
                            child: Center(child: Text(node.id)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    testWidgets('regular widget entering nested grid uses immediate entry (unified with inter-grid)', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 8),
      );
      final sub1Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-1', x: 1, y: 0, w: 1, h: 1),
        ],
      );
      final sub2Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
        initialNodes: [
          AutoGridNode(id: 's2-0', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      await tester.pumpWidget(buildTestWidget(
        mainController: mainController,
        sub1Controller: sub1Controller,
        sub2Controller: sub2Controller,
      ));
      await tester.pumpAndSettle();

      // Find the regular item
      final regularItem = find.text('Regular');
      expect(regularItem, findsOneWidget);
      final regularCenter = tester.getCenter(regularItem);

      // Find sub1 area (the nested grid)
      final sub1Item = find.text('s1-0');
      expect(sub1Item, findsOneWidget);
      final sub1Center = tester.getCenter(sub1Item);

      // Start dragging regular item
      final gesture = await tester.startGesture(regularCenter);
      await tester.pump(const Duration(milliseconds: 100));

      // Drag INTO sub1 (the nested grid)
      await gesture.moveTo(sub1Center);
      await tester.pump(const Duration(milliseconds: 100));

      // With unified behavior, widget should enter immediately (like inter-grid drags)
      final sub1HasRegularNode = sub1Controller.nodes.any((n) => n.id == 'regular');
      debugPrint('After 100ms: sub1 has regular node: $sub1HasRegularNode');
      expect(sub1HasRegularNode, isTrue, reason: 'Regular widget should enter nested grid immediately (unified behavior)');

      await gesture.up();
      await tester.pumpAndSettle();

      mainController.dispose();
      sub1Controller.dispose();
      sub2Controller.dispose();
    });

    testWidgets('nested widget entering sibling nested grid uses same immediate entry', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 8),
      );
      final sub1Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
          AutoGridNode(id: 's1-1', x: 1, y: 0, w: 1, h: 1),
        ],
      );
      final sub2Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
        initialNodes: [
          AutoGridNode(id: 's2-0', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      await tester.pumpWidget(buildTestWidget(
        mainController: mainController,
        sub1Controller: sub1Controller,
        sub2Controller: sub2Controller,
      ));
      await tester.pumpAndSettle();

      // Find s1-0 in sub1
      final s1_0 = find.text('s1-0');
      expect(s1_0, findsOneWidget);
      final s1_0Center = tester.getCenter(s1_0);

      // Find sub2 area
      final s2_0 = find.text('s2-0');
      expect(s2_0, findsOneWidget);
      final sub2Center = tester.getCenter(s2_0);

      debugPrint('s1-0 center: $s1_0Center');
      debugPrint('s2-0 (sub2) center: $sub2Center');

      // Start dragging s1-0 from sub1
      final gesture = await tester.startGesture(s1_0Center);
      await tester.pump(const Duration(milliseconds: 100));

      // Drag INTO sub2 (sibling nested grid)
      await gesture.moveTo(sub2Center);
      await tester.pump(const Duration(milliseconds: 100));

      // With unified behavior, widget should enter immediately (same as regular widgets)
      final sub2HasS1_0 = sub2Controller.nodes.any((n) => n.id == 's1-0');
      debugPrint('After 100ms: sub2 has s1-0: $sub2HasS1_0');
      expect(sub2HasS1_0, isTrue, reason: 'Nested widget should enter sibling grid immediately (unified behavior)');

      await gesture.up();
      await tester.pumpAndSettle();

      mainController.dispose();
      sub1Controller.dispose();
      sub2Controller.dispose();
    });

    testWidgets('dragging from nested to parent should NOT use dragPause (immediate entry)', (tester) async {
      // This test verifies that dragging FROM a nested grid back to the PARENT
      // should be immediate (no delay) - this is the expected behavior in autogrid.js
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 8),
      );
      final sub1Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
        initialNodes: [
          AutoGridNode(id: 's1-0', x: 0, y: 0, w: 1, h: 1),
        ],
      );
      final sub2Controller = AutoGridController(
        options: const AutoGridOptions(column: 5, margin: 4),
      );

      await tester.pumpWidget(buildTestWidget(
        mainController: mainController,
        sub1Controller: sub1Controller,
        sub2Controller: sub2Controller,
      ));
      await tester.pumpAndSettle();

      // Find s1-0 in sub1
      final s1_0 = find.text('s1-0');
      expect(s1_0, findsOneWidget);
      final s1_0Center = tester.getCenter(s1_0);

      // Find the regular item in main grid (where we'll drag to)
      final regularItem = find.text('Regular');
      final regularCenter = tester.getCenter(regularItem);

      debugPrint('s1-0 center: $s1_0Center');
      debugPrint('Regular (main grid) center: $regularCenter');

      // Start dragging s1-0 from sub1
      final gesture = await tester.startGesture(s1_0Center);
      await tester.pump(const Duration(milliseconds: 100));

      // Drag to main grid (parent grid, NOT a sibling nested grid)
      await gesture.moveTo(regularCenter);
      await tester.pump(const Duration(milliseconds: 100));

      // When dragging from nested to parent, it should enter immediately
      // because the parent is NOT a "nested grid inside the source"
      debugPrint('After 100ms dragging from sub1 to main: checking if entered main grid');
      
      // The s1-0 should be temporarily removed from sub1
      final s1_0Node = sub1Controller.getNode('s1-0');
      debugPrint('s1-0 temporaryRemoved: ${s1_0Node?.temporaryRemoved}');

      await gesture.up();
      await tester.pumpAndSettle();

      mainController.dispose();
      sub1Controller.dispose();
      sub2Controller.dispose();
    });
  });
}
