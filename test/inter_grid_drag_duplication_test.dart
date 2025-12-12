import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Tests for inter-grid drag functionality using the CORRECT pattern:
/// - All children built dynamically from controller.nodes
/// - No mixing of static and dynamic children
void main() {
  group('Inter-grid drag (correct dynamic children pattern)', () {
    testWidgets('drag item from main grid into nested grid and back', (tester) async {
      late AutoGridController mainController;
      late AutoGridController subController1;
      
      const double mainMargin = 8;
      const double subMargin = 4;
      
      final Map<String, Widget> mainDroppedWidgets = {};
      final Map<String, Widget> subDroppedWidgets = {};

      mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
        ),
      );
      
      // Add initial items to main grid via controller (DYNAMIC pattern)
      mainController.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2);
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4);

      subController1 = AutoGridController(
        options: const AutoGridOptions(
          margin: subMargin,
          column: 5,
        ),
      );

      // Add initial items to sub-grid 1
      subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
      subController1.addWidget(id: 's1-2', x: 2, y: 0, w: 1, h: 1);

      Widget buildMainItem(String id) {
        switch (id) {
          case 'regular':
            return Container(
              color: Colors.orange.shade100,
              child: const Text('Regular Item'),
            );
          case 'nested-1':
            return Container(
              color: Colors.green.shade100,
              child: ClipRRect(
                child: ListenableBuilder(
                  listenable: subController1,
                  builder: (context, _) {
                    return AutoGrid(
                      id: 'sub1',
                      controller: subController1,
                      options: const AutoGridOptions(
                        margin: subMargin,
                        column: 5,
                      ),
                      acceptExternalDrag: true,
                      acceptWidgets: true,
                      onExternalDrop: (data, node) {
                        subDroppedWidgets[data.id] = Container(
                          color: Colors.green.shade200,
                          child: Text('Transferred: ${data.id}'),
                        );
                        return subDroppedWidgets[data.id]!;
                      },
                      children: subController1.nodes.map((node) {
                        Widget child;
                        if (subDroppedWidgets.containsKey(node.id)) {
                          child = subDroppedWidgets[node.id]!;
                        } else {
                          child = Container(
                            color: Colors.green.shade200,
                            child: Text(node.id),
                          );
                        }
                        return AutoGridItem.fromNode(node: node, child: child);
                      }).toList(),
                    );
                  },
                ),
              ),
            );
          default:
            return mainDroppedWidgets[id] ?? Container(
              color: Colors.orange.shade100,
              child: Text('Dropped: $id'),
            );
        }
      }

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ListenableBuilder(
                listenable: mainController,
                builder: (context, _) {
                  return Container(
                    height: 400,
                    color: Colors.yellow.shade100,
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
                      onExternalDrop: (data, node) {
                        mainDroppedWidgets[data.id] = Container(
                          color: Colors.orange.shade100,
                          child: Text('Returned: ${data.id}'),
                        );
                        return mainDroppedWidgets[data.id]!;
                      },
                      // DYNAMIC: ALL children from controller.nodes
                      children: mainController.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: buildMainItem(node.id),
                        );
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

      // Initial state
      expect(mainController.nodes.any((n) => n.id == 'regular'), true);
      expect(find.text('Regular Item'), findsOneWidget);

      final subGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'sub1');
      expect(subGrid, findsOneWidget);

      // ===== PART 1: Drag from main to nested =====
      final regularItem = find.text('Regular Item');
      final dragStart = tester.getCenter(regularItem);
      final dropTarget = tester.getCenter(subGrid);

      final gesture = await tester.startGesture(dragStart);
      await tester.pump(const Duration(milliseconds: 500));
      await gesture.moveTo(dropTarget);
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.up();
      await tester.pumpAndSettle();

      // After drag to nested:
      // - Item should be in subController1, not mainController
      expect(mainController.nodes.any((n) => n.id == 'regular'), false,
          reason: 'regular should be removed from mainController after drag to nested');
      expect(subController1.nodes.any((n) => n.id == 'regular'), true,
          reason: 'regular should be in subController1 after drop');
      
      // Visual: "Regular Item" should not be visible (now shows "Transferred: regular")
      expect(find.text('Regular Item'), findsNothing);
      expect(find.text('Transferred: regular'), findsOneWidget);

      // ===== PART 2: Drag back from nested to main =====
      final transferredItem = find.text('Transferred: regular');
      final dragStart2 = tester.getCenter(transferredItem);
      
      // Drag to empty area in main grid (away from nested)
      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridBox = tester.getRect(mainGrid);
      final dropTarget2 = Offset(mainGridBox.left + 50, mainGridBox.top + 250);

      final gesture2 = await tester.startGesture(dragStart2);
      await tester.pump(const Duration(milliseconds: 500));
      await gesture2.moveTo(dropTarget2);
      await tester.pump(const Duration(milliseconds: 200));
      await gesture2.up();
      await tester.pumpAndSettle();

      // After drag back to main:
      // - Item should be in mainController, not subController1
      expect(mainController.nodes.any((n) => n.id == 'regular'), true,
          reason: 'regular should be back in mainController');
      expect(subController1.nodes.any((n) => n.id == 'regular'), false,
          reason: 'regular should be removed from subController1');
      
      // Visual: Since "regular" is a known ID in buildMainItem, it renders as "Regular Item"
      // (not "Returned: regular" from mainDroppedWidgets)
      expect(find.text('Regular Item'), findsOneWidget);
    });
  });
}
