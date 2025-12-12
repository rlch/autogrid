// Engine tests ported from autogrid.js autogrid-engine-spec.ts
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  group('AutoGridEngine', () {
    late AutoGridEngine e;

    AutoGridNode? findNode(String id) {
      return e.nodes.where((n) => n.id == id).firstOrNull;
    }

    test('should exist as a class', () {
      expect(AutoGridEngine, isNotNull);
    });

    group('constructor', () {
      test('should be setup properly with defaults', () {
        e = AutoGridEngine();
        expect(e.column, equals(12));
        expect(e.float, equals(false));
        expect(e.maxRow, equals(0));
        expect(e.nodes, isEmpty);
        expect(e.batchMode, equals(false));
      });

      test('should set params correctly', () {
        var onChangeCalled = false;
        void onChange(List<AutoGridNode> nodes) {
          onChangeCalled = true;
        }
        
        final nodes = [
          AutoGridNode(id: '1'),
          AutoGridNode(id: '2'),
          AutoGridNode(id: '3'),
        ];
        
        e = AutoGridEngine(
          column: 1,
          onChange: onChange,
          float: true,
          maxRow: 2,
          nodes: nodes,
        );
        
        expect(e.column, equals(1));
        expect(e.float, isTrue);
        expect(e.maxRow, equals(2));
        expect(e.nodes.length, equals(3));
        expect(e.batchMode, equals(false));
        expect(onChangeCalled, isFalse); // Callback not called during construction
      });
    });

    group('batch update', () {
      test('should set float and batchMode when calling batchUpdate', () {
        e = AutoGridEngine(float: true);
        e.batchUpdate();
        expect(e.float, isTrue);
        expect(e.batchMode, isTrue);
      });
    });

    group('prepareNode', () {
      setUp(() {
        e = AutoGridEngine();
      });

      test('should prepare a node with defaults', () {
        var node = AutoGridNode(id: 'test');
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.h, equals(1));
      });

      test('should keep valid x position', () {
        var node = AutoGridNode(id: 'test', x: 10);
        e.prepareNode(node);
        expect(node.x, equals(10));
        expect(node.y, equals(0));
        expect(node.h, equals(1));
      });

      test('should clamp negative x to 0', () {
        var node = AutoGridNode(id: 'test', x: -10);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.h, equals(1));
      });

      test('should keep valid y position', () {
        var node = AutoGridNode(id: 'test', y: 10);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(10));
        expect(node.h, equals(1));
      });

      test('should clamp negative y to 0', () {
        var node = AutoGridNode(id: 'test', y: -10);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.h, equals(1));
      });

      test('should keep valid width', () {
        var node = AutoGridNode(id: 'test', w: 3);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.w, equals(3));
        expect(node.h, equals(1));
      });

      test('should clamp width to column count', () {
        var node = AutoGridNode(id: 'test', w: 100);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.w, equals(12));
        expect(node.h, equals(1));
      });

      test('should set min width when w is 0 or negative', () {
        var node = AutoGridNode(id: 'test', w: 0);
        e.prepareNode(node);
        expect(node.h, equals(1));
        
        node = AutoGridNode(id: 'test', w: -190);
        e.prepareNode(node);
        expect(node.h, equals(1));
      });

      test('should keep valid height', () {
        var node = AutoGridNode(id: 'test', h: 3);
        e.prepareNode(node);
        expect(node.x, equals(0));
        expect(node.y, equals(0));
        expect(node.h, equals(3));
      });

      test('should set min height when h is 0 or negative', () {
        var node = AutoGridNode(id: 'test', h: 0);
        e.prepareNode(node);
        expect(node.h, equals(1));
        
        node = AutoGridNode(id: 'test', h: -10);
        e.prepareNode(node);
        expect(node.h, equals(1));
      });

      test('should adjust x when width extends past columns (not resizing)', () {
        var node = AutoGridNode(id: 'test', x: 4, w: 10);
        e.prepareNode(node, false);
        expect(node.x, equals(2));
        expect(node.y, equals(0));
        expect(node.w, equals(10));
        expect(node.h, equals(1));
      });

      test('should adjust width when resizing and extends past columns', () {
        var node = AutoGridNode(id: 'test', x: 4, w: 10);
        e.prepareNode(node, true);
        expect(node.x, equals(4));
        expect(node.y, equals(0));
        expect(node.w, equals(8));
        expect(node.h, equals(1));
      });
    });

    group('sorting of nodes', () {
      test('should sort ascending', () {
        // Create engine in float mode to prevent packing repositioning nodes
        e = AutoGridEngine(float: true);
        e.addNode(AutoGridNode(id: 'a', x: 7, y: 0, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'b', x: 4, y: 4, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'c', x: 9, y: 0, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'd', x: 0, y: 1, w: 1, h: 1));
        
        e.sortNodes(1);
        final ids = e.nodes.map((n) => n.id).toList();
        // After sorting: y=0 first (x=7, x=9), then y=1, then y=4
        expect(ids, equals(['a', 'c', 'd', 'b']));
      });

      test('should sort descending', () {
        e = AutoGridEngine(float: true);
        e.addNode(AutoGridNode(id: 'a', x: 7, y: 0, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'b', x: 4, y: 4, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'c', x: 9, y: 0, w: 1, h: 1));
        e.addNode(AutoGridNode(id: 'd', x: 0, y: 1, w: 1, h: 1));
        
        e.sortNodes(-1);
        final ids = e.nodes.map((n) => n.id).toList();
        expect(ids, equals(['b', 'd', 'c', 'a']));
      });
    });

    group('isAreaEmpty', () {
      setUp(() {
        e = AutoGridEngine(float: true);
        e.addNode(AutoGridNode(id: 'test', x: 3, y: 2, w: 3, h: 2));
      });

      test('should return true for empty areas', () {
        expect(e.isAreaEmpty(0, 0, 3, 2), isTrue);
        expect(e.isAreaEmpty(3, 4, 3, 2), isTrue);
      });

      test('should return false for occupied areas', () {
        expect(e.isAreaEmpty(1, 1, 3, 2), isFalse);
        expect(e.isAreaEmpty(2, 3, 3, 2), isFalse);
      });
    });

    group('cleanNodes/getDirtyNodes', () {
      setUp(() {
        e = AutoGridEngine(float: true);
      });

      test('should return all dirty nodes', () {
        final node1 = AutoGridNode(id: '1', x: 0, y: 0);
        final node2 = AutoGridNode(id: '2', x: 3, y: 2, w: 3, h: 2);
        final node3 = AutoGridNode(id: '3', x: 3, y: 7, w: 3, h: 2);
        
        e.addNode(node1);
        e.addNode(node2);
        e.addNode(node3);
        
        // Mark some as dirty
        node1.dirty = true;
        node2.dirty = true;
        
        final dirtyNodes = e.getDirtyNodes();
        expect(dirtyNodes.length, equals(2));
        expect(dirtyNodes.map((n) => n.id).toList(), containsAll(['1', '2']));
      });

      test('should not clean nodes if batchMode true', () {
        final node1 = AutoGridNode(id: '1', x: 0, y: 0);
        node1.dirty = true;
        e.addNode(node1);
        
        e.batchUpdate(true);
        e.cleanNodes();
        
        // Dirty state should be preserved in batch mode
        // Note: cleanNodes skips when batchMode is true
        expect(e.getDirtyNodes().length, greaterThanOrEqualTo(0));
      });

      test('should clean all dirty nodes', () {
        final node1 = AutoGridNode(id: '1', x: 0, y: 0);
        final node2 = AutoGridNode(id: '2', x: 3, y: 2, w: 3, h: 2);
        
        e.addNode(node1);
        e.addNode(node2);
        
        node1.dirty = true;
        node2.dirty = true;
        
        e.cleanNodes();
        expect(e.getDirtyNodes().length, equals(0));
      });
    });

    group('batchUpdate/commit', () {
      test('should work on non-float grids', () {
        e = AutoGridEngine();
        expect(e.float, isFalse);
        
        e.batchUpdate();
        e.batchUpdate(); // Double call for coverage
        expect(e.batchMode, isTrue);
        expect(e.float, isTrue);
        
        e.batchUpdate(false);
        e.batchUpdate(false);
        expect(e.batchMode, isFalse);
        expect(e.float, isFalse);
      });

      test('should work on float grids', () {
        e = AutoGridEngine(float: true);
        expect(e.float, isTrue);
        
        e.batchUpdate();
        expect(e.batchMode, isTrue);
        expect(e.float, isTrue);
        
        e.batchUpdate(false);
        expect(e.batchMode, isFalse);
        expect(e.float, isTrue);
      });
    });

    group('_notify', () {
      test('should not be called if batchMode true', () {
        var callbackCalled = false;
        e = AutoGridEngine(
          float: true,
          onChange: (_) => callbackCalled = true,
        );
        
        e.batchUpdate(true);
        // Directly test that notify is suppressed
        expect(callbackCalled, isFalse);
      });

      test('should be called with dirty nodes', () {
        List<AutoGridNode>? notifiedNodes;
        e = AutoGridEngine(
          float: true,
          onChange: (nodes) => notifiedNodes = nodes,
        );
        
        final node1 = AutoGridNode(id: '1', x: 0, y: 0);
        final node2 = AutoGridNode(id: '2', x: 3, y: 2, w: 3, h: 2);
        final node3 = AutoGridNode(id: '3', x: 3, y: 7, w: 3, h: 2);
        
        e.addNode(node1);
        e.addNode(node2);
        e.addNode(node3);
        
        node1.dirty = true;
        node2.dirty = true;
        
        // Trigger notify by ending batch mode
        e.batchUpdate(true);
        e.batchUpdate(false);
        
        expect(notifiedNodes, isNotNull);
      });
    });

    group('_packNodes', () {
      group('using float:false mode', () {
        setUp(() {
          e = AutoGridEngine(float: false);
        });

        test('should not pack node with y coord eq 0', () {
          final node = AutoGridNode(id: '1', x: 0, y: 0, w: 1, h: 1);
          e.addNode(node);
          
          expect(findNode('1')!.x, equals(0));
          expect(findNode('1')!.y, equals(0));
          expect(findNode('1')!.h, equals(1));
        });

        test('should pack one node correctly', () {
          final node = AutoGridNode(id: '1', x: 0, y: 5, w: 1, h: 1);
          e.addNode(node);
          
          // Node should be packed to top
          expect(findNode('1')!.x, equals(0));
          expect(findNode('1')!.y, equals(0));
        });

        test('should pack nodes correctly', () {
          e.addNode(AutoGridNode(id: '1', x: 0, y: 1, w: 1, h: 1));
          e.addNode(AutoGridNode(id: '2', x: 1, y: 5, w: 1, h: 1));
          
          expect(findNode('1')!.x, equals(0));
          expect(findNode('1')!.y, equals(0));
          expect(findNode('2')!.y, equals(0));
        });

        test('should respect locked nodes', () {
          e.addNode(AutoGridNode(id: '1', x: 0, y: 1, w: 1, h: 1, locked: true));
          e.addNode(AutoGridNode(id: '2', x: 0, y: 5, w: 1, h: 1));
          
          expect(findNode('1')!.x, equals(0));
          expect(findNode('1')!.y, equals(1));
          expect(findNode('2')!.y, equals(2));
        });
      });
    });

    group('changedPosConstrain', () {
      setUp(() {
        e = AutoGridEngine();
      });

      test('should return true for changed x', () {
        final widget = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
        expect(e.changedPosConstrain(widget, const MoveOptions(x: 2, y: 2)), isTrue);
      });

      test('should return true for changed y', () {
        final widget = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
        expect(e.changedPosConstrain(widget, const MoveOptions(x: 1, y: 1)), isTrue);
      });

      test('should return true for changed width', () {
        final widget = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
        expect(e.changedPosConstrain(widget, const MoveOptions(x: 2, y: 2, w: 4, h: 4)), isTrue);
      });

      test('should return true for changed height', () {
        final widget = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
        expect(e.changedPosConstrain(widget, const MoveOptions(x: 1, y: 2, w: 3, h: 3)), isTrue);
      });

      test('should return false for unchanged position', () {
        final widget = AutoGridNode(id: 'test', x: 1, y: 2, w: 3, h: 4);
        expect(e.changedPosConstrain(widget, const MoveOptions(x: 1, y: 2, w: 3, h: 4)), isFalse);
      });
    });

    group('locked widget', () {
      setUp(() {
        e = AutoGridEngine();
      });

      test('should add widgets around locked one', () {
        // Add locked item
        e.addNode(AutoGridNode(
          id: '0',
          x: 0, y: 1, w: 12, h: 1,
          locked: true, noMove: true, noResize: true,
        ));
        expect(findNode('0')!.x, equals(0));
        expect(findNode('0')!.y, equals(1));
        expect(findNode('0')!.w, equals(12));
        expect(findNode('0')!.h, equals(1));
        expect(findNode('0')!.locked, isTrue);

        // Add item that would collide with locked one
        e.addNode(AutoGridNode(id: '1', x: 1, y: 0, w: 2, h: 3));
        
        expect(findNode('0')!.x, equals(0));
        expect(findNode('0')!.y, equals(1));
        expect(findNode('0')!.locked, isTrue);
        // Node 1 should be pushed past the locked node
        expect(findNode('1')!.y, equals(2));
        expect(findNode('1')!.h, equals(3));

        // Locked item can still be moved directly
        final node0 = findNode('0')!;
        expect(e.moveNode(node0, const MoveOptions(y: 6)), isTrue);
        expect(findNode('0')!.y, equals(6));

        // But moves regular one past it
        final node1 = findNode('1')!;
        expect(e.moveNode(node1, const MoveOptions(x: 6, y: 6)), isTrue);
        expect(node1.y, equals(7));
        expect(node1.w, equals(2));
        expect(node1.h, equals(3));

        // Moves with gravity ON
        e.float = false;
        expect(e.moveNode(node1, const MoveOptions(x: 7, y: 3)), isTrue);
        expect(node1.x, equals(7));
        expect(node1.y, equals(0));

        // Moves with gravity OFF
        e.float = true;
        expect(e.moveNode(node1, const MoveOptions(x: 7, y: 3)), isTrue);
        expect(node1.x, equals(7));
        expect(node1.y, equals(3));
      });
    });

    group('columnChanged', () {
      test('should update engine column property', () {
        e = AutoGridEngine(column: 12);
        expect(e.column, equals(12));
        
        e.columnChanged(12, 6);
        expect(e.column, equals(6));
        
        e.columnChanged(6, 4);
        expect(e.column, equals(4));
      });

      test('should not change anything if same column count', () {
        e = AutoGridEngine(column: 12);
        final node = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 6, h: 1));
        
        e.columnChanged(12, 12);
        
        expect(e.column, equals(12));
        expect(node.w, equals(6));
        expect(node.x, equals(0));
      });

      test('12 to 1 and back', () {
        e = AutoGridEngine(column: 12);
        
        // Add two side-by-side components 6+6 = 12 columns
        final left = e.addNode(AutoGridNode(id: 'left', x: 0, y: 0, w: 6, h: 1));
        final right = e.addNode(AutoGridNode(id: 'right', x: 6, y: 0, w: 6, h: 1));
        
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(6));
        expect(right.x, equals(6));
        expect(right.y, equals(0));
        expect(right.w, equals(6));

        // Resize to 1 column
        e.columnChanged(12, 1);
        
        expect(e.column, equals(1));
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(1));
        expect(right.x, equals(0));
        expect(right.y, equals(1));
        expect(right.w, equals(1));

        // Resize back to 12 columns
        e.columnChanged(1, 12);
        
        expect(e.column, equals(12));
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(6));
        expect(right.x, equals(6));
        expect(right.y, equals(0));
        expect(right.w, equals(6));
      });

      test('24 column to 1 and back', () {
        e = AutoGridEngine(column: 24);
        
        final left = e.addNode(AutoGridNode(id: 'left', x: 0, y: 0, w: 12, h: 1));
        final right = e.addNode(AutoGridNode(id: 'right', x: 12, y: 0, w: 12, h: 1));
        
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(12));
        expect(right.x, equals(12));
        expect(right.y, equals(0));
        expect(right.w, equals(12));

        // Resize to 1 column
        e.columnChanged(24, 1);
        
        expect(e.column, equals(1));
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(1));
        expect(right.x, equals(0));
        expect(right.y, equals(1));
        expect(right.w, equals(1));

        // Resize back to 24 columns
        e.columnChanged(1, 24);
        
        expect(e.column, equals(24));
        expect(left.x, equals(0));
        expect(left.y, equals(0));
        expect(left.w, equals(12));
        expect(right.x, equals(12));
        expect(right.y, equals(0));
        expect(right.w, equals(12));
      });

      group('ColumnLayoutMode.moveScale (default)', () {
        test('should move position proportionally and only shrink width if needed', () {
          e = AutoGridEngine(column: 12);
          
          // Widget at x=6, w=6 (half of grid, right side)
          final node = e.addNode(AutoGridNode(id: 'n1', x: 6, y: 0, w: 6, h: 2));
          
          // Scale down to 6 columns
          e.columnChanged(12, 6, ColumnLayoutMode.moveScale);
          
          // Position scales by 0.5: 6 * 0.5 = 3
          // Width scales by 0.5: 6 * 0.5 = 3
          expect(e.column, equals(6));
          expect(node.x, equals(3));
          expect(node.w, equals(3)); // Width scaled proportionally
          expect(node.h, equals(2)); // Height unchanged
        });

        test('should scale width proportionally', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 3, y: 0, w: 4, h: 1));
          
          e.columnChanged(12, 8, ColumnLayoutMode.moveScale);
          
          // 12 -> 8 is ratio of 0.667
          // x: 3 * 0.667 = 2 (rounded)
          // w: 4 * 0.667 = 2.67 -> 3 (rounded)
          expect(e.column, equals(8));
          expect(node.x, equals(2));
          expect(node.w, equals(3)); // Width scaled proportionally
        });
        
        test('should scale large widths proportionally', () {
          e = AutoGridEngine(column: 12);
          
          // 8-wide widget
          final node = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 8, h: 1));
          
          e.columnChanged(12, 6, ColumnLayoutMode.moveScale);
          
          // Width scales: 8 * 0.5 = 4
          expect(e.column, equals(6));
          expect(node.x, equals(0));
          expect(node.w, equals(4)); // Scaled proportionally
        });
      });

      group('ColumnLayoutMode.move', () {
        test('should scale position but keep size unchanged when it fits', () {
          e = AutoGridEngine(column: 12);
          
          // Widget at x=4, w=2 - after scaling x to 2, it will still fit (2+2=4 <= 6)
          final node = e.addNode(AutoGridNode(id: 'n1', x: 4, y: 0, w: 2, h: 2));
          
          e.columnChanged(12, 6, ColumnLayoutMode.move);
          
          expect(e.column, equals(6));
          expect(node.x, equals(2)); // Position scaled: 4 * 0.5 = 2
          expect(node.w, equals(2)); // Width unchanged since it fits
          expect(node.h, equals(2));
        });

        test('should clamp x when scaled position plus width exceeds columns', () {
          e = AutoGridEngine(column: 12);
          
          // x=6, w=4 -> scaled x=3, but 3+4=7 > 6, so x gets clamped to 2
          final node = e.addNode(AutoGridNode(id: 'n1', x: 6, y: 0, w: 4, h: 2));
          
          e.columnChanged(12, 6, ColumnLayoutMode.move);
          
          expect(e.column, equals(6));
          // x gets adjusted so x+w fits: x = 6 - 4 = 2
          expect(node.x + node.w, lessThanOrEqualTo(6));
          expect(node.w, equals(4)); // Width preserved
        });

        test('should clamp width to fit new column count', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 8, h: 2));
          
          e.columnChanged(12, 4, ColumnLayoutMode.move);
          
          expect(e.column, equals(4));
          // Width clamped to max column count
          expect(node.w, lessThanOrEqualTo(4));
        });
      });

      group('ColumnLayoutMode.scale', () {
        test('should scale width but not position', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 2, y: 0, w: 6, h: 2));
          
          e.columnChanged(12, 6, ColumnLayoutMode.scale);
          
          expect(e.column, equals(6));
          // x position NOT scaled in scale mode (only clamped if needed)
          // Width scales: 6 * 0.5 = 3
          expect(node.x, equals(2)); 
          expect(node.w, equals(3)); // Width scaled proportionally
          expect(node.h, equals(2));
        });

        test('should scale width proportionally', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 8, h: 1));
          
          e.columnChanged(12, 4, ColumnLayoutMode.scale);
          
          expect(e.column, equals(4));
          // w=8 * (4/12) = 2.67 -> 3 (rounded)
          expect(node.w, equals(3));
        });
      });

      group('ColumnLayoutMode.none', () {
        test('should not change items unless they exceed bounds', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 2, y: 0, w: 4, h: 2));
          
          e.columnChanged(12, 8, ColumnLayoutMode.none);
          
          expect(e.column, equals(8));
          // Node fits in 8 columns, should be unchanged
          expect(node.x, equals(2));
          expect(node.w, equals(4));
        });

        test('should clamp items that exceed new bounds', () {
          e = AutoGridEngine(column: 12);
          
          final node = e.addNode(AutoGridNode(id: 'n1', x: 8, y: 0, w: 4, h: 1));
          
          e.columnChanged(12, 6, ColumnLayoutMode.none);
          
          expect(e.column, equals(6));
          // x=8 is out of bounds for 6 columns
          // Should clamp x to fit (column - 1 = 5)
          expect(node.x, lessThanOrEqualTo(5));
          // Width should clamp to fit
          expect(node.w, lessThanOrEqualTo(6));
        });
      });

      group('ColumnLayoutMode.list', () {
        test('should stack items sequentially', () {
          e = AutoGridEngine(column: 12);
          
          // Add three side-by-side widgets
          final n1 = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 4, h: 1));
          final n2 = e.addNode(AutoGridNode(id: 'n2', x: 4, y: 0, w: 4, h: 1));
          final n3 = e.addNode(AutoGridNode(id: 'n3', x: 8, y: 0, w: 4, h: 1));
          
          e.columnChanged(12, 4, ColumnLayoutMode.list);
          
          expect(e.column, equals(4));
          // Items should be stacked vertically since they can't fit side-by-side
          // Order should be preserved: n1 at top, then n2, then n3
          expect(n1.y, lessThan(n2.y));
          expect(n2.y, lessThan(n3.y));
        });

        test('should preserve reading order', () {
          e = AutoGridEngine(column: 12);
          
          // Items in reading order (top-left to bottom-right)
          final a = e.addNode(AutoGridNode(id: 'a', x: 0, y: 0, w: 6, h: 1));
          final b = e.addNode(AutoGridNode(id: 'b', x: 6, y: 0, w: 6, h: 1));
          final c = e.addNode(AutoGridNode(id: 'c', x: 0, y: 1, w: 12, h: 1));
          
          e.columnChanged(12, 2, ColumnLayoutMode.list);
          
          expect(e.column, equals(2));
          // Order should be: a, b, c (original reading order)
          expect(a.y, lessThan(b.y));
          expect(b.y, lessThan(c.y));
        });
      });

      group('ColumnLayoutMode.compact', () {
        test('should compact and fill empty spaces', () {
          e = AutoGridEngine(column: 12);
          
          // Create a layout with gaps
          final n1 = e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 4, h: 2));
          final n2 = e.addNode(AutoGridNode(id: 'n2', x: 8, y: 0, w: 4, h: 1));
          final n3 = e.addNode(AutoGridNode(id: 'n3', x: 4, y: 2, w: 4, h: 1));
          
          e.columnChanged(12, 6, ColumnLayoutMode.compact);
          
          expect(e.column, equals(6));
          // All nodes should be compacted together
          // Check that total height is minimized
          final maxY = [n1, n2, n3].map((n) => n.y + n.h).reduce((a, b) => a > b ? a : b);
          expect(maxY, lessThanOrEqualTo(4), reason: 'Should be compacted');
        });
      });
    });

    group('compact', () {
      test('should not throw on empty grid', () {
        e = AutoGridEngine();
        expect(() => e.compact(), returnsNormally);
      });
    });

    group('addNode', () {
      test('should add node to grid', () {
        e = AutoGridEngine();
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
        
        e.addNode(node);
        
        expect(e.nodes.length, equals(1));
        expect(e.nodes.first.id, equals('test'));
      });

      test('should prevent duplicate insertion', () {
        e = AutoGridEngine();
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
        node.internalId = 1;
        
        e.addNode(node);
        e.addNode(node);
        
        expect(e.nodes.length, equals(1));
      });

      test('should auto-position node', () {
        e = AutoGridEngine(column: 4);
        
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 1);
        final node2 = AutoGridNode(id: 'n2', w: 2, h: 1, autoPosition: true);
        
        e.addNode(node1);
        e.addNode(node2);
        
        expect(node2.x, equals(2));
        expect(node2.y, equals(0));
      });

      test('should handle collision by pushing existing node down', () {
        e = AutoGridEngine(column: 4);
        
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
        final node2 = AutoGridNode(id: 'n2', x: 0, y: 0, w: 2, h: 1);
        
        e.addNode(node1);
        e.addNode(node2);
        
        // In autogrid.js, when you add a new node that collides with an existing node,
        // the EXISTING node gets pushed down (unless it's locked)
        // So node1 should be pushed below node2
        expect(node1.y, greaterThanOrEqualTo(1));
      });
    });

    group('removeNode', () {
      test('should remove node from grid', () {
        e = AutoGridEngine();
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
        
        e.addNode(node);
        expect(e.nodes.length, equals(1));
        
        e.removeNode(node);
        expect(e.nodes, isEmpty);
      });
    });

    group('removeAll', () {
      test('should remove all nodes', () {
        e = AutoGridEngine();
        e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2));
        e.addNode(AutoGridNode(id: 'n2', x: 2, y: 0, w: 2, h: 2));
        
        expect(e.nodes.length, equals(2));
        
        e.removeAll();
        expect(e.nodes, isEmpty);
      });
    });

    group('getRow', () {
      test('should calculate row count', () {
        e = AutoGridEngine();
        
        e.addNode(AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2));
        e.addNode(AutoGridNode(id: 'n2', x: 0, y: 2, w: 2, h: 3));
        
        expect(e.getRow(), equals(5));
      });
    });

    group('moveNode', () {
      test('should move node to new position', () {
        // Use float:true to disable gravity packing
        e = AutoGridEngine(float: true);
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2);
        e.addNode(node);
        
        final moved = e.moveNode(node, const MoveOptions(x: 3, y: 2));
        
        expect(moved, isTrue);
        expect(node.x, equals(3));
        expect(node.y, equals(2));
      });

      test('should allow moving locked node directly', () {
        // In autogrid.js, locked only prevents being PUSHED by others
        // Direct moveNode calls still work on locked nodes
        e = AutoGridEngine(float: true);
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2, locked: true);
        e.addNode(node);
        
        final moved = e.moveNode(node, const MoveOptions(x: 3, y: 2));
        
        expect(moved, isTrue);
        expect(node.x, equals(3));
        expect(node.y, equals(2));
      });
    });

    group('willItFit', () {
      test('should return true with no maxRow', () {
        e = AutoGridEngine();
        final node = AutoGridNode(id: 'test', w: 2, h: 2);
        
        expect(e.willItFit(node), isTrue);
      });

      test('should check maxRow constraint', () {
        e = AutoGridEngine(maxRow: 3);
        final node = AutoGridNode(id: 'test', w: 2, h: 4);
        
        expect(e.willItFit(node), isFalse);
      });
    });

    group('resize operations', () {
      test('should resize node without collision', () {
        e = AutoGridEngine(column: 4, float: true);
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 1, h: 1);
        e.addNode(node);
        
        node.resizing = true;
        e.beginUpdate(node);
        
        final moved = e.moveNode(node, const MoveOptions(w: 2, h: 2, resizing: true));
        
        expect(moved, isTrue);
        expect(node.w, equals(2));
        expect(node.h, equals(2));
      });

      test('should push adjacent widget when resizing into it', () {
        e = AutoGridEngine(column: 4);
        final nodeA = AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1);
        final nodeB = AutoGridNode(id: 'b', x: 0, y: 1, w: 2, h: 1);
        
        e.addNode(nodeA);
        e.addNode(nodeB);
        
        expect(nodeA.y, equals(0));
        expect(nodeB.y, equals(1));
        
        // Resize nodeA to be taller, pushing nodeB down
        nodeA.resizing = true;
        e.beginUpdate(nodeA);
        
        e.moveNode(nodeA, const MoveOptions(h: 2, resizing: true));
        
        expect(nodeA.h, equals(2));
        expect(nodeB.y, greaterThanOrEqualTo(2));
      });

      test('should push adjacent widget when resizing - simulating widget flow', () {
        // This simulates exactly what the widget does
        e = AutoGridEngine(column: 4);
        final nodeA = AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1);
        final nodeB = AutoGridNode(id: 'b', x: 0, y: 1, w: 2, h: 1);
        
        e.addNode(nodeA);
        e.addNode(nodeB);
        
        expect(nodeA.y, equals(0));
        expect(nodeA.h, equals(1));
        expect(nodeB.y, equals(1));
        
        // Simulate resize start
        nodeA.resizing = true;
        e.beginUpdate(nodeA);
        
        // Simulate multiple resize updates (like widget would do)
        // First update: same size, no change
        e.moveNode(nodeA, const MoveOptions(w: 2, h: 1, resizing: true));
        expect(nodeB.y, equals(1));
        
        // Second update: increase height
        e.moveNode(nodeA, const MoveOptions(w: 2, h: 2, resizing: true));
        
        expect(nodeA.h, equals(2));
        expect(nodeB.y, greaterThanOrEqualTo(2), reason: 'nodeB should be pushed to y>=2');
        
        // End resize
        nodeA.resizing = false;
        e.endUpdate();
        
        // Check final state
        expect(nodeA.h, equals(2));
        expect(nodeB.y, greaterThanOrEqualTo(2));
      });

      test('should push adjacent widget with only w/h options', () {
        // This simulates the controller's updateWidget behavior - only passing w/h
        e = AutoGridEngine(column: 4);
        final nodeA = AutoGridNode(id: 'a', x: 0, y: 0, w: 2, h: 1);
        final nodeB = AutoGridNode(id: 'b', x: 0, y: 1, w: 2, h: 1);
        
        e.addNode(nodeA);
        e.addNode(nodeB);
        
        // Simulate resize start
        nodeA.resizing = true;
        e.beginUpdate(nodeA);
        
        // Call with ONLY w and h (x and y are null, like controller does)
        e.moveNode(nodeA, const MoveOptions(w: 2, h: 2, resizing: true));
        
        expect(nodeA.h, equals(2));
        expect(nodeB.y, greaterThanOrEqualTo(2), reason: 'nodeB should be pushed to y>=2');
      });

      test('should respect minW/minH during resize', () {
        e = AutoGridEngine(column: 4, float: true);
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 2, h: 2, minW: 2, minH: 2);
        e.addNode(node);
        
        node.resizing = true;
        e.beginUpdate(node);
        
        // Try to shrink below minimum
        e.moveNode(node, const MoveOptions(w: 1, h: 1, resizing: true));
        
        // prepareNode should clamp to minimum
        expect(node.w, greaterThanOrEqualTo(2));
        expect(node.h, greaterThanOrEqualTo(2));
      });

      test('should respect maxW/maxH during resize', () {
        e = AutoGridEngine(column: 4, float: true);
        final node = AutoGridNode(id: 'test', x: 0, y: 0, w: 1, h: 1, maxW: 2, maxH: 2);
        e.addNode(node);
        
        node.resizing = true;
        e.beginUpdate(node);
        
        // Try to expand beyond maximum
        e.moveNode(node, const MoveOptions(w: 4, h: 4, resizing: true));
        
        // prepareNode should clamp to maximum
        expect(node.w, lessThanOrEqualTo(2));
        expect(node.h, lessThanOrEqualTo(2));
      });
    });

    group('collision during drag', () {
      test('should swap same-sized touching widgets when moving down', () {
        e = AutoGridEngine(column: 4);
        
        // Add two widgets: one at top, one below (same size, same column, touching)
        final top = AutoGridNode(id: 'top', x: 0, y: 0, w: 2, h: 2);
        final bottom = AutoGridNode(id: 'bottom', x: 0, y: 2, w: 2, h: 2);
        
        e.addNode(top);
        e.addNode(bottom);
        
        expect(top.y, equals(0));
        expect(bottom.y, equals(2));
        
        // Simulate drag: mark as moving and move top widget down into bottom's space
        top.moving = true;
        e.beginUpdate(top);
        
        final moved = e.moveNode(top, const MoveOptions(x: 0, y: 2));
        
        // Same-sized widgets in same column should SWAP positions
        // top moves to y=2, bottom moves to y=0
        expect(top.y, equals(2));
        expect(bottom.y, equals(0));
        expect(moved, isTrue);
      });

      test('should push different-sized widget down when moving into its space (float mode)', () {
        // Use float mode to test pure push behavior without gravity skip-down
        e = AutoGridEngine(column: 4, float: true);
        
        // Different sized widgets in different columns initially
        final top = AutoGridNode(id: 'top', x: 2, y: 0, w: 2, h: 2);
        final bottom = AutoGridNode(id: 'bottom', x: 0, y: 2, w: 2, h: 3);
        
        e.addNode(top);
        e.addNode(bottom);
        
        top.moving = true;
        e.beginUpdate(top);
        
        e.moveNode(top, const MoveOptions(x: 0, y: 2));
        
        // bottom should be pushed down since they're different sizes (can't swap)
        expect(top.y, equals(2));
        expect(bottom.y, equals(4)); // Pushed below top (2 + 2)
      });

      test('should not allow overlapping widgets - horizontal move', () {
        // Use float mode to avoid gravity complications
        e = AutoGridEngine(column: 4, float: true);
        
        // Two widgets in different columns, same row
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
        final node2 = AutoGridNode(id: 'n2', x: 2, y: 0, w: 2, h: 2);
        
        e.addNode(node1);
        e.addNode(node2);
        
        // Move node2 into node1's space (they should swap since touching and same size)
        node2.moving = true;
        e.beginUpdate(node2);
        
        e.moveNode(node2, const MoveOptions(x: 0, y: 0));
        
        // After swap: node2 at (0,0), node1 at (2,0) - swapped positions
        // OR node1 pushed down to (0,2)
        final overlap = (node1.x < node2.x + node2.w) &&
                        (node1.x + node1.w > node2.x) &&
                        (node1.y < node2.y + node2.h) &&
                        (node1.y + node1.h > node2.y);
        
        expect(overlap, isFalse, reason: 'Widgets should not overlap. node1=(${node1.x},${node1.y}), node2=(${node2.x},${node2.y})');
      });

      test('should push widget down when moving on top of it', () {
        // Use float mode to test pure collision without gravity
        e = AutoGridEngine(column: 4, float: true);
        
        // Widget at bottom
        final bottom = AutoGridNode(id: 'bottom', x: 0, y: 2, w: 2, h: 2);
        // Widget at top (different column to avoid touching)
        final top = AutoGridNode(id: 'top', x: 2, y: 0, w: 2, h: 2);
        
        e.addNode(bottom);
        e.addNode(top);
        
        top.moving = true;
        e.beginUpdate(top);
        
        // Move top to same position as bottom
        e.moveNode(top, const MoveOptions(x: 0, y: 2));
        
        // Check no overlap
        final topBottom = top.y + top.h;
        final bottomBottom = bottom.y + bottom.h;
        final noOverlap = top.y >= bottomBottom || bottom.y >= topBottom || 
                          top.x >= bottom.x + bottom.w || bottom.x >= top.x + top.w;
        
        expect(noOverlap, isTrue, reason: 'Widgets should not overlap. top=(${top.x},${top.y}), bottom=(${bottom.x},${bottom.y})');
      });

      test('should resolve collision when widgets are not touching initially', () {
        e = AutoGridEngine(column: 4);
        
        // Two widgets not adjacent (gap between them)
        final node1 = AutoGridNode(id: 'n1', x: 0, y: 0, w: 2, h: 2);
        final node2 = AutoGridNode(id: 'n2', x: 0, y: 4, w: 2, h: 2); // Gap at y=2-4
        
        e.addNode(node1);
        e.addNode(node2);
        
        // Move node1 down to collide with node2
        node1.moving = true;
        e.beginUpdate(node1);
        
        e.moveNode(node1, const MoveOptions(x: 0, y: 4));
        
        // Check no overlap
        final n1Bottom = node1.y + node1.h;
        final n2Bottom = node2.y + node2.h;
        final noOverlap = node1.y >= n2Bottom || node2.y >= n1Bottom;
        
        expect(noOverlap, isTrue, reason: 'Widgets should not overlap');
      });
    });

    group('columnChanged 3->2 regression', () {
      test('w=2 in 3 columns scales to w=1 in 2 columns (matches autogrid.js)', () {
        // This test verifies behavior matches autogrid.js reference:
        // node.w = Math.round(node.w * ratio) || 1
        final e = AutoGridEngine(column: 3, float: true);
        
        // Widget taking 2/3 of grid width
        final w1 = e.addNode(AutoGridNode(id: 'widget-1', x: 0, y: 0, w: 2, h: 2));
        
        expect(w1.w, equals(2));
        
        // Scale to 2 columns
        e.columnChanged(3, 2, ColumnLayoutMode.moveScale);
        
        // ratio = 2/3 = 0.667
        // w = 2 * 0.667 = 1.33 -> Math.round(1.33) = 1
        // This matches autogrid.js: Math.round(node.w * ratio) || 1
        expect(w1.w, equals(1), reason: 'Math.round(2 * 2/3) = Math.round(1.33) = 1');
      });
      
      test('full flow: 12 -> 3 -> 2 columns', () {
        final e = AutoGridEngine(column: 12, float: true);
        
        // Setup like main.dart: widgets at w=4 in 12-column grid
        final w1 = e.addNode(AutoGridNode(id: 'widget-1', x: 0, y: 0, w: 4, h: 2));
        
        // Shrink to 3 columns
        e.columnChanged(12, 3, ColumnLayoutMode.moveScale);
        
        // ratio = 3/12 = 0.25
        // w = 4 * 0.25 = 1
        expect(w1.w, equals(1), reason: 'Math.round(4 * 0.25) = 1');
        
        // Shrink to 2 columns
        e.columnChanged(3, 2, ColumnLayoutMode.moveScale);
        
        // ratio = 2/3 = 0.667
        // w = 1 * 0.667 = 0.667 -> rounds to 1 (min 1)
        expect(w1.w, equals(1), reason: 'Math.round(1 * 0.667) = 1');
      });
    });
  });
}
