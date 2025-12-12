// Widget tests for nested grid functionality
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Nested AutoGrid widget', () {
    testWidgets('should render parent grid with nested sub-grid', (tester) async {
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      final subController = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );

      // Add items to sub-grid
      subController.addWidget(id: 'sub-1', x: 0, y: 0, w: 2, h: 1);
      subController.addWidget(id: 'sub-2', x: 2, y: 0, w: 2, h: 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 600,
              height: 400,
              child: AutoGrid(
                controller: parentController,
                options: const AutoGridOptions(column: 12, cellHeight: 50),
                children: [
                  // Regular item
                  AutoGridItem(
                    id: 'regular',
                    x: 0,
                    y: 0,
                    w: 4,
                    h: 2,
                    child: Container(
                      key: const Key('regular-item'),
                      color: Colors.blue,
                    ),
                  ),
                  // Nested grid item
                  AutoGridItem(
                    id: 'nested-parent',
                    x: 4,
                    y: 0,
                    w: 8,
                    h: 4,
                    child: Container(
                      key: const Key('nested-container'),
                      color: Colors.green.shade100,
                      child: AutoGrid(
                        controller: subController,
                        options: const AutoGridOptions(
                          column: 4,
                          cellHeight: 30,
                        ),
                        children: subController.nodes.map((node) {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: Key('sub-item-${node.id}'),
                              color: Colors.orange,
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
        ),
      );

      await tester.pumpAndSettle();

      // Verify both grids rendered
      expect(find.byKey(const Key('regular-item')), findsOneWidget);
      expect(find.byKey(const Key('nested-container')), findsOneWidget);
      expect(find.byKey(const Key('sub-item-sub-1')), findsOneWidget);
      expect(find.byKey(const Key('sub-item-sub-2')), findsOneWidget);

      parentController.dispose();
      subController.dispose();
    });

    testWidgets('nested grid with separate controllers work independently',
        (tester) async {
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      final subController1 = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );
      final subController2 = AutoGridController(
        options: const AutoGridOptions(column: 3),
      );

      // Add items to each sub-grid
      subController1.addWidget(id: 'g1-1', x: 0, y: 0, w: 2, h: 1);
      subController2.addWidget(id: 'g2-1', x: 0, y: 0, w: 1, h: 1);
      subController2.addWidget(id: 'g2-2', x: 1, y: 0, w: 2, h: 1);

      // Verify each controller has correct item count (before rendering)
      expect(subController1.nodes.length, equals(1));
      expect(subController2.nodes.length, equals(2));

      // Modify one controller
      subController1.addWidget(id: 'g1-2', x: 2, y: 0, w: 2, h: 1);

      // Verify the other is unchanged
      expect(subController1.nodes.length, equals(2));
      expect(subController2.nodes.length, equals(2));

      parentController.dispose();
      subController1.dispose();
      subController2.dispose();
    });

    testWidgets('parent grid item can contain nested AutoGrid', (tester) async {
      final parentController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      parentController.addWidget(id: 'parent-item', x: 0, y: 0, w: 6, h: 4);

      final subController = AutoGridController(
        options: const AutoGridOptions(column: 4),
      );
      subController.addWidget(id: 'child-1', x: 0, y: 0, w: 2, h: 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 600,
              height: 400,
              child: ListenableBuilder(
                listenable: parentController,
                builder: (context, _) {
                  return AutoGrid(
                    controller: parentController,
                    options: const AutoGridOptions(column: 12, cellHeight: 50),
                    children: parentController.nodes.map((parentNode) {
                      return AutoGridItem.fromNode(
                        node: parentNode,
                        child: Container(
                          key: Key('parent-${parentNode.id}'),
                          color: Colors.blue.shade100,
                          child: ListenableBuilder(
                            listenable: subController,
                            builder: (context, _) {
                              return AutoGrid(
                                controller: subController,
                                options: const AutoGridOptions(
                                  column: 4,
                                  cellHeight: 30,
                                ),
                                children: subController.nodes.map((childNode) {
                                  return AutoGridItem.fromNode(
                                    node: childNode,
                                    child: Container(
                                      key: Key('child-${childNode.id}'),
                                      color: Colors.green,
                                    ),
                                  );
                                }).toList(),
                              );
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Both parent and child grid items should render
      expect(find.byKey(const Key('parent-parent-item')), findsOneWidget);
      expect(find.byKey(const Key('child-child-1')), findsOneWidget);

      parentController.dispose();
      subController.dispose();
    });

    testWidgets('AutoGridNode with subGridOpts serializes correctly', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );

      // Create a node with nested subGridOpts data
      final nestedNode = AutoGridNode(
        id: 'with-subgrid',
        x: 0,
        y: 0,
        w: 6,
        h: 4,
        sizeToContent: true,
        subGridOpts: AutoGridSubGridOptions(
          id: 'sub1',
          column: 4,
          children: [
            AutoGridNode(id: 'c1', x: 0, y: 0, w: 2, h: 1),
            AutoGridNode(id: 'c2', x: 2, y: 0, w: 2, h: 1),
          ],
        ),
      );

      controller.engine.addNode(nestedNode);

      // Serialize
      final json = controller.toJson();

      // Create new controller and deserialize
      final controller2 = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      controller2.fromJson(json);

      // Verify the nested structure was preserved
      expect(controller2.nodes.length, equals(1));
      final loadedNode = controller2.getNode('with-subgrid');
      expect(loadedNode, isNotNull);
      expect(loadedNode!.sizeToContent, isTrue);
      expect(loadedNode.subGridOpts, isNotNull);
      expect(loadedNode.subGridOpts!.id, equals('sub1'));
      expect(loadedNode.subGridOpts!.column, equals(4));
      expect(loadedNode.subGridOpts!.children?.length, equals(2));

      controller.dispose();
      controller2.dispose();
    });
  });
}
