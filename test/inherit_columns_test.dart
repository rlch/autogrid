import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  testWidgets('inheritParentColumns sets nested grid column count from parent item width', (tester) async {
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(
        margin: 4,
        inheritParentColumns: true,
      ),
    );

    // Add items to sub-grid
    subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
    subController.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
    subController.addWidget(id: 's1-2', x: 2, y: 0, w: 1, h: 1);
    subController.addWidget(id: 's1-3', x: 3, y: 0, w: 1, h: 1);

    print('Before build - subController.column: ${subController.column}');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: AutoGrid(
              id: 'main',
              controller: mainController,
              options: const AutoGridOptions(column: 12, margin: 8),
              children: [
                // Nested grid with w: 5 - should inherit 5 columns
                AutoGridItem(
                  id: 'nested-1',
                  x: 0,
                  y: 0,
                  w: 5,
                  h: 4,
                  child: AutoGrid(
                    id: 'sub1',
                    controller: subController,
                    options: const AutoGridOptions(
                      margin: 4,
                      inheritParentColumns: true,
                    ),
                    children: subController.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: Container(color: Colors.green),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    print('After build - subController.column: ${subController.column}');
    print('After build - subController.options.column: ${subController.options.column}');
    
    for (final node in subController.nodes) {
      print('  ${node.id}: x=${node.x}, y=${node.y}, w=${node.w}, h=${node.h}');
    }

    // The sub-grid should now have 5 columns (inherited from parent item width)
    expect(subController.column, equals(5),
        reason: 'Nested grid should inherit column count from parent item width');

    // Find the nested grid's rendered items and check their widths
    // The parent item is w:5 in a 12-column grid at 600px wide
    // Parent cell width = 600 / 12 = 50px, parent item width = 5 * 50 - margins
    // Nested grid width ~= 5 * 50 - 8*2 = 234px (with 8px margin on each side)
    // Nested cell width = 234 / 5 ≈ 46.8px
    // So each nested item (w:1) should be ~46.8 - 4*2 = ~38.8px wide
    
    // Find AnimatedPositioned widgets in the nested grid (each item is wrapped in one)
    final animatedPositioned = find.descendant(
      of: find.byKey(const ValueKey('item_sub1_s1-0')),
      matching: find.byType(AnimatedPositioned),
    );
    
    // Find any AnimatedPositioned as a simpler check
    final allAnimatedPositioned = find.byType(AnimatedPositioned);
    print('Found ${allAnimatedPositioned.evaluate().length} AnimatedPositioned widgets');
    
    // Get sizes of items with specific keys
    final item0Finder = find.byKey(const ValueKey('item_sub1_s1-0'));
    if (item0Finder.evaluate().isNotEmpty) {
      final item0Size = tester.getSize(item0Finder);
      print('Item s1-0 size: $item0Size');
      
      // Items should be roughly equal width (1/5 of nested grid minus margins)
      // If inheritance didn't work, items would be 1/12 width (much smaller)
      expect(item0Size.width, greaterThan(30), 
          reason: 'Nested items should be sized for 5 columns, not 12');
    } else {
      print('Could not find item_sub1_s1-0');
      // Dump all keys for debugging
      final allKeys = find.byType(AnimatedPositioned).evaluate().map((e) => e.widget.key).toList();
      print('AnimatedPositioned keys: $allKeys');
    }

    mainController.dispose();
    subController.dispose();
  });

  testWidgets('inheritParentColumns persists after dragging nested grid item', (tester) async {
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(
        margin: 4,
        inheritParentColumns: true,
      ),
    );

    subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
    subController.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: AutoGrid(
              id: 'main',
              controller: mainController,
              options: const AutoGridOptions(column: 12, margin: 8),
              children: [
                AutoGridItem(
                  id: 'nested-1',
                  x: 0,
                  y: 0,
                  w: 5,
                  h: 4,
                  child: AutoGrid(
                    id: 'sub1',
                    controller: subController,
                    options: const AutoGridOptions(
                      margin: 4,
                      inheritParentColumns: true,
                    ),
                    children: subController.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: Container(color: Colors.green),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initial state - should have 5 columns
    expect(subController.column, equals(5),
        reason: 'Before drag: nested grid should have 5 columns');
    print('Before drag: subController.column = ${subController.column}');

    // Find the nested grid item and drag it
    final nestedItemFinder = find.byKey(const ValueKey('item_main_nested-1'));
    expect(nestedItemFinder, findsOneWidget);

    final itemCenter = tester.getCenter(nestedItemFinder);
    print('Dragging from $itemCenter');

    // Start drag
    final gesture = await tester.startGesture(itemCenter);
    await tester.pump();

    // Move slightly
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();

    print('During drag: subController.column = ${subController.column}');

    // End drag
    await gesture.up();
    await tester.pumpAndSettle();

    print('After drag: subController.column = ${subController.column}');

    // Column count should STILL be 5, not reset to 12
    expect(subController.column, equals(5),
        reason: 'After drag: nested grid should still have 5 columns');

    mainController.dispose();
    subController.dispose();
  });

  testWidgets('inheritParentColumns persists after drag - NO external controller', (tester) async {
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );

    // Track column count via a key to access the nested AutoGrid state
    final subGridKey = GlobalKey();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: AutoGrid(
              id: 'main',
              controller: mainController,
              options: const AutoGridOptions(column: 12, margin: 8),
              children: [
                AutoGridItem(
                  id: 'nested-1',
                  x: 0,
                  y: 0,
                  w: 5,
                  h: 4,
                  child: AutoGrid(
                    key: subGridKey,
                    id: 'sub1',
                    // NO external controller - grid creates its own
                    options: const AutoGridOptions(
                      column: 12, // Start with 12, should become 5
                      margin: 4,
                      inheritParentColumns: true,
                    ),
                    children: [
                      AutoGridItem(
                        id: 's1-0',
                        x: 0,
                        y: 0,
                        w: 1,
                        h: 1,
                        child: const ColoredBox(color: Colors.green),
                      ),
                      AutoGridItem(
                        id: 's1-1',
                        x: 1,
                        y: 0,
                        w: 1,
                        h: 1,
                        child: const ColoredBox(color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Check column count via the AutoGrid's internal state
    // We need to find the nested AutoGrid and check its controller
    final subGridFinder = find.byKey(subGridKey);
    expect(subGridFinder, findsOneWidget);
    
    // Get the State object to access controller
    final subGridState = tester.state(subGridFinder);
    // Use reflection or check rendered size instead
    
    // Check the size of the first nested item - if 5 columns, it should be ~38px wide
    // If 12 columns, it would be ~15px wide
    final item0Finder = find.byKey(const ValueKey('item_sub1_s1-0'));
    expect(item0Finder, findsOneWidget);
    
    final beforeDragSize = tester.getSize(item0Finder);
    print('Before drag - item size: $beforeDragSize');
    expect(beforeDragSize.width, greaterThan(30),
        reason: 'Before drag: item should be sized for 5 columns (width > 30)');

    // Drag the nested grid item
    final nestedItemFinder = find.byKey(const ValueKey('item_main_nested-1'));
    expect(nestedItemFinder, findsOneWidget);

    final itemCenter = tester.getCenter(nestedItemFinder);
    print('Dragging from $itemCenter');

    final gesture = await tester.startGesture(itemCenter);
    await tester.pump();
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    // Re-find and check size after drag
    final afterDragSize = tester.getSize(item0Finder);
    print('After drag - item size: $afterDragSize');
    
    expect(afterDragSize.width, greaterThan(30),
        reason: 'After drag: item should STILL be sized for 5 columns (width > 30)');
    expect(afterDragSize.width, closeTo(beforeDragSize.width, 1.0),
        reason: 'Item width should not change after drag');

    mainController.dispose();
  });

  testWidgets('inheritParentColumns persists after drag - with ListenableBuilder (real app pattern)', (tester) async {
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(
        margin: 4,
        inheritParentColumns: true,
      ),
    );

    subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
    subController.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);

    int buildCount = 0;
    // Match the EXACT structure from nested_grid_example.dart
    Widget buildSubGrid() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 30,
            color: Colors.green.shade200,
            child: const Text('Header'),
          ),
          Expanded(
            child: ClipRRect(
              child: SingleChildScrollView(
                child: ListenableBuilder(
                  listenable: subController,
                  builder: (context, _) {
                    buildCount++;
                    print('buildSubGrid called (count: $buildCount), subController.column = ${subController.column}');
                    return AutoGrid(
                      id: 'sub1',
                      controller: subController,
                      options: const AutoGridOptions(
                        margin: 4,
                        inheritParentColumns: true,
                      ),
                      children: subController.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(color: Colors.green),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: ListenableBuilder(
              listenable: mainController,
              builder: (context, _) {
                return AutoGrid(
                  id: 'main',
                  controller: mainController,
                  options: const AutoGridOptions(column: 12, margin: 8),
                  children: [
                    AutoGridItem(
                      id: 'nested-1',
                      x: 0,
                      y: 0,
                      w: 5,
                      h: 4,
                      child: buildSubGrid(),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify initial state
    expect(subController.column, equals(5),
        reason: 'Before drag: nested grid should have 5 columns');
    print('Before drag: subController.column = ${subController.column}');

    // Drag the nested grid item (this triggers ListenableBuilder rebuild!)
    final nestedItemFinder = find.byKey(const ValueKey('item_main_nested-1'));
    expect(nestedItemFinder, findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(nestedItemFinder));
    await tester.pump();
    await gesture.moveBy(const Offset(50, 0));
    await tester.pump();
    
    print('During drag: subController.column = ${subController.column}');

    await gesture.up();
    await tester.pumpAndSettle();

    print('After drag: subController.column = ${subController.column}');

    // Column count should STILL be 5
    expect(subController.column, equals(5),
        reason: 'After drag: nested grid should still have 5 columns');

    mainController.dispose();
    subController.dispose();
  });

  testWidgets('inheritParentColumns updates when parent item is resized', (tester) async {
    final mainController = AutoGridController(
      options: const AutoGridOptions(column: 12, margin: 8),
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(
        margin: 4,
        inheritParentColumns: true,
      ),
    );

    subController.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 600,
            height: 400,
            child: ListenableBuilder(
              listenable: mainController,
              builder: (context, _) {
                return AutoGrid(
                  id: 'main',
                  controller: mainController,
                  options: const AutoGridOptions(column: 12, margin: 8),
                  children: [
                    AutoGridItem(
                      id: 'nested-1',
                      x: 0,
                      y: 0,
                      w: 5,
                      h: 4,
                      child: ListenableBuilder(
                        listenable: subController,
                        builder: (context, _) {
                          return AutoGrid(
                            id: 'sub1',
                            controller: subController,
                            options: const AutoGridOptions(
                              margin: 4,
                              inheritParentColumns: true,
                            ),
                            children: subController.nodes.map((node) {
                              return AutoGridItem.fromNode(
                                node: node,
                                child: Container(color: Colors.green),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Initial state: parent item w=5 → nested grid has 5 columns
    expect(subController.column, equals(5));
    print('Initial: subController.column = ${subController.column}');

    // Resize parent item from w=5 to w=6
    mainController.updateWidget('nested-1', w: 6);
    await tester.pumpAndSettle();

    print('After resize to w=6: subController.column = ${subController.column}');

    // Nested grid should now have 6 columns
    expect(subController.column, equals(6),
        reason: 'After resizing parent item to w=6, nested grid should have 6 columns');

    mainController.dispose();
    subController.dispose();
  });
}
