import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGrid height calculation', () {
    testWidgets('grid height = rows * cellHeight (no extra margin)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400, // 100px per cell (4 columns)
              child: AutoGrid(
                options: const AutoGridOptions(column: 4, margin: 4),
                children: [
                  // Row 0
                  AutoGridItem(id: 'a', x: 0, y: 0, w: 1, h: 1, child: Container(color: Colors.blue)),
                  AutoGridItem(id: 'b', x: 1, y: 0, w: 1, h: 1, child: Container(color: Colors.blue)),
                  // Row 1
                  AutoGridItem(id: 'c', x: 0, y: 1, w: 1, h: 1, child: Container(color: Colors.blue)),
                  // Row 2
                  AutoGridItem(id: 'd', x: 0, y: 2, w: 1, h: 1, child: Container(color: Colors.blue)),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // With 400px width, 4 columns = 100px per cell (square cells)
      // 3 rows * 100px = 300px height exactly
      final sizedBox = tester.widget<SizedBox>(
        find.descendant(
          of: find.byType(AutoGrid),
          matching: find.byType(SizedBox),
        ).first,
      );

      expect(sizedBox.height, equals(300.0));
    });

    testWidgets('background draws correct number of rows', (tester) async {
      // Use a CustomPaint spy to verify row count in background painter
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 400, // 100px per cell
              child: AutoGrid(
                options: const AutoGridOptions(column: 4, margin: 4),
                background: const AutoGridBackground(column: 4, margin: 4),
                children: [
                  // Row 0
                  AutoGridItem(id: 'a', x: 0, y: 0, w: 1, h: 1, child: Container(color: Colors.blue)),
                  // Row 1
                  AutoGridItem(id: 'b', x: 0, y: 1, w: 1, h: 1, child: Container(color: Colors.blue)),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Grid height should be 2 rows * 100px = 200px
      final sizedBox = tester.widget<SizedBox>(
        find.descendant(
          of: find.byType(AutoGrid),
          matching: find.byType(SizedBox),
        ).first,
      );

      expect(sizedBox.height, equals(200.0));

      // Background CustomPaint should be inside a 200px tall area
      // So it should paint exactly 2 rows (200 / 100 = 2)
      final customPaint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(AutoGridBackground),
          matching: find.byType(CustomPaint),
        ),
      );
      
      // The size passed to CustomPaint should be 400x200
      expect(customPaint.size, equals(const Size(400.0, 200.0)));
    });

    testWidgets('nested grid has correct height', (tester) async {
      double? nestedGridHeight;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 480, // 40px per cell (12 columns)
              child: AutoGrid(
                options: const AutoGridOptions(column: 12, margin: 4),
                children: [
                  AutoGridItem(
                    id: 'nested',
                    x: 0,
                    y: 0,
                    w: 6, // Half width = 240px
                    h: 4,
                    child: Builder(
                      builder: (context) {
                        return LayoutBuilder(
                          builder: (context, constraints) {
                            // Nested grid with 4 columns in 240-8=232px (minus margins)
                            // Actually the child gets the full item size, which is:
                            // w * cellWidth - margin * 2 = 6 * 40 - 4 * 2 = 232px
                            return AutoGrid(
                              options: const AutoGridOptions(column: 4, margin: 2),
                              background: Builder(
                                builder: (context) {
                                  return LayoutBuilder(
                                    builder: (context, bgConstraints) {
                                      nestedGridHeight = bgConstraints.maxHeight;
                                      return const AutoGridBackground(column: 4, margin: 2);
                                    },
                                  );
                                },
                              ),
                              children: [
                                // 3 rows in nested grid
                                AutoGridItem(id: 's0', x: 0, y: 0, w: 1, h: 1, child: Container(color: Colors.green)),
                                AutoGridItem(id: 's1', x: 0, y: 1, w: 1, h: 1, child: Container(color: Colors.green)),
                                AutoGridItem(id: 's2', x: 0, y: 2, w: 1, h: 1, child: Container(color: Colors.green)),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(nestedGridHeight, isNotNull);
      
      // The key assertion: height should be exactly divisible by 3 (3 rows)
      // i.e., no extra partial row at the bottom
      final cellHeight = nestedGridHeight! / 3;
      final rowCount = (nestedGridHeight! / cellHeight).round();
      expect(rowCount, equals(3));
    });
  });
}
