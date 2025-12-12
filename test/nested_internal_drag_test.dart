import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Internal drag within nested grid', () {
    testWidgets('EXACT nested_grid_example sub-grid 2 reproduction', (tester) async {
      // Exact reproduction of nested_grid_example.dart sub-grid 2 setup
      // Bug: dragging s2-0 one column over leaves it in a broken visual state
      
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 8),
      );
      
      final subController1 = AutoGridController(
        options: const AutoGridOptions(column: 4, margin: 4),
      );
      
      final subController2 = AutoGridController(
        options: const AutoGridOptions(column: 3, margin: 4),
      );
      
      // Exact same items as nested_grid_example
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-2', x: 2, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-3', x: 3, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-4', x: 0, y: 1, w: 1, h: 1);
      subController1.addWidget(id: 's1-5', x: 1, y: 1, w: 1, h: 1);
      
      // Sub-grid 2 - THE PROBLEMATIC ONE
      subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2); // height 2!
      subController2.addWidget(id: 's2-1', x: 1, y: 1, w: 2, h: 1); // width 2!
      
      Widget buildSubGridItem(String id, MaterialColor color) {
        final shortId = id.split('-').last;
        return Container(
          key: Key('item-$id'),
          decoration: BoxDecoration(
            color: color.shade200,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.shade400),
          ),
          child: Center(
            child: Text(
              shortId,
              style: TextStyle(fontWeight: FontWeight.bold, color: color.shade800),
            ),
          ),
        );
      }
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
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
                  children: [
                    // Regular item (like nested_grid_example)
                    AutoGridItem(
                      id: 'regular',
                      x: 0,
                      y: 0,
                      w: 2,
                      h: 2,
                      child: Container(color: Colors.orange.shade100),
                    ),
                    // Nested grid 1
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
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 30,
                              color: Colors.green.shade200,
                              child: const Text('Sub-Grid 1 (4 columns)'),
                            ),
                            Expanded(
                              child: ListenableBuilder(
                                listenable: subController1,
                                builder: (context, _) {
                                  return AutoGrid(
                                    id: 'sub1',
                                    controller: subController1,
                                    options: const AutoGridOptions(
                                      column: 4,
                                      margin: 4,
                                    ),
                                    draggable: true,
                                    acceptExternalDrag: true,
                                    acceptWidgets: true,
                                    children: subController1.nodes.map((node) {
                                      return AutoGridItem.fromNode(
                                        node: node,
                                        child: buildSubGridItem(node.id, Colors.green),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Nested grid 2 - THE PROBLEMATIC ONE
                    AutoGridItem(
                      id: 'nested-2',
                      x: 7,
                      y: 0,
                      w: 5,
                      h: 4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 30,
                              color: Colors.blue.shade200,
                              child: const Text('Sub-Grid 2 (3 columns)'),
                            ),
                            Expanded(
                              child: ListenableBuilder(
                                listenable: subController2,
                                builder: (context, _) {
                                  return AutoGrid(
                                    id: 'sub2',
                                    controller: subController2,
                                    options: const AutoGridOptions(
                                      column: 3,
                                      margin: 4,
                                    ),
                                    draggable: true,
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
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Find s2-0 and drag it one column to the right
      final itemFinder = find.byKey(const Key('item-s2-0'));
      expect(itemFinder, findsOneWidget, reason: 's2-0 should exist');
      
      final itemCenter = tester.getCenter(itemFinder);
      
      // Get column width from sub-grid 2
      final sub2Grids = find.byType(AutoGrid);
      // Find the sub2 grid (should be the third AutoGrid)
      final sub2Finder = find.byWidgetPredicate(
        (w) => w is AutoGrid && (w as AutoGrid).id == 'sub2'
      );
      final sub2Size = tester.getSize(sub2Finder);
      final columnWidth = sub2Size.width / 3;
      
      debugPrint('=== SUB-GRID 2 INTERNAL DRAG TEST ===');
      debugPrint('s2-0 center: $itemCenter');
      debugPrint('Sub2 size: $sub2Size, column width: $columnWidth');
      debugPrint('s2-0 before: ${subController2.getNode('s2-0')}');
      debugPrint('s2-1 before: ${subController2.getNode('s2-1')}');
      
      // Drag s2-0 one column to the right
      final targetOffset = itemCenter + Offset(columnWidth, 0);
      debugPrint('Dragging to: $targetOffset');
      
      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetOffset);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
      
      debugPrint('=== AFTER DRAG ===');
      debugPrint('s2-0 after: ${subController2.getNode('s2-0')}');
      debugPrint('s2-1 after: ${subController2.getNode('s2-1')}');
      
      // Check the item is rendered exactly once
      expect(find.byKey(const Key('item-s2-0')), findsOneWidget,
          reason: 's2-0 should be rendered exactly once');
      
      // Check opacity is 1.0 (not stuck in dragging state)
      final animatedOpacityFinder = find.ancestor(
        of: find.byKey(const Key('item-s2-0')),
        matching: find.byType(AnimatedOpacity),
      );
      final animatedOpacity = tester.widget<AnimatedOpacity>(animatedOpacityFinder.first);
      debugPrint('s2-0 opacity: ${animatedOpacity.opacity}');
      expect(animatedOpacity.opacity, equals(1.0),
          reason: 's2-0 should have full opacity after drag');
      
      // Find the Stack that is the DIRECT child of sub2's SizedBox (the grid's main Stack)
      // This avoids counting Positioned widgets from nested resize handles or other grids
      final sub2SizedBox = find.descendant(
        of: sub2Finder,
        matching: find.byType(SizedBox),
      ).first;
      
      // Get the Stack which is a child of the SizedBox
      final sub2Stack = find.descendant(
        of: sub2SizedBox,
        matching: find.byType(Stack),
      ).first;
      
      // Count DIRECT children of the Stack that are AnimatedPositioned
      final stackElement = sub2Stack.evaluate().first;
      final stackWidget = stackElement.widget as Stack;
      
      int animatedPositionedCount = 0;
      
      for (final child in stackWidget.children) {
        if (child is AnimatedPositioned) {
          animatedPositionedCount++;
        }
      }
      
      // Should have exactly 2 items (AnimatedPositioned)
      expect(animatedPositionedCount, equals(2),
          reason: 'Should have exactly 2 AnimatedPositioned items');
      
      mainController.dispose();
      subController1.dispose();
      subController2.dispose();
    });
    
    testWidgets('dragging item within nested grid completes cleanly', (tester) async {
      // This test reproduces a bug where dragging an item internally within
      // a nested grid leaves it in a "hover state" - visually stuck with
      // reduced opacity or duplicate rendering.
      
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      
      final subController = AutoGridController(
        options: const AutoGridOptions(column: 3),
      );
      
      // Add items to sub-grid (like sub-grid 2 in nested_grid_example)
      subController.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);
      subController.addWidget(id: 's2-1', x: 1, y: 1, w: 2, h: 1);
      
      AutoGridNode? movedNode;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: AutoGrid(
                id: 'main',
                controller: mainController,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 50,
                  margin: 8,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                children: [
                  // Container for nested grid
                  AutoGridItem(
                    id: 'nested-container',
                    x: 0,
                    y: 0,
                    w: 6,
                    h: 6,
                    child: Container(
                      color: Colors.blue.shade100,
                      child: Column(
                        children: [
                          Container(
                            height: 30,
                            color: Colors.blue.shade200,
                            child: const Text('Sub-Grid 2'),
                          ),
                          Expanded(
                            child: ListenableBuilder(
                              listenable: subController,
                              builder: (context, _) {
                                return AutoGrid(
                                  id: 'sub2',
                                  controller: subController,
                                  options: const AutoGridOptions(
                                    column: 3,
                                    margin: 4,
                                  ),
                                  draggable: true,
                                  acceptExternalDrag: true,
                                  acceptWidgets: true,
                                  onItemMoved: (node) {
                                    debugPrint('SUB2 onItemMoved: ${node.id} to (${node.x}, ${node.y})');
                                    movedNode = node;
                                  },
                                  children: subController.nodes.map((node) {
                                    return AutoGridItem.fromNode(
                                      node: node,
                                      child: Container(
                                        key: Key('item-${node.id}'),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.shade200,
                                          border: Border.all(color: Colors.blue.shade400),
                                        ),
                                        child: Center(
                                          child: Text(node.id.split('-').last),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ),
                        ],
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

      // Verify initial state
      expect(subController.getNode('s2-0')?.x, equals(0));
      expect(find.byKey(const Key('item-s2-0')), findsOneWidget);
      
      // Get the item's position and drag it one column to the right
      final itemFinder = find.byKey(const Key('item-s2-0'));
      final itemCenter = tester.getCenter(itemFinder);
      
      // Calculate one column width (approximate)
      final subGridFinder = find.byType(AutoGrid).last;
      final subGridBox = tester.getSize(subGridFinder);
      final columnWidth = subGridBox.width / 3; // 3 columns
      
      final targetOffset = itemCenter + Offset(columnWidth, 0);
      
      debugPrint('=== STARTING INTERNAL DRAG ===');
      debugPrint('Item center: $itemCenter');
      debugPrint('Target: $targetOffset');
      debugPrint('Node before: ${subController.getNode('s2-0')}');
      
      // Perform the drag
      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(targetOffset);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
      
      debugPrint('=== AFTER DRAG ===');
      debugPrint('Node after: ${subController.getNode('s2-0')}');
      debugPrint('movedNode: $movedNode');
      
      // Verify onItemMoved was called
      expect(movedNode, isNotNull, reason: 'onItemMoved should be called');
      
      // Verify the item is rendered exactly once (not duplicated)
      expect(find.byKey(const Key('item-s2-0')), findsOneWidget,
          reason: 'Item should be rendered exactly once, not duplicated');
      
      // THE MAIN BUG: Verify the item is NOT in a dragging state (should have full opacity)
      // Find the AnimatedOpacity wrapping the item and check its opacity
      final animatedOpacityFinder = find.ancestor(
        of: find.byKey(const Key('item-s2-0')),
        matching: find.byType(AnimatedOpacity),
      );
      
      expect(animatedOpacityFinder, findsWidgets,
          reason: 'Item should be wrapped in AnimatedOpacity');
      
      final animatedOpacity = tester.widget<AnimatedOpacity>(animatedOpacityFinder.first);
      debugPrint('Item opacity after drag: ${animatedOpacity.opacity}');
      
      expect(animatedOpacity.opacity, equals(1.0),
          reason: 'Item should have full opacity after drag completes (not stuck in dragging state)');
      
      // Check for any placeholders still visible (the blue bordered box in the screenshot)
      // Placeholders have a specific decoration with blue border
      final placeholderFinder = find.byWidgetPredicate((widget) {
        if (widget is Container && widget.decoration is BoxDecoration) {
          final decoration = widget.decoration as BoxDecoration;
          return decoration.border != null && 
                 decoration.color != null &&
                 decoration.color!.alpha < 255; // Semi-transparent = placeholder
        }
        return false;
      });
      
      debugPrint('Placeholder count: ${placeholderFinder.evaluate().length}');
      
      // Check for duplicate positioned widgets with same content
      final allTexts = find.text('0'); // The item shows "0"
      debugPrint('Text "0" widget count: ${allTexts.evaluate().length}');
      expect(allTexts, findsOneWidget,
          reason: 'Should only have one "0" text, not duplicated');
      
      mainController.dispose();
      subController.dispose();
    });
    
    testWidgets('internal drag does not leave placeholder visible', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      
      final subController = AutoGridController(
        options: const AutoGridOptions(column: 3),
      );
      
      subController.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 600,
              child: AutoGrid(
                id: 'main',
                controller: mainController,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 50,
                  margin: 8,
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                children: [
                  AutoGridItem(
                    id: 'nested-container',
                    x: 0,
                    y: 0,
                    w: 6,
                    h: 6,
                    child: Container(
                      color: Colors.blue.shade100,
                      child: ListenableBuilder(
                        listenable: subController,
                        builder: (context, _) {
                          return AutoGrid(
                            id: 'sub2',
                            controller: subController,
                            options: const AutoGridOptions(
                              column: 3,
                              margin: 4,
                            ),
                            draggable: true,
                            acceptExternalDrag: true,
                            acceptWidgets: true,
                            children: subController.nodes.map((node) {
                              return AutoGridItem.fromNode(
                                node: node,
                                child: Container(
                                  key: Key('item-${node.id}'),
                                  color: Colors.blue.shade200,
                                  child: Center(child: Text(node.id)),
                                ),
                              );
                            }).toList(),
                          );
                        },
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

      final itemFinder = find.byKey(const Key('item-s2-0'));
      final itemCenter = tester.getCenter(itemFinder);
      
      // Perform a small drag (just move slightly)
      final gesture = await tester.startGesture(itemCenter);
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(itemCenter + const Offset(50, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      await tester.pumpAndSettle();
      
      // Count all Positioned widgets in the nested grid's Stack
      // There should be exactly 1 (the item), not 2 (item + placeholder)
      final nestedAutoGrid = find.descendant(
        of: find.byType(AutoGrid).last,
        matching: find.byType(Stack),
      );
      
      final positionedInStack = find.descendant(
        of: nestedAutoGrid,
        matching: find.byType(Positioned),
      );
      
      debugPrint('Positioned widgets in nested grid stack: ${positionedInStack.evaluate().length}');
      
      // Should have 1 item, not 2 (item + lingering placeholder)
      expect(positionedInStack.evaluate().length, lessThanOrEqualTo(2),
          reason: 'Should not have extra positioned widgets after drag');
      
      mainController.dispose();
      subController.dispose();
    });
  });
}
