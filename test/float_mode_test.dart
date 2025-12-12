import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Float mode', () {
    group('Main grid', () {
      testWidgets('items stay at original Y position with float=true', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        
        // Add items with gaps
        controller.addWidget(id: 'a', x: 0, y: 0, w: 3, h: 1, autoPosition: false);
        controller.addWidget(id: 'b', x: 0, y: 3, w: 3, h: 1, autoPosition: false); // Gap at y=1,2
        controller.addWidget(id: 'c', x: 6, y: 5, w: 3, h: 1, autoPosition: false); // Gap at y=1-4

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    return AutoGrid(
                      controller: controller,
                      options: const AutoGridOptions(
                        column: 12,
                        float: true,
                        cellHeight: 50,
                      ),
                      children: controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue,
                            child: Text(node.id),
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

        // In float mode, items should stay at their original Y positions
        final nodeA = controller.getNode('a')!;
        final nodeB = controller.getNode('b')!;
        final nodeC = controller.getNode('c')!;

        expect(nodeA.y, equals(0), reason: 'Item a should stay at y=0');
        expect(nodeB.y, equals(3), reason: 'Item b should stay at y=3 (gap preserved)');
        expect(nodeC.y, equals(5), reason: 'Item c should stay at y=5 (gap preserved)');

        controller.dispose();
      });

      testWidgets('items pack to top when float=false', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: false, cellHeight: 50),
        );
        
        // Add items with gaps
        controller.addWidget(id: 'a', x: 0, y: 0, w: 3, h: 1, autoPosition: false);
        controller.addWidget(id: 'b', x: 0, y: 3, w: 3, h: 1, autoPosition: false); // Gap at y=1,2
        controller.addWidget(id: 'c', x: 6, y: 5, w: 3, h: 1, autoPosition: false); // Gap at y=1-4

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    return AutoGrid(
                      controller: controller,
                      options: const AutoGridOptions(
                        column: 12,
                        float: false,
                        cellHeight: 50,
                      ),
                      children: controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue,
                            child: Text(node.id),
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

        // In non-float mode, items should pack to top
        final nodeA = controller.getNode('a')!;
        final nodeB = controller.getNode('b')!;
        final nodeC = controller.getNode('c')!;

        expect(nodeA.y, equals(0), reason: 'Item a should be at y=0');
        expect(nodeB.y, equals(1), reason: 'Item b should pack to y=1 (gap removed)');
        expect(nodeC.y, equals(0), reason: 'Item c should pack to y=0 (different column)');

        controller.dispose();
      });

      testWidgets('setFloat(false) packs existing items', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        
        // Add items with gaps in float mode
        controller.addWidget(id: 'a', x: 0, y: 0, w: 3, h: 1, autoPosition: false);
        controller.addWidget(id: 'b', x: 0, y: 5, w: 3, h: 1, autoPosition: false);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    return AutoGrid(
                      controller: controller,
                      options: controller.options.copyWith(cellHeight: 50),
                      children: controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue,
                            child: Text(node.id),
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

        // Verify float mode is active and gaps preserved
        expect(controller.float, isTrue);
        expect(controller.getNode('b')!.y, equals(5));

        // Turn off float mode
        controller.setFloat(false);
        await tester.pumpAndSettle();

        // Items should now pack
        expect(controller.float, isFalse);
        expect(controller.getNode('b')!.y, equals(1), reason: 'Item b should pack to y=1 after float disabled');

        controller.dispose();
      });

      testWidgets('drag preserves float position', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        
        // Add items - one with gap below it
        controller.addWidget(id: 'target', x: 0, y: 0, w: 2, h: 1, autoPosition: false);
        controller.addWidget(id: 'floater', x: 0, y: 4, w: 2, h: 1, autoPosition: false); // Gap y=1,2,3

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 400,
                child: ListenableBuilder(
                  listenable: controller,
                  builder: (context, _) {
                    return AutoGrid(
                      controller: controller,
                      options: const AutoGridOptions(
                        column: 12,
                        float: true,
                        cellHeight: 50,
                      ),
                      children: controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue,
                            child: Text(node.id),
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

        // Verify initial positions
        expect(controller.getNode('target')!.y, equals(0));
        expect(controller.getNode('floater')!.y, equals(4));

        // Drag 'target' to a new position (right)
        final targetFinder = find.byKey(const Key('item-target'));
        expect(targetFinder, findsOneWidget);

        final gesture = await tester.startGesture(tester.getCenter(targetFinder));
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.moveBy(const Offset(200, 0)); // Move right
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.up();
        await tester.pumpAndSettle();

        // After drag, 'floater' should still be at y=4 (not packed up)
        expect(
          controller.getNode('floater')!.y, 
          equals(4), 
          reason: 'Floater should remain at y=4 in float mode after another item is dragged',
        );

        controller.dispose();
      });
    });

    group('Nested grid', () {
      testWidgets('nested grid respects parent float setting', (tester) async {
        final mainController = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        final subController = AutoGridController(
          options: const AutoGridOptions(column: 5, float: true, cellHeight: 40),
        );
        
        // Add items to main grid
        mainController.addWidget(id: 'nested-container', x: 0, y: 0, w: 5, h: 6, autoPosition: false);
        
        // Add items to sub-grid with gaps
        subController.addWidget(id: 's1', x: 0, y: 0, w: 1, h: 1, autoPosition: false);
        subController.addWidget(id: 's2', x: 0, y: 3, w: 1, h: 1, autoPosition: false); // Gap at y=1,2

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 500,
                child: ListenableBuilder(
                  listenable: mainController,
                  builder: (context, _) {
                    return AutoGrid(
                      id: 'main',
                      controller: mainController,
                      options: const AutoGridOptions(
                        column: 12,
                        float: true,
                        cellHeight: 50,
                      ),
                      children: mainController.nodes.map((node) {
                        if (node.id == 'nested-container') {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: const Key('nested-container'),
                              color: Colors.green.shade100,
                              child: ListenableBuilder(
                                listenable: subController,
                                builder: (context, _) {
                                  return AutoGrid(
                                    id: 'sub',
                                    controller: subController,
                                    options: const AutoGridOptions(
                                      column: 5,
                                      float: true,
                                      cellHeight: 40,
                                    ),
                                    children: subController.nodes.map((subNode) {
                                      return AutoGridItem.fromNode(
                                        node: subNode,
                                        child: Container(
                                          key: Key('sub-item-${subNode.id}'),
                                          color: Colors.orange,
                                          child: Text(subNode.id),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          );
                        }
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(key: Key('item-${node.id}')),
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

        // Verify nested grid items maintain their positions with gaps
        expect(subController.float, isTrue);
        expect(subController.getNode('s1')!.y, equals(0));
        expect(subController.getNode('s2')!.y, equals(3), reason: 'Nested item should preserve y=3 gap in float mode');

        mainController.dispose();
        subController.dispose();
      });

      testWidgets('nested grid setFloat(false) packs items independently', (tester) async {
        final mainController = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        final subController = AutoGridController(
          options: const AutoGridOptions(column: 5, float: true, cellHeight: 40),
        );
        
        // Add items to main grid
        mainController.addWidget(id: 'nested-container', x: 0, y: 0, w: 5, h: 6, autoPosition: false);
        mainController.addWidget(id: 'main-floater', x: 6, y: 4, w: 2, h: 1, autoPosition: false); // Gap in main grid
        
        // Add items to sub-grid with gaps
        subController.addWidget(id: 's1', x: 0, y: 0, w: 1, h: 1, autoPosition: false);
        subController.addWidget(id: 's2', x: 0, y: 3, w: 1, h: 1, autoPosition: false);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 500,
                child: ListenableBuilder(
                  listenable: mainController,
                  builder: (context, _) {
                    return AutoGrid(
                      id: 'main',
                      controller: mainController,
                      options: const AutoGridOptions(
                        column: 12,
                        float: true,
                        cellHeight: 50,
                      ),
                      children: mainController.nodes.map((node) {
                        if (node.id == 'nested-container') {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: const Key('nested-container'),
                              color: Colors.green.shade100,
                              child: ListenableBuilder(
                                listenable: subController,
                                builder: (context, _) {
                                  return AutoGrid(
                                    id: 'sub',
                                    controller: subController,
                                    options: subController.options.copyWith(cellHeight: 40),
                                    children: subController.nodes.map((subNode) {
                                      return AutoGridItem.fromNode(
                                        node: subNode,
                                        child: Container(
                                          key: Key('sub-item-${subNode.id}'),
                                          color: Colors.orange,
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          );
                        }
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(key: Key('item-${node.id}')),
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

        // Verify initial state
        expect(mainController.getNode('main-floater')!.y, equals(4));
        expect(subController.getNode('s2')!.y, equals(3));

        // Disable float on sub-grid only
        subController.setFloat(false);
        await tester.pumpAndSettle();

        // Sub-grid should pack, main grid should not
        expect(mainController.float, isTrue);
        expect(mainController.getNode('main-floater')!.y, equals(4), reason: 'Main grid item should stay at y=4');
        
        expect(subController.float, isFalse);
        expect(subController.getNode('s2')!.y, equals(1), reason: 'Sub-grid item should pack to y=1');

        mainController.dispose();
        subController.dispose();
      });

      testWidgets('drag in nested grid preserves float in both grids', (tester) async {
        final mainController = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true, cellHeight: 50),
        );
        final subController = AutoGridController(
          options: const AutoGridOptions(column: 5, float: true, cellHeight: 40),
        );
        
        // Add items to main grid with gap
        mainController.addWidget(id: 'nested-container', x: 0, y: 0, w: 5, h: 6, autoPosition: false);
        mainController.addWidget(id: 'main-floater', x: 6, y: 3, w: 2, h: 1, autoPosition: false);
        
        // Add items to sub-grid with gaps
        subController.addWidget(id: 's1', x: 0, y: 0, w: 1, h: 1, autoPosition: false);
        subController.addWidget(id: 's2', x: 2, y: 0, w: 1, h: 1, autoPosition: false);
        subController.addWidget(id: 's3', x: 0, y: 3, w: 1, h: 1, autoPosition: false); // Gap

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 600,
                height: 500,
                child: ListenableBuilder(
                  listenable: mainController,
                  builder: (context, _) {
                    return AutoGrid(
                      id: 'main',
                      controller: mainController,
                      options: const AutoGridOptions(
                        column: 12,
                        float: true,
                        cellHeight: 50,
                      ),
                      children: mainController.nodes.map((node) {
                        if (node.id == 'nested-container') {
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(
                              key: const Key('nested-container'),
                              color: Colors.green.shade100,
                              child: ListenableBuilder(
                                listenable: subController,
                                builder: (context, _) {
                                  return AutoGrid(
                                    id: 'sub',
                                    controller: subController,
                                    options: const AutoGridOptions(
                                      column: 5,
                                      float: true,
                                      cellHeight: 40,
                                    ),
                                    children: subController.nodes.map((subNode) {
                                      return AutoGridItem.fromNode(
                                        node: subNode,
                                        child: Container(
                                          key: Key('sub-item-${subNode.id}'),
                                          color: Colors.orange,
                                          child: Center(child: Text(subNode.id)),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          );
                        }
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: Key('item-${node.id}'),
                            color: Colors.blue,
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

        // Verify initial positions
        expect(mainController.getNode('main-floater')!.y, equals(3));
        expect(subController.getNode('s3')!.y, equals(3));

        // Drag s1 within the nested grid
        final s1Finder = find.byKey(const Key('sub-item-s1'));
        expect(s1Finder, findsOneWidget);

        final gesture = await tester.startGesture(tester.getCenter(s1Finder));
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.moveBy(const Offset(40, 0)); // Small move right
        await tester.pump(const Duration(milliseconds: 100));
        await gesture.up();
        await tester.pumpAndSettle();

        // After drag in nested grid, both grids should preserve float positions
        expect(
          mainController.getNode('main-floater')!.y, 
          equals(3), 
          reason: 'Main grid floater should stay at y=3 after nested drag',
        );
        expect(
          subController.getNode('s3')!.y, 
          equals(3), 
          reason: 'Nested grid floater should stay at y=3 after sibling drag',
        );

        mainController.dispose();
        subController.dispose();
      });
    });

    group('Engine-level float behavior', () {
      test('engine.float getter returns correct value', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true),
        );
        
        expect(controller.engine.float, isTrue);
        
        controller.setFloat(false);
        expect(controller.engine.float, isFalse);
        
        controller.dispose();
      });

      test('addWidget respects float mode', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: true),
        );
        
        controller.addWidget(id: 'a', x: 0, y: 0, w: 2, h: 1, autoPosition: false);
        controller.addWidget(id: 'b', x: 0, y: 5, w: 2, h: 1, autoPosition: false);
        
        // In float mode, b should stay at y=5
        expect(controller.getNode('b')!.y, equals(5));
        
        controller.dispose();
      });

      test('addWidget with float=false packs items', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, float: false),
        );
        
        controller.addWidget(id: 'a', x: 0, y: 0, w: 2, h: 1, autoPosition: false);
        controller.addWidget(id: 'b', x: 0, y: 5, w: 2, h: 1, autoPosition: false);
        
        // Without float, b should pack to y=1
        expect(controller.getNode('b')!.y, equals(1));
        
        controller.dispose();
      });
    });
  });
}
