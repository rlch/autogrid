import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  testWidgets('DEBUG: verify both DragTargets are hit', (tester) async {
    // Simplest possible nested DragTarget test
    int outerHits = 0;
    int innerHits = 0;
    
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              // Draggable
              Draggable<String>(
                data: 'test',
                feedback: Container(width: 50, height: 50, color: Colors.red),
                child: Container(width: 100, height: 50, color: Colors.blue, child: Text('Drag')),
              ),
              // Nested DragTargets
              Expanded(
                child: DragTarget<String>(
                  onAcceptWithDetails: (d) {
                    outerHits++;
                    debugPrint('OUTER HIT');
                  },
                  builder: (ctx, _, __) => Container(
                    color: Colors.grey,
                    child: Center(
                      child: SizedBox(
                        width: 200,
                        height: 200,
                        child: DragTarget<String>(
                          onAcceptWithDetails: (d) {
                            innerHits++;
                            debugPrint('INNER HIT');
                          },
                          builder: (ctx, _, __) => Container(color: Colors.green),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dragStart = tester.getCenter(find.text('Drag'));
    final innerTarget = tester.getCenter(find.byType(DragTarget<String>).last);

    debugPrint('Drag from $dragStart to $innerTarget');

    final gesture = await tester.startGesture(dragStart);
    await tester.pump();
    await gesture.moveTo(innerTarget);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('outerHits: $outerHits, innerHits: $innerHits');
    
    // Only inner should be hit - Flutter gives innermost priority
    expect(innerHits, 1, reason: 'Inner should be hit');
    expect(outerHits, 0, reason: 'Outer should NOT be hit when inner accepts');
  });

  testWidgets('DEBUG: nested DragTarget with GestureDetector in between', (tester) async {
    // This simulates the AutoGrid structure: parent DragTarget > GestureDetector > child DragTarget
    int outerHits = 0;
    int innerHits = 0;
    
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Draggable<String>(
                data: 'test',
                feedback: Container(width: 50, height: 50, color: Colors.red),
                child: Container(width: 100, height: 50, color: Colors.blue, child: Text('Drag')),
              ),
              Expanded(
                child: DragTarget<String>(
                  onAcceptWithDetails: (d) {
                    outerHits++;
                    debugPrint('OUTER HIT');
                  },
                  builder: (ctx, _, __) => Container(
                    color: Colors.grey,
                    child: Center(
                      // This GestureDetector simulates the parent grid item's drag handler
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onPanStart: (_) => debugPrint('PAN START'),
                        child: SizedBox(
                          width: 200,
                          height: 200,
                          child: DragTarget<String>(
                            onAcceptWithDetails: (d) {
                              innerHits++;
                              debugPrint('INNER HIT');
                            },
                            builder: (ctx, _, __) => Container(color: Colors.green),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dragStart = tester.getCenter(find.text('Drag'));
    final innerTarget = tester.getCenter(find.byType(DragTarget<String>).last);

    final gesture = await tester.startGesture(dragStart);
    await tester.pump();
    await gesture.moveTo(innerTarget);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('With GestureDetector: outerHits=$outerHits, innerHits=$innerHits');
    
    expect(innerHits, 1, reason: 'Inner should still be hit with GestureDetector.translucent');
  });

  testWidgets('DEBUG: nested DragTarget with OPAQUE GestureDetector', (tester) async {
    int outerHits = 0;
    int innerHits = 0;
    
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Draggable<String>(
                data: 'test',
                feedback: Container(width: 50, height: 50, color: Colors.red),
                child: Container(width: 100, height: 50, color: Colors.blue, child: Text('Drag')),
              ),
              Expanded(
                child: DragTarget<String>(
                  onAcceptWithDetails: (d) {
                    outerHits++;
                    debugPrint('OUTER HIT');
                  },
                  builder: (ctx, _, __) => Container(
                    color: Colors.grey,
                    child: Center(
                      // OPAQUE GestureDetector - should block inner DragTarget
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => debugPrint('PAN START'),
                        child: SizedBox(
                          width: 200,
                          height: 200,
                          child: DragTarget<String>(
                            onAcceptWithDetails: (d) {
                              innerHits++;
                              debugPrint('INNER HIT');
                            },
                            builder: (ctx, _, __) => Container(color: Colors.green),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dragStart = tester.getCenter(find.text('Drag'));
    final innerTarget = tester.getCenter(find.byType(DragTarget<String>).last);

    final gesture = await tester.startGesture(dragStart);
    await tester.pump();
    await gesture.moveTo(innerTarget);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('With OPAQUE GestureDetector: outerHits=$outerHits, innerHits=$innerHits');
    
    // This should show the problem - opaque blocks the inner target
    expect(innerHits, 1, reason: 'Inner should be hit even with opaque - THIS MAY FAIL');
  });

  testWidgets('drag from sidebar into sub-grid with plain AutoGrid', (tester) async {
    // Exactly replicates example/lib/main.dart structure
    final parentController = AutoGridController(
      options: const AutoGridOptions(column: 12),
      initialNodes: [
        AutoGridNode(id: 'widget-1', x: 0, y: 0, w: 4, h: 3),
      ],
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(column: 4),
      initialNodes: [
        AutoGridNode(id: 'sub_1', x: 0, y: 0, w: 1, h: 1),
      ],
    );

    int parentDropCount = 0;
    int subGridDropCount = 0;
    String? lastParentDropId;
    String? lastSubGridDropId;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              // LEFT SIDEBAR - draggable items (like example app)
              Container(
                width: 200,
                color: Colors.grey.shade200,
                child: Column(
                  children: [
                    const Text('Sidebar'),
                    const SizedBox(height: 20),
                    // Sub-grid draggable (like "Tiny 1x1" in example)
                    AutoGridDraggable(
                      data: const AutoGridDragData(
                        id: 'sub-item-drag',
                        w: 1,
                        h: 1,
                        extra: {'isSubItem': true},
                      ),
                      feedback: Container(
                        width: 50,
                        height: 50,
                        color: Colors.teal,
                        child: const Center(child: Text('1x1')),
                      ),
                      child: Container(
                        width: 100,
                        height: 50,
                        color: Colors.teal.shade100,
                        child: const Text('Tiny 1x1'),
                      ),
                    ),
                  ],
                ),
              ),
              // MAIN GRID AREA
              Expanded(
                child: SizedBox(
                  height: 600,
                  child: AutoGrid(
                    controller: parentController,
                    options: const AutoGridOptions(column: 12, margin: 10),
                    draggable: true,
                    resizable: true,
                    acceptExternalDrag: true,
                    onExternalDrop: (data, node) {
                      parentDropCount++;
                      lastParentDropId = data.id;
                      debugPrint('PARENT DROP: ${data.id} at (${node.x}, ${node.y})');
                      return Container(color: Colors.orange);
                    },
                    children: [
                      AutoGridItem.fromNode(
                        node: parentController.nodes.first,
                        // This is the nested grid widget - matches example app _buildWidgetContent
                        child: Stack(
                          children: [
                            // Background
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.purple.shade300),
                              ),
                            ),
                            // Sub-grid (THIS IS THE TARGET)
                            AutoGridSubGrid(
                              controller: subController,
                              options: const AutoGridOptions(column: 4, margin: 5),
                              acceptExternalDrag: true,
                              showBackground: true,
                              onExternalDrop: (data, node) {
                                subGridDropCount++;
                                lastSubGridDropId = data.id;
                                debugPrint('SUB-GRID DROP: ${data.id} at (${node.x}, ${node.y})');
                                return Container(color: Colors.green);
                              },
                              childBuilder: (node) => Container(
                                color: Colors.blue.shade200,
                                child: Center(child: Text(node.id)),
                              ),
                            ),
                            // Close button overlay (like example app)
                            Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.purple.shade100,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.close, size: 12),
                              ),
                            ),
                          ],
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
    );

    await tester.pumpAndSettle();

    // Verify initial state
    expect(parentController.nodes.length, 1);
    expect(subController.nodes.length, 1);
    expect(parentDropCount, 0);
    expect(subGridDropCount, 0);

    // Find the draggable and the sub-grid
    final draggable = find.text('Tiny 1x1');
    expect(draggable, findsOneWidget);
    
    final subGrid = find.byType(AutoGridSubGrid);
    expect(subGrid, findsOneWidget);

    // Get positions
    final dragStart = tester.getCenter(draggable);
    final dropTarget = tester.getCenter(subGrid);

    debugPrint('Drag start: $dragStart');
    debugPrint('Drop target: $dropTarget');

    // Perform the drag
    final gesture = await tester.startGesture(dragStart);
    await tester.pump(const Duration(milliseconds: 100));
    
    // Move to target
    await gesture.moveTo(dropTarget);
    await tester.pump(const Duration(milliseconds: 100));
    
    // Drop
    await gesture.up();
    await tester.pumpAndSettle();

    // Debug output
    debugPrint('=== RESULTS ===');
    debugPrint('parentDropCount: $parentDropCount (lastId: $lastParentDropId)');
    debugPrint('subGridDropCount: $subGridDropCount (lastId: $lastSubGridDropId)');
    debugPrint('parentController.nodes: ${parentController.nodes.length}');
    debugPrint('subController.nodes: ${subController.nodes.length}');

    // THE CRITICAL ASSERTIONS:
    // Sub-grid SHOULD receive the drop
    expect(subGridDropCount, 1, reason: 'Sub-grid should receive exactly 1 drop');
    expect(lastSubGridDropId, 'sub-item-drag', reason: 'Sub-grid should have received the dragged item');
    
    // Parent should NOT receive the drop
    expect(parentDropCount, 0, reason: 'Parent should NOT receive the drop when sub-grid is the target');
    
    // Sub-grid should have a new node
    expect(subController.nodes.length, 2, reason: 'Sub-grid should now have 2 items');
  });

  testWidgets('drag from sidebar into sub-grid with AutoGridResponsive (REAL APP)', (tester) async {
    // This is EXACTLY the example app structure
    final parentController = AutoGridController(
      options: const AutoGridOptions(column: 12),
      initialNodes: [
        AutoGridNode(id: 'widget-1', x: 0, y: 0, w: 4, h: 3),
      ],
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(column: 4),
      initialNodes: [
        AutoGridNode(id: 'sub_1', x: 0, y: 0, w: 1, h: 1),
      ],
    );

    int parentDropCount = 0;
    int subGridDropCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              // LEFT SIDEBAR
              Container(
                width: 200,
                child: AutoGridDraggable(
                  data: const AutoGridDragData(
                    id: 'tiny-item',
                    w: 1,
                    h: 1,
                    extra: {'isSubItem': true},
                  ),
                  feedback: Container(width: 50, height: 50, color: Colors.teal),
                  child: Container(
                    width: 100,
                    height: 50,
                    color: Colors.teal.shade100,
                    child: const Text('Tiny'),
                  ),
                ),
              ),
              // MAIN GRID - AutoGridResponsive like the real app
              Expanded(
                child: SizedBox(
                  height: 600,
                  width: 800,
                  child: AutoGridResponsive(
                    controller: parentController,
                    cellWidth: 100,
                    maxColumn: 12,
                    options: const AutoGridOptions(margin: 10),
                    acceptExternalDrag: true,
                    onExternalDrop: (data, node) {
                      parentDropCount++;
                      debugPrint('PARENT DROP: ${data.id}');
                      return Container(color: Colors.orange);
                    },
                    children: [
                      AutoGridItem.fromNode(
                        node: parentController.nodes.first,
                        child: Stack(
                          children: [
                            Container(color: Colors.purple.shade50),
                            AutoGridSubGrid(
                              controller: subController,
                              options: const AutoGridOptions(column: 4, margin: 5),
                              acceptExternalDrag: true,
                              onExternalDrop: (data, node) {
                                subGridDropCount++;
                                debugPrint('SUB-GRID DROP: ${data.id}');
                                return Container(color: Colors.green);
                              },
                              childBuilder: (node) => Container(
                                color: Colors.blue,
                                child: Text(node.id),
                              ),
                            ),
                          ],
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
    );

    await tester.pumpAndSettle();

    final dragStart = tester.getCenter(find.text('Tiny'));
    final dropTarget = tester.getCenter(find.byType(AutoGridSubGrid));

    debugPrint('Drag: $dragStart -> $dropTarget');

    final gesture = await tester.startGesture(dragStart);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveTo(dropTarget);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('Results: parent=$parentDropCount, sub=$subGridDropCount');

    expect(subGridDropCount, 1, reason: 'Sub-grid should receive the drop');
    expect(parentDropCount, 0, reason: 'Parent should NOT receive drop');
    expect(subController.nodes.length, 2);
  });

  testWidgets('EXACT REAL APP: with SingleChildScrollView and ListenableBuilder', (tester) async {
    final parentController = AutoGridController(
      options: const AutoGridOptions(column: 12),
      initialNodes: [
        AutoGridNode(id: 'widget-1', x: 0, y: 0, w: 4, h: 3),
      ],
    );

    final subController = AutoGridController(
      options: const AutoGridOptions(column: 4),
      initialNodes: [
        AutoGridNode(id: 'sub_1', x: 0, y: 0, w: 1, h: 1),
      ],
    );

    int parentDropCount = 0;
    int subGridDropCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              // LEFT SIDEBAR
              SizedBox(
                width: 200,
                child: SingleChildScrollView(
                  child: AutoGridDraggable(
                    data: const AutoGridDragData(
                      id: 'sub_99',
                      w: 1,
                      h: 1,
                      extra: {'isSubItem': true},
                    ),
                    feedback: Container(width: 50, height: 50, color: Colors.teal),
                    child: Container(
                      width: 100,
                      height: 50,
                      color: Colors.teal.shade100,
                      child: const Text('Tiny'),
                    ),
                  ),
                ),
              ),
              // MAIN GRID - EXACTLY like _buildGridArea() 
              Expanded(
                child: ListenableBuilder(
                  listenable: parentController,
                  builder: (context, _) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: AutoGridResponsive(
                        controller: parentController,
                        cellWidth: 100,
                        maxColumn: 12,
                        options: const AutoGridOptions(margin: 10),
                        acceptExternalDrag: true,
                        onExternalDrop: (data, node) {
                          parentDropCount++;
                          debugPrint('PARENT DROP: ${data.id}');
                          return Container(color: Colors.orange);
                        },
                        children: parentController.nodes.map((node) {
                          // Check if nested grid
                          final isNestedGrid = node.id == 'widget-1';
                          if (isNestedGrid) {
                            return AutoGridItem.fromNode(
                              node: node,
                              child: Stack(
                                children: [
                                  Container(color: Colors.purple.shade50),
                                  AutoGridSubGrid(
                                    controller: subController,
                                    options: AutoGridOptions(column: node.w, margin: 10),
                                    acceptExternalDrag: true,
                                    onExternalDrop: (data, subNode) {
                                      subGridDropCount++;
                                      debugPrint('SUB-GRID DROP: ${data.id}');
                                      return Container(color: Colors.green);
                                    },
                                    childBuilder: (n) => Container(
                                      color: Colors.blue,
                                      child: Text(n.id),
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Icon(Icons.close, size: 12),
                                  ),
                                ],
                              ),
                            );
                          }
                          return AutoGridItem.fromNode(
                            node: node,
                            child: Container(color: Colors.blue),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final dragStart = tester.getCenter(find.text('Tiny'));
    final dropTarget = tester.getCenter(find.byType(AutoGridSubGrid));

    debugPrint('EXACT TEST - Drag: $dragStart -> $dropTarget');

    final gesture = await tester.startGesture(dragStart);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveTo(dropTarget);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    debugPrint('EXACT TEST - Results: parent=$parentDropCount, sub=$subGridDropCount');

    expect(subGridDropCount, 1, reason: 'Sub-grid should receive the drop');
    expect(parentDropCount, 0, reason: 'Parent should NOT receive drop');
  });
}
