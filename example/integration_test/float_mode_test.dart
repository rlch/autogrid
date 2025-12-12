import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test to verify float mode behavior.
/// 
/// Run with: flutter test integration_test/float_mode_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Float mode FALSE (packing)', () {
    testWidgets('drag item DOWN in main grid - should pack back to top', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
          float: false,
        ),
      );

      // Simple layout: one item at top
      mainController.addWidget(id: 'item-a', x: 0, y: 0, w: 3, h: 1, autoPosition: false);
      mainController.addWidget(id: 'item-b', x: 4, y: 0, w: 3, h: 1, autoPosition: false);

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
                    options: const AutoGridOptions(
                      column: 12,
                      margin: 8,
                      minRow: 8,
                      float: false,
                    ),
                    background: AutoGridBackground(
                      column: 12,
                      margin: 8,
                      lineColor: Colors.grey.shade300,
                    ),
                    children: mainController.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: Container(
                          key: Key('item-${node.id}'),
                          decoration: BoxDecoration(
                            color: node.id == 'item-a' ? Colors.blue.shade200 : Colors.green.shade200,
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              '${node.id}\ny=${node.y}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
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
      await Future.delayed(const Duration(seconds: 1));

      // Verify initial position
      expect(mainController.getNode('item-a')!.y, 0);
      debugPrint('Initial: item-a y=${mainController.getNode("item-a")!.y}');

      // Find item-a and drag it DOWN
      final itemA = find.byKey(const Key('item-item-a'));
      final itemRect = tester.getRect(itemA);
      
      debugPrint('Item rect: $itemRect');

      final startPos = itemRect.center;
      final endPos = Offset(startPos.dx, startPos.dy + 200); // Drag down ~4 rows

      debugPrint('Dragging from $startPos to $endPos');

      final gesture = await tester.startGesture(startPos);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Drag slowly
      const steps = 20;
      for (var i = 1; i <= steps; i++) {
        final progress = i / steps;
        final currentPos = Offset.lerp(startPos, endPos, progress)!;
        await gesture.moveTo(currentPos);
        await tester.pump(const Duration(milliseconds: 50));
        
        if (i % 5 == 0) {
          debugPrint('Step $i: item-a y=${mainController.getNode("item-a")!.y}');
        }
      }

      await gesture.up();
      await tester.pumpAndSettle();
      await Future.delayed(const Duration(seconds: 1));

      // With float=false, item should pack back to top after drag ends
      final finalY = mainController.getNode('item-a')!.y;
      debugPrint('Final: item-a y=$finalY');

      expect(finalY, equals(0), reason: 'Item should pack back to y=0 (float=false)');
      
      mainController.dispose();
    });

    testWidgets('drag item DOWN in nested grid - should pack back to top', (tester) async {
      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: 8,
          float: false,
        ),
      );
      
      final subController = AutoGridController(
        options: const AutoGridOptions(
          column: 5,
          margin: 4,
          float: false,
        ),
      );

      // Main grid with nested container
      mainController.addWidget(id: 'nested-container', x: 0, y: 0, w: 6, h: 8, autoPosition: false);
      
      // Sub-grid items
      subController.addWidget(id: 's1', x: 0, y: 0, w: 2, h: 1, autoPosition: false);
      subController.addWidget(id: 's2', x: 3, y: 0, w: 2, h: 1, autoPosition: false);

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
                    options: const AutoGridOptions(
                      column: 12,
                      margin: 8,
                      minRow: 10,
                      float: false,
                    ),
                    children: mainController.nodes.map((node) {
                      if (node.id == 'nested-container') {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: Container(
                            key: const Key('nested-container'),
                            decoration: BoxDecoration(
                              color: Colors.yellow.shade100,
                              border: Border.all(color: Colors.orange, width: 2),
                            ),
                            child: ListenableBuilder(
                              listenable: subController,
                              builder: (context, _) {
                                return AutoGrid(
                                  id: 'sub',
                                  controller: subController,
                                  options: const AutoGridOptions(
                                    column: 5,
                                    margin: 4,
                                    float: false,
                                  ),
                                  background: AutoGridBackground(
                                    column: 5,
                                    margin: 4,
                                    lineColor: Colors.orange.shade200,
                                  ),
                                  children: subController.nodes.map((subNode) {
                                    return AutoGridItem.fromNode(
                                      node: subNode,
                                      child: Container(
                                        key: Key('sub-${subNode.id}'),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.shade300,
                                          border: Border.all(color: Colors.deepOrange, width: 2),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '${subNode.id}\ny=${subNode.y}',
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                        ),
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
                        child: Container(color: Colors.grey),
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
      await Future.delayed(const Duration(seconds: 1));

      // Verify initial positions
      expect(subController.getNode('s1')!.y, 0);
      expect(subController.float, isFalse);
      debugPrint('Initial: s1 y=${subController.getNode("s1")!.y}, float=${subController.float}');

      // Find s1 in nested grid and drag it DOWN
      final s1 = find.byKey(const Key('sub-s1'));
      expect(s1, findsOneWidget);
      
      final itemRect = tester.getRect(s1);
      debugPrint('s1 rect: $itemRect');

      final startPos = itemRect.center;
      final endPos = Offset(startPos.dx, startPos.dy + 150); // Drag down

      debugPrint('Dragging s1 from $startPos to $endPos');

      final gesture = await tester.startGesture(startPos);
      await tester.pump(const Duration(milliseconds: 100));
      
      // Drag slowly
      const steps = 15;
      for (var i = 1; i <= steps; i++) {
        final progress = i / steps;
        final currentPos = Offset.lerp(startPos, endPos, progress)!;
        await gesture.moveTo(currentPos);
        await tester.pump(const Duration(milliseconds: 50));
        
        if (i % 5 == 0) {
          debugPrint('Step $i: s1 y=${subController.getNode("s1")!.y}');
        }
      }

      await gesture.up();
      await tester.pumpAndSettle();
      await Future.delayed(const Duration(seconds: 1));

      // With float=false, item should pack back to top
      final finalY = subController.getNode('s1')!.y;
      debugPrint('Final: s1 y=$finalY');

      expect(finalY, equals(0), reason: 'Nested item should pack back to y=0 (float=false)');
      
      mainController.dispose();
      subController.dispose();
    });
  });
}
