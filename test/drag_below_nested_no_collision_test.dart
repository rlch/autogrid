import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Test: Dragging regular item horizontally at row 4 (directly below nested grids).
///
/// BUG: The collision behavior depends on WHERE on the regular item the mouse is:
/// - Mouse at TOP of regular item: no collision (works correctly)
/// - Mouse at BOTTOM of regular item: incorrect collision/jitter occurs
///
/// Layout (same as nested_grid_example.dart):
/// - Main grid: 12 columns, 6 rows (minRow: 6)
/// - nested-1: 5x4 at (2,0) - rows 0-3
/// - nested-2: 5x4 at (7,0) - rows 0-3  
/// - regular: 2x1 at (0,4) - row 4 (directly below nested grids)
void main() {
  Future<void> buildTestWidget(
    WidgetTester tester,
    AutoGridController mainController,
    AutoGridController subController1,
    AutoGridController subController2,
    double mainMargin,
    double subMargin,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
            child: ListenableBuilder(
              listenable: mainController,
              builder: (context, _) {
                return AutoGrid(
                  id: 'main',
                  controller: mainController,
                  options: AutoGridOptions(
                    column: 12,
                    margin: mainMargin,
                    minRow: 6,
                    float: true,
                  ),
                  children: mainController.nodes.map((node) {
                    Widget child;
                    if (node.id == 'regular') {
                      child = Container(
                        key: const Key('regular-item'),
                        color: Colors.orange.shade100,
                        child: const Center(child: Text('Regular')),
                      );
                    } else if (node.id == 'nested-1') {
                      child = Container(
                        color: Colors.green.shade100,
                        child: ListenableBuilder(
                          listenable: subController1,
                          builder: (context, _) {
                            return AutoGrid(
                              id: 'sub1',
                              controller: subController1,
                              options: AutoGridOptions(
                                margin: subMargin,
                                column: 5,
                              ),
                              children: subController1.nodes.map((n) {
                                return AutoGridItem.fromNode(
                                  node: n,
                                  child: Container(
                                    color: Colors.green.shade200,
                                    child: Center(child: Text(n.id)),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      );
                    } else if (node.id == 'nested-2') {
                      child = Container(
                        color: Colors.blue.shade100,
                        child: ListenableBuilder(
                          listenable: subController2,
                          builder: (context, _) {
                            return AutoGrid(
                              id: 'sub2',
                              controller: subController2,
                              options: AutoGridOptions(
                                margin: subMargin,
                                column: 5,
                              ),
                              children: subController2.nodes.map((n) {
                                return AutoGridItem.fromNode(
                                  node: n,
                                  child: Container(
                                    color: Colors.blue.shade200,
                                    child: Center(child: Text(n.id)),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      );
                    } else {
                      child = Container(color: Colors.grey);
                    }
                    return AutoGridItem.fromNode(node: node, child: child);
                  }).toList(),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Drag at row 4 (below nested grids) - mouse position on widget matters', () {
    testWidgets('mouse at TOP of regular widget - no collision (works)', (tester) async {
      const double mainMargin = 8;
      const double subMargin = 4;

      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
          float: true,
        ),
      );

      // Regular at row 4 (h=1 so it's just one row directly below nested grids)
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'nested-2', x: 7, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'regular', x: 0, y: 4, w: 2, h: 1, autoPosition: false);

      final subController1 = AutoGridController(
        options: const AutoGridOptions(margin: subMargin, column: 5),
      );
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);

      final subController2 = AutoGridController(
        options: const AutoGridOptions(margin: subMargin, column: 5),
      );
      subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);

      await buildTestWidget(tester, mainController, subController1, subController2, mainMargin, subMargin);

      // Verify initial positions
      expect(mainController.getNode('regular')!.y, 4);
      expect(mainController.getNode('nested-1')!.y, 0);
      expect(mainController.getNode('nested-2')!.y, 0);

      // Find regular item and get its bounds
      final regularItem = find.byKey(const Key('regular-item'));
      final regularRect = tester.getRect(regularItem);

      // Start drag from TOP of regular widget (near top edge)
      final startPos = Offset(regularRect.center.dx, regularRect.top + 2);

      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      final cellWidth = mainGridBox.width / 12;

      // Target: drag to right edge, keeping same y
      final target = Offset(mainGridBox.left + cellWidth * 11, startPos.dy);

      final gesture = await tester.startGesture(startPos);
      await tester.pump(const Duration(milliseconds: 100));

      for (var i = 1; i <= 20; i++) {
        await gesture.moveTo(Offset.lerp(startPos, target, i / 20)!);
        await tester.pump(const Duration(milliseconds: 50));
      }

      await gesture.up();
      await tester.pumpAndSettle();

      // Verify no collisions - nested grids should stay at y=0
      expect(mainController.getNode('nested-1')!.y, 0,
          reason: 'nested-1 should stay at y=0 when dragging with mouse at TOP');
      expect(mainController.getNode('nested-2')!.y, 0,
          reason: 'nested-2 should stay at y=0 when dragging with mouse at TOP');
      expect(mainController.getNode('regular')!.y, 4,
          reason: 'regular should stay at y=4');
    });

    testWidgets('mouse at BOTTOM of regular widget - BUG: collision occurs', (tester) async {
      const double mainMargin = 8;
      const double subMargin = 4;

      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
          float: true,
        ),
      );

      // Regular at row 4 (h=1 so it's just one row directly below nested grids)
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'nested-2', x: 7, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'regular', x: 0, y: 4, w: 2, h: 1, autoPosition: false);

      final subController1 = AutoGridController(
        options: const AutoGridOptions(margin: subMargin, column: 5),
      );
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);

      final subController2 = AutoGridController(
        options: const AutoGridOptions(margin: subMargin, column: 5),
      );
      subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);

      await buildTestWidget(tester, mainController, subController1, subController2, mainMargin, subMargin);

      // Verify initial positions
      expect(mainController.getNode('regular')!.y, 4);
      expect(mainController.getNode('nested-1')!.y, 0);
      expect(mainController.getNode('nested-2')!.y, 0);

      // Find regular item and get its bounds
      final regularItem = find.byKey(const Key('regular-item'));
      final regularRect = tester.getRect(regularItem);

      // Start drag from BOTTOM of regular widget (near bottom edge)
      final startPos = Offset(regularRect.center.dx, regularRect.bottom - 2);

      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      final cellWidth = mainGridBox.width / 12;

      // Target: drag to right edge, keeping same y
      final target = Offset(mainGridBox.left + cellWidth * 11, startPos.dy);

      final gesture = await tester.startGesture(startPos);
      await tester.pump(const Duration(milliseconds: 100));

      for (var i = 1; i <= 20; i++) {
        await gesture.moveTo(Offset.lerp(startPos, target, i / 20)!);
        await tester.pump(const Duration(milliseconds: 50));
      }

      await gesture.up();
      await tester.pumpAndSettle();

      // BUG: When mouse is at bottom of regular item, nested grids incorrectly collide
      // Expected: nested grids stay at y=0 (no collision - regular is BELOW them at row 4)
      expect(mainController.getNode('nested-1')!.y, 0,
          reason: 'BUG: nested-1 should stay at y=0, but collision pushed it');
      expect(mainController.getNode('nested-2')!.y, 0,
          reason: 'BUG: nested-2 should stay at y=0, but collision pushed it');
      expect(mainController.getNode('regular')!.y, 4,
          reason: 'regular should stay at y=4');
    });
  });
}
