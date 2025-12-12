import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Float mode', () {
    test('setFloat(false) packs nodes to top', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, float: true),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
          AutoGridNode(id: 'b', x: 2, y: 5, w: 2, h: 1), // Gap above
        ],
      );

      expect(controller.float, isTrue);
      final bBefore = controller.nodes.firstWhere((n) => n.id == 'b');
      expect(bBefore.y, equals(5));

      controller.setFloat(false);

      expect(controller.float, isFalse);
      final bAfter = controller.nodes.firstWhere((n) => n.id == 'b');
      expect(bAfter.y, lessThan(5), reason: 'b should pack up when float disabled');
    });

    test('setFloat syncs with controller options', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 4, float: false),
      );

      expect(controller.options.float, isFalse);

      controller.setFloat(true);

      expect(controller.options.float, isTrue);
      expect(controller.float, isTrue);
    });
  });

  group('ColumnLayoutMode', () {
    group('list', () {
      test('places items sequentially without resizing', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'b', x: 4, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'c', x: 8, y: 0, w: 4, h: 1),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.list);

        expect(controller.column, equals(6));
        final nodes = controller.nodes;
        expect(nodes.length, equals(3));

        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');
        final c = nodes.firstWhere((n) => n.id == 'c');

        expect(a.w, equals(4));
        expect(b.w, equals(4));
        expect(c.w, equals(4));
      });

      test('clamps widths that exceed column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 1),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 1),
          ],
        );

        controller.setColumn(4, layout: ColumnLayoutMode.list);

        final nodes = controller.nodes;
        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, lessThanOrEqualTo(4));
        expect(b.w, lessThanOrEqualTo(4));
      });
    });

    group('compact', () {
      test('fills empty slots by reordering', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 3, h: 1),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 3, h: 1),
            AutoGridNode(id: 'c', x: 3, y: 1, w: 3, h: 1),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.compact);

        final nodes = controller.nodes;
        expect(nodes.length, equals(3));

        int totalHeight = 0;
        for (final n in nodes) {
          if (n.y + n.h > totalHeight) totalHeight = n.y + n.h;
        }
        expect(totalHeight, lessThanOrEqualTo(2));
      });

      test('clamps widths that exceed column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 8, h: 1),
          ],
        );

        controller.setColumn(4, layout: ColumnLayoutMode.compact);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        expect(a.w, lessThanOrEqualTo(4));
      });
    });

    group('moveScale', () {
      test('scales position and size proportionally', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 2),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 2),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.moveScale);

        final nodes = controller.nodes;
        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, equals(3));
        expect(b.w, equals(3));
        expect(a.x, equals(0));
        expect(b.x, equals(3));
      });

      test('scales up when increasing columns', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 6),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 3, h: 1),
            AutoGridNode(id: 'b', x: 3, y: 0, w: 3, h: 1),
          ],
        );

        controller.setColumn(12, layout: ColumnLayoutMode.moveScale);

        final nodes = controller.nodes;
        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, equals(6));
        expect(b.w, equals(6));
        expect(a.x, equals(0));
        expect(b.x, equals(6));
      });

      test('handles fractional scaling', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 2, y: 0, w: 5, h: 1),
          ],
        );

        controller.setColumn(8, layout: ColumnLayoutMode.moveScale);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        expect(a.x + a.w, lessThanOrEqualTo(8));
        expect(a.w, greaterThan(0));
      });
    });

    group('move', () {
      test('moves position proportionally but clamps width if needed', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 3, h: 2),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 3, h: 2),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.move);

        final nodes = controller.nodes;
        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, equals(3));
        expect(a.x, equals(0));
        expect(b.w, equals(3));
        expect(b.x, equals(3));
      });

      test('clamps width only if exceeds new column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 8, h: 1),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.move);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        expect(a.w, lessThanOrEqualTo(6));
      });

      test('does not scale width when reducing columns', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 1),
          ],
        );

        controller.setColumn(8, layout: ColumnLayoutMode.move);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        expect(a.w, equals(4));
      });
    });

    group('scale', () {
      test('scales size but keeps original position', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 2),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 2),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.scale);

        final nodes = controller.nodes;
        final a = nodes.firstWhere((n) => n.id == 'a');
        final b = nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, equals(3));
        expect(b.w, equals(3));
      });

      test('clamps position if it exceeds new column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 10, y: 0, w: 2, h: 1),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.scale);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        expect(a.x + a.w, lessThanOrEqualTo(6));
      });
    });

    group('none', () {
      test('preserves position and size when they fit', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 2),
            AutoGridNode(id: 'b', x: 4, y: 0, w: 2, h: 2),
          ],
        );

        final originalA = (controller.nodes.firstWhere((n) => n.id == 'a').x,
            controller.nodes.firstWhere((n) => n.id == 'a').w);
        final originalB = (controller.nodes.firstWhere((n) => n.id == 'b').x,
            controller.nodes.firstWhere((n) => n.id == 'b').w);

        controller.setColumn(8, layout: ColumnLayoutMode.none);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        final b = controller.nodes.firstWhere((n) => n.id == 'b');

        expect(a.x, equals(originalA.$1));
        expect(a.w, equals(originalA.$2));
        expect(b.x, equals(originalB.$1));
        expect(b.w, equals(originalB.$2));
      });

      test('clamps only items that exceed new column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'b', x: 8, y: 0, w: 4, h: 1),
          ],
        );

        controller.setColumn(6, layout: ColumnLayoutMode.none);

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        final b = controller.nodes.firstWhere((n) => n.id == 'b');

        expect(a.x, equals(0));
        expect(a.w, equals(4));
        expect(b.x + b.w, lessThanOrEqualTo(6));
      });
    });

    group('single column transitions', () {
      test('all items go to x=0 and w=1 when reducing to 1 column', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'b', x: 4, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'c', x: 8, y: 0, w: 4, h: 1),
          ],
        );

        controller.setColumn(1, layout: ColumnLayoutMode.moveScale);

        for (final node in controller.nodes) {
          expect(node.x, equals(0));
          expect(node.w, equals(1));
        }
      });

      test('items stack vertically in single column', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 2),
            AutoGridNode(id: 'b', x: 4, y: 0, w: 4, h: 2),
          ],
        );

        controller.setColumn(1, layout: ColumnLayoutMode.moveScale);

        final nodes = controller.nodes;
        final yPositions = nodes.map((n) => n.y).toSet();
        expect(yPositions.length, equals(2));
      });
    });

    group('reLayout', () {
      test('reLayout applies layout mode without changing column count', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 4, h: 1),
            AutoGridNode(id: 'b', x: 4, y: 2, w: 4, h: 1),
            AutoGridNode(id: 'c', x: 8, y: 4, w: 4, h: 1),
          ],
        );

        expect(controller.column, equals(12));

        controller.reLayout(layout: ColumnLayoutMode.compact);

        expect(controller.column, equals(12));
        final nodes = controller.nodes;
        for (final node in nodes) {
          expect(node.w, equals(4));
        }
      });

      test('reLayout with list mode stacks items', () {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 6),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 5, w: 2, h: 1),
            AutoGridNode(id: 'b', x: 2, y: 3, w: 2, h: 1),
            AutoGridNode(id: 'c', x: 4, y: 1, w: 2, h: 1),
          ],
        );

        controller.reLayout(layout: ColumnLayoutMode.list);

        final totalRows = controller.nodes.fold<int>(
            0, (max, n) => n.y + n.h > max ? n.y + n.h : max);
        expect(totalRows, lessThanOrEqualTo(3));
      });
    });

    group('widget tests', () {
      testWidgets('moveScale layout mode applies correctly in widget',
          (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, cellHeight: 50),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 1),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 1),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 1200,
                height: 400,
                child: AutoGrid(
                  controller: controller,
                  options: const AutoGridOptions(column: 12, cellHeight: 50),
                  children: controller.nodes
                      .map((n) => AutoGridItem.fromNode(
                          node: n, child: Container(color: Colors.blue)))
                      .toList(),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        controller.setColumn(6, layout: ColumnLayoutMode.moveScale);
        await tester.pumpAndSettle();

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        final b = controller.nodes.firstWhere((n) => n.id == 'b');

        expect(a.w, equals(3));
        expect(b.w, equals(3));
        expect(a.x, equals(0));
        expect(b.x, equals(3));
      });

      testWidgets('list layout mode stacks items sequentially', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, cellHeight: 50),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 1),
            AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 1),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 1200,
                height: 400,
                child: AutoGrid(
                  controller: controller,
                  options: const AutoGridOptions(column: 12, cellHeight: 50),
                  children: controller.nodes
                      .map((n) => AutoGridItem.fromNode(
                          node: n, child: Container(color: Colors.blue)))
                      .toList(),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        controller.setColumn(4, layout: ColumnLayoutMode.list);
        await tester.pumpAndSettle();

        final nodes = controller.nodes;
        for (final node in nodes) {
          expect(node.w, lessThanOrEqualTo(4));
        }
      });

      testWidgets('none layout mode preserves items that fit', (tester) async {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, cellHeight: 50),
          initialNodes: [
            AutoGridNode(id: 'a', x: 0, y: 0, w: 3, h: 1),
            AutoGridNode(id: 'b', x: 3, y: 0, w: 3, h: 1),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 1200,
                height: 400,
                child: AutoGrid(
                  controller: controller,
                  options: const AutoGridOptions(column: 12, cellHeight: 50),
                  children: controller.nodes
                      .map((n) => AutoGridItem.fromNode(
                          node: n, child: Container(color: Colors.blue)))
                      .toList(),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        controller.setColumn(8, layout: ColumnLayoutMode.none);
        await tester.pumpAndSettle();

        final a = controller.nodes.firstWhere((n) => n.id == 'a');
        final b = controller.nodes.firstWhere((n) => n.id == 'b');

        expect(a.x, equals(0));
        expect(a.w, equals(3));
        expect(b.x, equals(3));
        expect(b.w, equals(3));
      });
    });
  });
}
