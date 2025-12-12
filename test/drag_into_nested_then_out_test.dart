import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

/// Widget test: Drag nested-2 INTO nested-1, then drag it back out.
/// The collision algorithm doesn't trigger properly, causing overlap.
///
/// Bug reproduction:
/// 1. Drag nested-2 (blue) into nested-1 (green) - it becomes a child of sub1
/// 2. Drag it back out and move one column right
/// 3. EXPECTED: nested-1 and nested-2 don't overlap
/// 4. ACTUAL: nested-2 at (3,0) overlaps with nested-1 at (2,0)
void main() {
  group('Drag into nested then out - collision bug', () {
    testWidgets('dragging item out of nested grid causes overlap', (tester) async {
      const double mainMargin = 8;
      const double subMargin = 4;

      final mainController = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          margin: mainMargin,
          float: true,
        ),
      );

      mainController.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2, autoPosition: false);
      mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4, autoPosition: false);
      mainController.addWidget(id: 'nested-2', x: 7, y: 0, w: 5, h: 4, autoPosition: false);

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
                      margin: mainMargin,
                      minRow: 6,
                      float: true,
                    ),
                    acceptExternalDrag: true,
                    acceptWidgets: true,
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
                          key: const Key('nested-1-container'),
                          color: Colors.green.shade100,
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
                                          key: Key('${n.id}-item'),
                                          color: n.id == 'nested-2' 
                                              ? Colors.blue.shade100 
                                              : Colors.green.shade200,
                                          child: Center(child: Text(n.id)),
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
                          key: const Key('nested-2-container'),
                          color: Colors.blue.shade100,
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
                                          color: Colors.blue.shade200,
                                          child: Center(child: Text(n.id)),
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
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify initial state
      expect(mainController.getNode('nested-1')!.x, 2);
      expect(mainController.getNode('nested-2')!.x, 7);
      debugPrint('Initial: nested-1=(${mainController.getNode('nested-1')!.x}, ${mainController.getNode('nested-1')!.y}), nested-2=(${mainController.getNode('nested-2')!.x}, ${mainController.getNode('nested-2')!.y})');

      // Find nested-2 (blue container)
      final nested2Container = find.byKey(const Key('nested-2-container'));
      final nested2Rect = tester.getRect(nested2Container);
      
      // Find nested-1 (green container) 
      final nested1Container = find.byKey(const Key('nested-1-container'));
      final nested1Rect = tester.getRect(nested1Container);

      debugPrint('nested-2 rect: $nested2Rect');
      debugPrint('nested-1 rect: $nested1Rect');

      // ========== STEP 1: Drag nested-2 INTO nested-1 ==========
      debugPrint('\n=== STEP 1: Drag nested-2 INTO nested-1 ===');
      
      final startPos = Offset(nested2Rect.center.dx, nested2Rect.bottom - 20);
      final intoNestedTarget = nested1Rect.center;

      var gesture = await tester.startGesture(startPos);
      await tester.pump();

      // Quick drag into nested-1
      for (var i = 1; i <= 5; i++) {
        await gesture.moveTo(Offset.lerp(startPos, intoNestedTarget, i / 5)!);
        await tester.pump(const Duration(milliseconds: 20));
      }

      // Wait for dragPause (3 seconds)
      await tester.pump(const Duration(seconds: 4));

      await gesture.up();
      await tester.pumpAndSettle();

      // Verify nested-2 moved to sub1
      final nested2InSub1 = subController1.getNode('nested-2');
      expect(nested2InSub1, isNotNull, reason: 'nested-2 should have moved to sub1');
      
      // Verify nested-2 was properly removed from main grid
      final nested2InMain = mainController.getNode('nested-2');
      expect(nested2InMain, isNull, reason: 'nested-2 should be removed from main grid after transfer');

      // ========== STEP 2: Drag nested-2 OUT and one column right ==========

      // Find nested-2's item inside sub1 - it has the key 'nested-2-item'
      final nested2InSub1Item = find.byKey(const Key('nested-2-item'));
      expect(nested2InSub1Item, findsOneWidget, reason: 'nested-2 item should be inside sub1');
      final nested2InSub1Rect = tester.getRect(nested2InSub1Item);

      final mainGrid = find.byWidgetPredicate((w) => w is AutoGrid && w.id == 'main');
      final mainGridRect = tester.getRect(mainGrid);
      final cellWidth = mainGridRect.width / 12;

      // Start from center of nested-2 inside sub1
      final dragStart = nested2InSub1Rect.center;
      // Target: column 8 (one right of original x=7)
      final dragTarget = Offset(mainGridRect.left + cellWidth * 8.5, mainGridRect.top + 150);

      gesture = await tester.startGesture(dragStart);
      await tester.pump();

      // Single move
      await gesture.moveTo(dragTarget);
      await tester.pump();

      await gesture.up();
      await tester.pumpAndSettle();

      // ========== VERIFY: No overlap ==========
      // Check for overlaps
      final nodes = mainController.nodes.toList();
      bool hasOverlap = false;
      for (var i = 0; i < nodes.length; i++) {
        for (var j = i + 1; j < nodes.length; j++) {
          final a = nodes[i];
          final b = nodes[j];
          final aRight = a.x + a.w;
          final aBottom = a.y + a.h;
          final bRight = b.x + b.w;
          final bBottom = b.y + b.h;

          if (a.x < bRight && aRight > b.x && a.y < bBottom && aBottom > b.y) {
            hasOverlap = true;
          }
        }
      }

      expect(hasOverlap, false, reason: 'No nodes should overlap after drag operations');
    });
  });
}
