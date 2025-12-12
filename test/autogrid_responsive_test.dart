import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGridResponsive', () {
    testWidgets('calculates correct column count from available width', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1),
        ],
      );

      // 500px width / 100px cellWidth = 5 columns
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 500,
              height: 400,
              child: AutoGridResponsive(
                controller: controller,
                cellWidth: 100,
                maxColumn: 12,
                children: controller.nodes.map((n) => 
                  AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                ).toList(),
              ),
            ),
          ),
        ),
      );
      
      // Let the async column update happen
      await tester.pumpAndSettle();
      
      expect(controller.column, equals(5));
    });

    testWidgets('grid width equals columns * cellWidth', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      const cellWidth = 100.0;
      
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 550, // Should fit 5 columns
              height: 400,
              child: AutoGridResponsive(
                controller: controller,
                cellWidth: cellWidth,
                maxColumn: 12,
                children: controller.nodes.map((n) => 
                  AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                ).toList(),
              ),
            ),
          ),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Find the SizedBox that wraps the AutoGrid (inside Center)
      final sizedBoxFinder = find.descendant(
        of: find.byType(Center),
        matching: find.byType(SizedBox),
      );
      
      final sizedBox = tester.widget<SizedBox>(sizedBoxFinder.first);
      expect(sizedBox.width, equals(5 * cellWidth)); // 5 columns * 100px = 500px
    });

    testWidgets('grid is centered within available space', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 550, // 550px available, 500px used (5 cols * 100px), 50px extra
              height: 400,
              child: AutoGridResponsive(
                controller: controller,
                cellWidth: 100,
                maxColumn: 12,
                children: controller.nodes.map((n) => 
                  AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                ).toList(),
              ),
            ),
          ),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // AutoGridResponsive should contain at least one Center widget
      expect(find.descendant(
        of: find.byType(AutoGridResponsive),
        matching: find.byType(Center),
      ), findsWidgets);
    });

    testWidgets('columns adjust when width changes', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      final widthNotifier = ValueNotifier<double>(500);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<double>(
              valueListenable: widthNotifier,
              builder: (context, width, _) {
                return SizedBox(
                  width: width,
                  height: 400,
                  child: AutoGridResponsive(
                    controller: controller,
                    cellWidth: 100,
                    maxColumn: 12,
                    children: controller.nodes.map((n) => 
                      AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                    ).toList(),
                  ),
                );
              },
            ),
          ),
        ),
      );
      
      await tester.pumpAndSettle();
      expect(controller.column, equals(5));
      
      // Increase width to fit more columns
      widthNotifier.value = 800;
      await tester.pumpAndSettle();
      expect(controller.column, equals(8));
      
      // Decrease width
      widthNotifier.value = 300;
      await tester.pumpAndSettle();
      expect(controller.column, equals(3));
    });
  });

  group('AutoGridResponsive column calculation', () {
    test('floor(availableWidth / cellWidth) gives column count', () {
      // This is the core calculation
      expect((500 / 100).floor(), equals(5));
      expect((550 / 100).floor(), equals(5));
      expect((599 / 100).floor(), equals(5));
      expect((600 / 100).floor(), equals(6));
      expect((1200 / 100).floor(), equals(12));
    });
  });

  group('AutoGridResponsive background', () {
    testWidgets('background uses correct column count', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 500, // 5 columns at 100px each
              height: 400,
              child: AutoGridResponsive(
                controller: controller,
                cellWidth: 100,
                maxColumn: 12,
                showBackground: true,
                children: controller.nodes.map((n) => 
                  AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                ).toList(),
              ),
            ),
          ),
        ),
      );
      
      await tester.pumpAndSettle();
      
      // Find AutoGridBackground and verify column count
      final backgroundFinder = find.byType(AutoGridBackground);
      expect(backgroundFinder, findsOneWidget);
      
      final background = tester.widget<AutoGridBackground>(backgroundFinder);
      expect(background.column, equals(5)); // Should match calculated columns
    });

    testWidgets('background column updates when width changes', (tester) async {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
        initialNodes: [
          AutoGridNode(id: 'a', x: 0, y: 0, w: 1, h: 1),
        ],
      );

      final widthNotifier = ValueNotifier<double>(500);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<double>(
              valueListenable: widthNotifier,
              builder: (context, width, _) {
                return SizedBox(
                  width: width,
                  height: 400,
                  child: AutoGridResponsive(
                    controller: controller,
                    cellWidth: 100,
                    maxColumn: 12,
                    showBackground: true,
                    children: controller.nodes.map((n) => 
                      AutoGridItem.fromNode(node: n, child: Container(color: Colors.blue))
                    ).toList(),
                  ),
                );
              },
            ),
          ),
        ),
      );
      
      await tester.pumpAndSettle();
      
      var background = tester.widget<AutoGridBackground>(find.byType(AutoGridBackground));
      expect(background.column, equals(5));
      
      // Change width
      widthNotifier.value = 800;
      await tester.pumpAndSettle();
      
      background = tester.widget<AutoGridBackground>(find.byType(AutoGridBackground));
      expect(background.column, equals(8)); // 800 / 100 = 8 columns
    });
  });
}
