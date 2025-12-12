import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Widget test: Drag regular item horizontally at row 4 (below nested grids).
/// 
/// Bug: When mouse is at the bottom of the dragged widget, incorrect collisions
/// occur with nested grids above, causing them to jitter/move.
/// 
/// This test matches the exact setup of NestedGridExample.
void main() {
  testWidgets('drag regular item below nested grids - collision bug', (tester) async {
    const double mainMargin = 8;
    const double subMargin = 4;

    final mainController = AutoGridController(
      options: const AutoGridOptions(
        column: 12,
        margin: mainMargin,
      ),
    );

    // Same layout as nested_grid_example.dart
    mainController.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2);
    mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4);
    mainController.addWidget(id: 'nested-2', x: 7, y: 0, w: 5, h: 4);

    // Sub-grid controllers with inheritParentColumns (like NestedGridExample)
    final subController1 = AutoGridController(
      options: const AutoGridOptions(
        margin: subMargin,
        inheritParentColumns: true,
      ),
    );
    subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
    subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
    subController1.addWidget(id: 's1-2', x: 2, y: 0, w: 1, h: 1);
    subController1.addWidget(id: 's1-3', x: 3, y: 0, w: 1, h: 1);
    subController1.addWidget(id: 's1-4', x: 0, y: 1, w: 1, h: 1);
    subController1.addWidget(id: 's1-5', x: 1, y: 1, w: 1, h: 1);

    final subController2 = AutoGridController(
      options: const AutoGridOptions(
        margin: subMargin,
        inheritParentColumns: true,
      ),
    );
    subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);
    subController2.addWidget(id: 's2-1', x: 1, y: 1, w: 2, h: 1);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(
              listenable: mainController,
              builder: (context, _) {
                return Container(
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
                      margin: mainMargin,
                      minRow: 6,
                    ),
                    acceptExternalDrag: true,
                    acceptWidgets: true,
                    children: mainController.nodes.map((node) {
                      Widget child;
                      if (node.id == 'regular') {
                        child = Container(
                          key: const Key('regular-item'),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.orange.shade300),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Regular Item',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange.shade800,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                'Drag me!',
                                style: TextStyle(fontSize: 10, color: Colors.orange.shade600),
                              ),
                            ],
                          ),
                        );
                      } else if (node.id == 'nested-1') {
                        child = Container(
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
                                      margin: subMargin,
                                      inheritParentColumns: true,
                                      dragPause: Duration(seconds: 3),
                                    ),
                                    acceptExternalDrag: true,
                                    acceptWidgets: true,
                                    children: subController1.nodes.map((n) {
                                      return AutoGridItem.fromNode(
                                        node: n,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade200,
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: Colors.green.shade400),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      } else if (node.id == 'nested-2') {
                        child = Container(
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
                                      margin: subMargin,
                                      inheritParentColumns: true,
                                      dragPause: Duration(seconds: 3),
                                    ),
                                    acceptExternalDrag: true,
                                    acceptWidgets: true,
                                    children: subController2.nodes.map((n) {
                                      return AutoGridItem.fromNode(
                                        node: n,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade200,
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: Colors.blue.shade400),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      } else {
                        child = Container(color: Colors.grey);
                      }
                      return AutoGridItem.fromNode(node: node, child: child);
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Find regular item
    final regularItem = find.byKey(const Key('regular-item'));
    final regularRect = tester.getRect(regularItem);

    // STEP 1: Drag regular item DOWN to row 4 (below nested grids)
    final startPos = Offset(regularRect.center.dx, regularRect.center.dy);
    final moveDownTarget = Offset(startPos.dx, startPos.dy + 250);

    var gesture = await tester.startGesture(startPos);
    await tester.pump();

    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(Offset.lerp(startPos, moveDownTarget, i / 10)!);
      await tester.pump();
    }

    await gesture.up();
    await tester.pumpAndSettle();

    // Verify regular is now at row 4
    expect(mainController.getNode('regular')!.y, 4, reason: 'Regular should be at y=4 after drag down');

    // Get updated rect after move
    final regularItemAfterMove = find.byKey(const Key('regular-item'));
    final regularRectAfterMove = tester.getRect(regularItemAfterMove);

    // Record initial positions
    final nested1Initial = mainController.getNode('nested-1')!;
    final nested2Initial = mainController.getNode('nested-2')!;

    // STEP 2: Drag horizontally with mouse at BOTTOM of regular widget
    final horizontalStart = Offset(regularRectAfterMove.center.dx, regularRectAfterMove.bottom - 5);
    final horizontalTarget = Offset(regularRectAfterMove.center.dx + 400, horizontalStart.dy);

    gesture = await tester.startGesture(horizontalStart);
    await tester.pump();

    bool collisionDetected = false;
    for (var i = 1; i <= 20; i++) {
      final currentPos = Offset.lerp(horizontalStart, horizontalTarget, i / 20)!;
      await gesture.moveTo(currentPos);
      await tester.pump();

      final nested1Now = mainController.getNode('nested-1')!;
      final nested2Now = mainController.getNode('nested-2')!;

      if (nested1Now.y != nested1Initial.y || nested2Now.y != nested2Initial.y) {
        collisionDetected = true;
      }
    }

    await gesture.up();
    await tester.pumpAndSettle();

    // Final assertions
    final nested1Final = mainController.getNode('nested-1')!;
    final nested2Final = mainController.getNode('nested-2')!;

    expect(collisionDetected, false, reason: 'No collision should occur when dragging below nested grids');
    expect(nested1Final.y, 0, reason: 'nested-1 should stay at y=0');
    expect(nested2Final.y, 0, reason: 'nested-2 should stay at y=0');
  });
}
