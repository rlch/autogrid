import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('Grab offset bug', () {
    testWidgets('widget-4 placeholder stays in place when grabbed from top-left corner', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          cellHeight: 80,
          margin: 8,
        ),
      );

      controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-2', x: 4, y: 0, w: 4, h: 3);
      controller.addWidget(id: 'widget-3', x: 8, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-4', x: 0, y: 2, w: 4, h: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 960,
              height: 600,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 80,
                  margin: 8,
                ),
                children: [
                  for (final node in controller.nodes)
                    AutoGridItem.fromNode(
                      node: node,
                      child: Container(
                        color: Colors.blue,
                        child: Center(child: Text(node.id)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Grab widget-4 from its TOP-LEFT corner (not center)
      // widget-4 at (0, 2): left=8, top=168
      final topLeftCorner = const Offset(20, 180); // Just inside top-left

      final gesture = await tester.startGesture(topLeftCorner);
      await tester.pump();
      await gesture.moveBy(const Offset(1, 1));
      await tester.pump();

      final node = controller.getNode('widget-4')!;
      print('Grabbed from top-left: x=${node.x}, y=${node.y}');
      
      expect(node.x, 0, reason: 'x should be 0');
      expect(node.y, 2, reason: 'y should be 2');

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('widget-4 placeholder stays in place when grabbed from bottom-right corner', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          cellHeight: 80,
          margin: 8,
        ),
      );

      controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-2', x: 4, y: 0, w: 4, h: 3);
      controller.addWidget(id: 'widget-3', x: 8, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-4', x: 0, y: 2, w: 4, h: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 960,
              height: 600,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 80,
                  margin: 8,
                ),
                children: [
                  for (final node in controller.nodes)
                    AutoGridItem.fromNode(
                      node: node,
                      child: Container(
                        color: Colors.blue,
                        child: Center(child: Text(node.id)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Grab widget-4 from its BOTTOM-RIGHT corner
      // widget-4 at (0, 2) size 4x2: right=312, bottom=312
      final bottomRightCorner = const Offset(300, 300); // Just inside bottom-right

      final gesture = await tester.startGesture(bottomRightCorner);
      await tester.pump();
      await gesture.moveBy(const Offset(1, 1));
      await tester.pump();

      final node = controller.getNode('widget-4')!;
      print('Grabbed from bottom-right: x=${node.x}, y=${node.y}');
      
      expect(node.x, 0, reason: 'x should be 0');
      expect(node.y, 2, reason: 'y should be 2');

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('widget-4 placeholder should stay at same position when picked up', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          cellHeight: 80,
          margin: 8,
        ),
      );

      // Setup like BasicDemo
      controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-2', x: 4, y: 0, w: 4, h: 3);
      controller.addWidget(id: 'widget-3', x: 8, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-4', x: 0, y: 2, w: 4, h: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 960, // 12 columns * 80px
              height: 600,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 80,
                  margin: 8,
                ),
                children: [
                  for (final node in controller.nodes)
                    AutoGridItem.fromNode(
                      node: node,
                      child: Container(
                        color: Colors.blue,
                        child: Center(child: Text(node.id)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify widget-4 initial position
      final widget4Node = controller.getNode('widget-4')!;
      expect(widget4Node.x, 0);
      expect(widget4Node.y, 2);
      expect(widget4Node.w, 4);
      expect(widget4Node.h, 2);

      // Find widget-4's center position
      // cell = 80px, margin = 8px
      // widget-4 at (0, 2) with size 4x2
      // left = 0 * 80 + 8 = 8
      // top = 2 * 80 + 8 = 168
      // width = 4 * 80 - 16 = 304
      // height = 2 * 80 - 16 = 144
      // center = (8 + 152, 168 + 72) = (160, 240)
      final widget4Center = const Offset(160, 240);

      // Start drag from center of widget-4
      final gesture = await tester.startGesture(widget4Center);
      await tester.pump();

      // Move just a tiny bit to trigger first drag update
      await gesture.moveBy(const Offset(1, 1));
      await tester.pump();

      // Check that the node position hasn't changed yet (still at original position)
      final nodeAfterDragStart = controller.getNode('widget-4')!;
      print('After drag start: x=${nodeAfterDragStart.x}, y=${nodeAfterDragStart.y}');
      
      expect(nodeAfterDragStart.x, 0, reason: 'x should still be 0');
      expect(nodeAfterDragStart.y, 2, reason: 'y should still be 2 (not shifted down)');

      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('widget-2 placeholder should stay at same position when picked up', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(
          column: 12,
          cellHeight: 80,
          margin: 8,
        ),
      );

      // Setup like BasicDemo
      controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-2', x: 4, y: 0, w: 4, h: 3);
      controller.addWidget(id: 'widget-3', x: 8, y: 0, w: 4, h: 2);
      controller.addWidget(id: 'widget-4', x: 0, y: 2, w: 4, h: 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 960,
              height: 600,
              child: AutoGrid(
                controller: controller,
                options: const AutoGridOptions(
                  column: 12,
                  cellHeight: 80,
                  margin: 8,
                ),
                children: [
                  for (final node in controller.nodes)
                    AutoGridItem.fromNode(
                      node: node,
                      child: Container(
                        color: Colors.blue,
                        child: Center(child: Text(node.id)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify widget-2 initial position
      final widget2Node = controller.getNode('widget-2')!;
      expect(widget2Node.x, 4);
      expect(widget2Node.y, 0);
      expect(widget2Node.w, 4);
      expect(widget2Node.h, 3);

      // Find widget-2's center position
      // left = 4 * 80 + 8 = 328
      // top = 0 * 80 + 8 = 8
      // width = 4 * 80 - 16 = 304
      // height = 3 * 80 - 16 = 224
      // center = (328 + 152, 8 + 112) = (480, 120)
      final widget2Center = const Offset(480, 120);

      // Start drag from center of widget-2
      final gesture = await tester.startGesture(widget2Center);
      await tester.pump();

      // Move just a tiny bit to trigger first drag update
      await gesture.moveBy(const Offset(1, 1));
      await tester.pump();

      // Check that the node position hasn't changed
      final nodeAfterDragStart = controller.getNode('widget-2')!;
      print('After drag start: x=${nodeAfterDragStart.x}, y=${nodeAfterDragStart.y}');
      
      expect(nodeAfterDragStart.x, 4, reason: 'x should still be 4');
      expect(nodeAfterDragStart.y, 0, reason: 'y should still be 0 (not shifted)');

      await gesture.up();
      await tester.pumpAndSettle();
    });
  });
}
