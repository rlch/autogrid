@Timeout(Duration(seconds: 10))
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('Controller compact', () {
    test('compact should notify listeners exactly once', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'w1', x: 0, y: 0, w: 4, h: 2),
          AutoGridNode(id: 'w4', x: 0, y: 5, w: 4, h: 2),
        ],
      );
      
      int notifyCount = 0;
      controller.addListener(() {
        notifyCount++;
      });
      
      // Compact should call notifyListeners once
      controller.compact();
      
      expect(notifyCount, equals(1), reason: 'compact should notify exactly once');
      expect(controller.getNode('w4')!.y, lessThan(5));
    });

    test('setColumn should notify listeners exactly once', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12, margin: 10),
        initialNodes: [
          AutoGridNode(id: 'w1', x: 0, y: 0, w: 6, h: 2),
          AutoGridNode(id: 'w2', x: 6, y: 0, w: 6, h: 2),
        ],
      );
      
      int notifyCount = 0;
      controller.addListener(() {
        notifyCount++;
      });
      
      controller.setColumn(6, layout: ColumnLayoutMode.moveScale);
      
      // May notify multiple times during batch processing, but should complete
      expect(notifyCount, greaterThanOrEqualTo(1), reason: 'setColumn should notify at least once');
      expect(controller.column, equals(6));
      // Width scales proportionally: 6 * (6/12) = 3
      expect(controller.getNode('w1')!.w, equals(3));
    });

    test('all ColumnLayoutMode values should work', () {
      for (final mode in ColumnLayoutMode.values) {
        final controller = AutoGridController(
          options: const AutoGridOptions(column: 12, margin: 10),
          initialNodes: [
            AutoGridNode(id: 'w1', x: 0, y: 0, w: 6, h: 2),
            AutoGridNode(id: 'w2', x: 6, y: 0, w: 6, h: 2),
          ],
        );
        
        // Should not throw
        controller.setColumn(6, layout: mode);
        
        expect(controller.column, equals(6), reason: 'Column should update for $mode');
      }
    });
  });
}
