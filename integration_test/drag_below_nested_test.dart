import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:autogrid/autogrid.dart';

/// Integration test to visually verify dragging regular item below nested grids.
/// 
/// Run with: flutter test integration_test/drag_below_nested_test.dart -d macos
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('drag regular item below nested grids - visual test', (tester) async {
    const double mainMargin = 8;
    const double subMargin = 4;

    final mainController = AutoGridController(
      options: const AutoGridOptions(
        column: 12,
        margin: mainMargin,
        float: true,
      ),
    );

    // Layout: nested grids at rows 0-3, regular at row 4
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

    // Track mouse position for visual indicator
    final mousePosition = ValueNotifier<Offset?>(null);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              SizedBox(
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
                        margin: mainMargin,
                        minRow: 6,
                        float: true,
                      ),
                      children: mainController.nodes.map((node) {
                        Widget child;
                        if (node.id == 'regular') {
                          child = Container(
                            key: const Key('regular-item'),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              border: Border.all(color: Colors.orange.shade400, width: 2),
                            ),
                            child: const Center(child: Text('Regular', style: TextStyle(fontWeight: FontWeight.bold))),
                          );
                        } else if (node.id == 'nested-1') {
                          child = Container(
                            decoration: BoxDecoration(
                              color: Colors.green.shade100,
                              border: Border.all(color: Colors.green.shade400, width: 2),
                            ),
                            child: Stack(
                              children: [
                                const Positioned(top: 4, left: 4, child: Text('nested-1 (green)', style: TextStyle(fontSize: 10))),
                                ListenableBuilder(
                                  listenable: subController1,
                                  builder: (context, _) {
                                    return AutoGrid(
                                      id: 'sub1',
                                      controller: subController1,
                                      options: const AutoGridOptions(margin: subMargin, column: 5),
                                      children: subController1.nodes.map((n) {
                                        return AutoGridItem.fromNode(
                                          node: n,
                                          child: Container(color: Colors.green.shade300),
                                        );
                                      }).toList(),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        } else if (node.id == 'nested-2') {
                          child = Container(
                            decoration: BoxDecoration(
                              color: Colors.blue.shade100,
                              border: Border.all(color: Colors.blue.shade400, width: 2),
                            ),
                            child: Stack(
                              children: [
                                const Positioned(top: 4, left: 4, child: Text('nested-2 (blue)', style: TextStyle(fontSize: 10))),
                                ListenableBuilder(
                                  listenable: subController2,
                                  builder: (context, _) {
                                    return AutoGrid(
                                      id: 'sub2',
                                      controller: subController2,
                                      options: const AutoGridOptions(margin: subMargin, column: 5),
                                      children: subController2.nodes.map((n) {
                                        return AutoGridItem.fromNode(
                                          node: n,
                                          child: Container(color: Colors.blue.shade300),
                                        );
                                      }).toList(),
                                    );
                                  },
                                ),
                              ],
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
              // Mouse cursor indicator
              ValueListenableBuilder<Offset?>(
                valueListenable: mousePosition,
                builder: (context, pos, _) {
                  if (pos == null) return const SizedBox.shrink();
                  return Positioned(
                    left: pos.dx - 15,
                    top: pos.dy - 15,
                    child: IgnorePointer(
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red.withOpacity(0.5),
                          border: Border.all(color: Colors.red, width: 3),
                        ),
                      ),
                    ),
                  );
                },
              ),
              // Position display
              ValueListenableBuilder<Offset?>(
                valueListenable: mousePosition,
                builder: (context, pos, _) {
                  return Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      color: Colors.black87,
                      child: Text(
                        'Mouse: ${pos?.dx.toInt() ?? "-"}, ${pos?.dy.toInt() ?? "-"}\n'
                        'regular y: ${mainController.getNode("regular")?.y}\n'
                        'nested-1 y: ${mainController.getNode("nested-1")?.y}\n'
                        'nested-2 y: ${mainController.getNode("nested-2")?.y}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await Future.delayed(const Duration(seconds: 1));

    // Find regular item
    final regularItem = find.byKey(const Key('regular-item'));
    final regularRect = tester.getRect(regularItem);

    debugPrint('Regular item rect: $regularRect');
    debugPrint('Regular top: ${regularRect.top}, bottom: ${regularRect.bottom}');

    // ========== TEST WITH MOUSE AT BOTTOM OF REGULAR WIDGET ==========
    debugPrint('\n=== Starting drag with mouse at BOTTOM of regular widget ===');
    
    // Start from bottom of regular widget
    final startPos = Offset(regularRect.center.dx, regularRect.bottom - 5);
    
    final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
    final mainGridBox = tester.getRect(mainGrid);
    final cellWidth = mainGridBox.width / 12;

    // Target: drag to right edge
    final target = Offset(mainGridBox.left + cellWidth * 10, startPos.dy);

    debugPrint('Start: $startPos');
    debugPrint('Target: $target');

    // Update mouse indicator and start drag
    mousePosition.value = startPos;
    await tester.pump();
    await Future.delayed(const Duration(milliseconds: 500));

    final gesture = await tester.startGesture(startPos);
    await tester.pump();
    await Future.delayed(const Duration(milliseconds: 300));

    // Drag slowly so we can see it
    const steps = 30;
    for (var i = 1; i <= steps; i++) {
      final progress = i / steps;
      final currentPos = Offset.lerp(startPos, target, progress)!;
      
      await gesture.moveTo(currentPos);
      mousePosition.value = currentPos;
      await tester.pump();
      await Future.delayed(const Duration(milliseconds: 100)); // Slow!
      
      // Log positions during drag
      if (i % 5 == 0) {
        debugPrint('Step $i: nested-1 y=${mainController.getNode("nested-1")?.y}, nested-2 y=${mainController.getNode("nested-2")?.y}');
      }
    }

    await gesture.up();
    mousePosition.value = null;
    await tester.pumpAndSettle();
    await Future.delayed(const Duration(seconds: 1));

    // Final check
    final nested1Y = mainController.getNode('nested-1')!.y;
    final nested2Y = mainController.getNode('nested-2')!.y;
    final regularY = mainController.getNode('regular')!.y;

    debugPrint('\n=== FINAL POSITIONS ===');
    debugPrint('nested-1 y: $nested1Y (expected: 0)');
    debugPrint('nested-2 y: $nested2Y (expected: 0)');
    debugPrint('regular y: $regularY (expected: 4)');

    expect(nested1Y, 0, reason: 'nested-1 should stay at y=0');
    expect(nested2Y, 0, reason: 'nested-2 should stay at y=0');
  });
}
