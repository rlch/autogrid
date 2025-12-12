// Widget tests for dragging items from nested grid to parent grid
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Nested to parent grid drag', () {
    testWidgets('drag item from nested grid to parent grid', (tester) async {
      // Parent grid with 2 items: one nested grid and one regular item
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'nested-container', x: 0, y: 0, w: 2, h: 2),
          AutoGridNode(id: 'regular', x: 2, y: 0, w: 2, h: 2),
        ],
      );

      // Nested grid with one item we'll drag out
      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 2),
        initialNodes: [
          AutoGridNode(id: 'child-item', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      int parentDropCount = 0;
      String? lastDroppedId;
      AutoGridNode? lastDroppedNode;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGrid(
                id: 'parent',
                controller: parentController,
                options: const AutoGridOptions(column: 4, margin: 10, cellHeight: 100),
                draggable: true,
                resizable: false,
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  parentDropCount++;
                  lastDroppedId = data.id;
                  lastDroppedNode = node;
                  debugPrint('PARENT DROP: ${data.id} at (${node.x}, ${node.y})');
                  return Container(
                    key: Key('dropped-${data.id}'),
                    color: Colors.green,
                    child: Text('Dropped: ${data.id}'),
                  );
                },
                children: [
                  // Nested grid container
                  AutoGridItem.fromNode(
                    node: parentController.getNode('nested-container')!,
                    child: Container(
                      color: Colors.purple.shade100,
                      child: AutoGrid(
                        id: 'nested',
                        controller: nestedController,
                        options: const AutoGridOptions(column: 2, margin: 5, cellHeight: 50),
                        draggable: true,
                        resizable: false,
                        acceptExternalDrag: true,
                        acceptWidgets: true,
                        children: nestedController.nodes.map((node) => AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('child-${node.id}'),
                            color: Colors.orange,
                            child: Text(node.id),
                          ),
                        )).toList(),
                      ),
                    ),
                  ),
                  // Regular item
                  AutoGridItem.fromNode(
                    node: parentController.getNode('regular')!,
                    child: Container(
                      key: const Key('regular-item'),
                      color: Colors.blue,
                      child: const Text('Regular'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify initial state
      expect(parentController.nodes.length, equals(2), reason: 'Parent should have 2 items initially');
      expect(nestedController.nodes.length, equals(1), reason: 'Nested should have 1 item initially');
      expect(find.text('child-item'), findsOneWidget, reason: 'Child item should be visible');
      expect(find.text('Regular'), findsOneWidget, reason: 'Regular item should be visible');

      // Find the nested item we want to drag
      final childItemFinder = find.text('child-item');
      final childItemCenter = tester.getCenter(childItemFinder);

      // Target: the empty space in parent grid (bottom area)
      // Parent grid is 400x400, 4 columns, cellHeight 100
      // Regular item is at x:2-4, y:0-2 (200px-400px, 0-200px)
      // We want to drop at x:0, y:2 (below nested grid)
      final targetPosition = Offset(100, 300); // Center of cell (0,2)

      debugPrint('Dragging from $childItemCenter to $targetPosition');
      debugPrint('Nested controller nodes BEFORE: ${nestedController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');
      debugPrint('Parent controller nodes BEFORE: ${parentController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');

      // Perform the drag
      final gesture = await tester.startGesture(childItemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Move out of nested grid, into parent
      await gesture.moveTo(targetPosition);
      await tester.pump(const Duration(milliseconds: 100));
      
      debugPrint('During drag - parentDropCount: $parentDropCount');
      
      // Release
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('=== RESULTS ===');
      debugPrint('parentDropCount: $parentDropCount');
      debugPrint('lastDroppedId: $lastDroppedId');
      debugPrint('lastDroppedNode: ${lastDroppedNode?.x}, ${lastDroppedNode?.y}');
      debugPrint('Nested controller nodes AFTER: ${nestedController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');
      debugPrint('Parent controller nodes AFTER: ${parentController.nodes.map((n) => '${n.id}@(${n.x},${n.y})').join(', ')}');

      // Assertions
      expect(parentDropCount, equals(1), reason: 'Parent grid should receive exactly 1 drop');
      expect(lastDroppedId, equals('child-item'), reason: 'Dropped item should be child-item');
      // After transfer, nested should have 0 items, parent should have 3
      // (Note: onTransferAccepted removes from source)
      expect(nestedController.nodes.length, equals(0), reason: 'Nested should have 0 items after transfer');
      expect(parentController.nodes.length, equals(3), reason: 'Parent should have 3 items after transfer');

      parentController.dispose();
      nestedController.dispose();
    });

    testWidgets('drag item from nested AutoGridSubGrid to parent', (tester) async {
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'nested-container', x: 0, y: 0, w: 2, h: 2),
          AutoGridNode(id: 'regular', x: 2, y: 0, w: 2, h: 2),
        ],
      );

      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 2),
        initialNodes: [
          AutoGridNode(id: 'child-item', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      int parentDropCount = 0;
      String? lastDroppedId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              child: AutoGrid(
                id: 'parent',
                controller: parentController,
                options: const AutoGridOptions(column: 4, margin: 10, cellHeight: 100),
                draggable: true,
                resizable: false,
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  parentDropCount++;
                  lastDroppedId = data.id;
                  debugPrint('PARENT DROP: ${data.id} at (${node.x}, ${node.y})');
                  return Container(color: Colors.green);
                },
                children: [
                  AutoGridItem.fromNode(
                    node: parentController.getNode('nested-container')!,
                    child: Container(
                      color: Colors.purple.shade100,
                      // Use AutoGridSubGrid instead of nested AutoGrid
                      child: AutoGridSubGrid(
                        controller: nestedController,
                        options: const AutoGridOptions(column: 2, margin: 5),
                        draggable: true,
                        acceptExternalDrag: true,
                        childBuilder: (node) => Container(
                          key: Key('child-${node.id}'),
                          color: Colors.orange,
                          child: Text(node.id),
                        ),
                      ),
                    ),
                  ),
                  AutoGridItem.fromNode(
                    node: parentController.getNode('regular')!,
                    child: Container(
                      key: const Key('regular-item'),
                      color: Colors.blue,
                      child: const Text('Regular'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(nestedController.nodes.length, equals(1));
      expect(find.text('child-item'), findsOneWidget);

      final childItemFinder = find.text('child-item');
      final childItemCenter = tester.getCenter(childItemFinder);
      final targetPosition = Offset(100, 300);

      debugPrint('SubGrid test: Dragging from $childItemCenter to $targetPosition');

      final gesture = await tester.startGesture(childItemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetPosition);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('SubGrid test - parentDropCount: $parentDropCount, lastDroppedId: $lastDroppedId');

      expect(parentDropCount, equals(1), reason: 'Parent should receive drop');
      expect(lastDroppedId, equals('child-item'));

      parentController.dispose();
      nestedController.dispose();
    });

    testWidgets('REAL APP: drag from nested to parent with dynamic children', (tester) async {
      // This test simulates real app behavior where children are dynamically built
      // NOTE: AutoGrid now auto-renders widgets returned from onExternalDrop,
      // so apps no longer need to manually track and render dropped widgets!
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 4),
        initialNodes: [
          AutoGridNode(id: 'nested-container', x: 0, y: 0, w: 2, h: 2),
          AutoGridNode(id: 'regular', x: 2, y: 0, w: 2, h: 2),
        ],
      );

      final nestedController = AutoGridController(
        options: const AutoGridOptions(column: 2),
        initialNodes: [
          AutoGridNode(id: 'child-item', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      int rebuildCount = 0;
      String? lastDroppedId;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400,
              height: 400,
              // Use ListenableBuilder like the real app
              child: ListenableBuilder(
                listenable: Listenable.merge([parentController, nestedController]),
                builder: (context, _) {
                  rebuildCount++;
                  debugPrint('REBUILD #$rebuildCount - parent nodes: ${parentController.nodes.length}, nested nodes: ${nestedController.nodes.length}');
                  
                  return AutoGrid(
                    id: 'parent',
                    controller: parentController,
                    options: const AutoGridOptions(column: 4, margin: 10, cellHeight: 100),
                    draggable: true,
                    resizable: false,
                    acceptExternalDrag: true,
                    acceptWidgets: true,
                    onExternalDrop: (data, node) {
                      debugPrint('PARENT onExternalDrop: ${data.id} at (${node.x}, ${node.y})');
                      lastDroppedId = data.id;
                      // Just return the widget - AutoGrid handles rendering it!
                      return Container(
                        key: Key('dropped-${data.id}'),
                        color: Colors.green,
                        child: Text('Dropped: ${data.id}'),
                      );
                    },
                    children: [
                      // Nested grid container (if it exists in engine)
                      if (parentController.getNode('nested-container') != null)
                        AutoGridItem.fromNode(
                          node: parentController.getNode('nested-container')!,
                          child: Container(
                            color: Colors.purple.shade100,
                            child: AutoGrid(
                              id: 'nested',
                              controller: nestedController,
                              options: const AutoGridOptions(column: 2, margin: 5, cellHeight: 50),
                              draggable: true,
                              resizable: false,
                              acceptExternalDrag: true,
                              acceptWidgets: true,
                              children: nestedController.nodes.map((node) => AutoGridItem.fromNode(
                                node: node,
                                child: Container(
                                  key: Key('nested-${node.id}'),
                                  color: Colors.orange,
                                  child: Text(node.id),
                                ),
                              )).toList(),
                            ),
                          ),
                        ),
                      // Regular item (if it exists)
                      if (parentController.getNode('regular') != null)
                        AutoGridItem.fromNode(
                          node: parentController.getNode('regular')!,
                          child: Container(
                            key: const Key('regular-item'),
                            color: Colors.blue,
                            child: const Text('Regular'),
                          ),
                        ),
                      // NOTE: No manual rendering of dropped widgets needed!
                      // AutoGrid now auto-renders widgets from onExternalDrop
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      debugPrint('=== INITIAL STATE ===');
      debugPrint('Parent nodes: ${parentController.nodes.map((n) => n.id).join(', ')}');
      debugPrint('Nested nodes: ${nestedController.nodes.map((n) => n.id).join(', ')}');
      expect(find.text('child-item'), findsOneWidget);

      // Perform drag from nested to parent
      final childItemCenter = tester.getCenter(find.text('child-item'));
      final targetPosition = Offset(100, 300); // Below nested grid

      debugPrint('Dragging from $childItemCenter to $targetPosition');

      final gesture = await tester.startGesture(childItemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetPosition);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();

      debugPrint('=== AFTER DROP ===');
      debugPrint('Parent nodes: ${parentController.nodes.map((n) => n.id).join(', ')}');
      debugPrint('Nested nodes: ${nestedController.nodes.map((n) => n.id).join(', ')}');
      debugPrint('lastDroppedId: $lastDroppedId');

      // Verify the item was transferred
      expect(parentController.nodes.length, equals(3), reason: 'Parent should have 3 nodes');
      expect(nestedController.nodes.length, equals(0), reason: 'Nested should have 0 nodes');
      expect(lastDroppedId, equals('child-item'), reason: 'onExternalDrop should be called');
      
      // Verify the dropped widget is visible (AutoGrid auto-renders it now!)
      expect(find.text('Dropped: child-item'), findsOneWidget, reason: 'Dropped widget should be visible');

      parentController.dispose();
      nestedController.dispose();
    });

  });
}
