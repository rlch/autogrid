// Tests for nested grid types (subGridOpts, sizeToContent)
import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';
import 'package:autogrid/src/widgets/autogrid_controller.dart';

void main() {
  // Initialize test bindings for controller tests that use SchedulerBinding
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AutoGridSubGridOptions', () {
    test('should create with defaults', () {
      const opts = AutoGridSubGridOptions();
      
      expect(opts.id, isNull);
      expect(opts.column, isNull);
      expect(opts.cellHeight, isNull);
      expect(opts.margin, equals(10.0));
      expect(opts.float, isFalse);
      expect(opts.staticGrid, isFalse);
      expect(opts.minRow, equals(0));
      expect(opts.maxRow, equals(0));
      expect(opts.className, isNull);
      expect(opts.children, isNull);
      expect(opts.acceptWidgets, isTrue);
    });

    test('should create with custom values', () {
      final opts = AutoGridSubGridOptions(
        id: 'sub1',
        column: 4,
        cellHeight: 50.0,
        margin: 5.0,
        float: true,
        staticGrid: true,
        minRow: 2,
        maxRow: 10,
        className: 'my-subgrid',
        acceptWidgets: false,
        children: [
          AutoGridNode(id: 'child1', x: 0, y: 0, w: 2, h: 1),
          AutoGridNode(id: 'child2', x: 2, y: 0, w: 2, h: 1),
        ],
      );

      expect(opts.id, equals('sub1'));
      expect(opts.column, equals(4));
      expect(opts.cellHeight, equals(50.0));
      expect(opts.margin, equals(5.0));
      expect(opts.float, isTrue);
      expect(opts.staticGrid, isTrue);
      expect(opts.minRow, equals(2));
      expect(opts.maxRow, equals(10));
      expect(opts.className, equals('my-subgrid'));
      expect(opts.acceptWidgets, isFalse);
      expect(opts.children, hasLength(2));
    });

    test('should convert to AutoGridOptions', () {
      const opts = AutoGridSubGridOptions(
        column: 6,
        cellHeight: 40.0,
        margin: 8.0,
        float: true,
        staticGrid: true,
        minRow: 1,
        maxRow: 5,
      );

      final gridOpts = opts.toAutoGridOptions();

      expect(gridOpts.column, equals(6));
      expect(gridOpts.cellHeight, equals(40.0));
      expect(gridOpts.margin, equals(8.0));
      expect(gridOpts.float, isTrue);
      expect(gridOpts.staticGrid, isTrue);
      expect(gridOpts.minRow, equals(1));
      expect(gridOpts.maxRow, equals(5));
    });

    test('should use default column of 12 when null', () {
      const opts = AutoGridSubGridOptions();
      final gridOpts = opts.toAutoGridOptions();
      expect(gridOpts.column, equals(12));
    });

    test('should copyWith preserve values', () {
      const opts = AutoGridSubGridOptions(
        id: 'original',
        column: 4,
        margin: 5.0,
      );

      final copied = opts.copyWith(id: 'copied', margin: 10.0);

      expect(copied.id, equals('copied'));
      expect(copied.column, equals(4)); // preserved
      expect(copied.margin, equals(10.0)); // changed
    });

    group('JSON serialization', () {
      test('should serialize to JSON', () {
        final opts = AutoGridSubGridOptions(
          id: 'sub1',
          column: 4,
          cellHeight: 50.0,
          margin: 5.0,
          float: true,
          className: 'my-class',
          children: [
            AutoGridNode(id: 'c1', x: 0, y: 0, w: 2, h: 1),
          ],
        );

        final json = opts.toJson();

        expect(json['id'], equals('sub1'));
        expect(json['column'], equals(4));
        expect(json['cellHeight'], equals(50.0));
        expect(json['margin'], equals(5.0));
        expect(json['float'], isTrue);
        expect(json['class'], equals('my-class'));
        expect(json['children'], hasLength(1));
        expect((json['children'] as List)[0]['id'], equals('c1'));
      });

      test('should deserialize from JSON', () {
        final json = {
          'id': 'sub1',
          'column': 4,
          'cellHeight': 50.0,
          'margin': 5.0,
          'float': true,
          'class': 'my-class',
          'children': [
            {'id': 'c1', 'x': 0, 'y': 0, 'w': 2, 'h': 1},
          ],
        };

        final opts = AutoGridSubGridOptions.fromJson(json);

        expect(opts.id, equals('sub1'));
        expect(opts.column, equals(4));
        expect(opts.cellHeight, equals(50.0));
        expect(opts.margin, equals(5.0));
        expect(opts.float, isTrue);
        expect(opts.className, equals('my-class'));
        expect(opts.children, hasLength(1));
        expect(opts.children![0].id, equals('c1'));
      });

      test('should round-trip through JSON', () {
        final original = AutoGridSubGridOptions(
          id: 'sub1',
          column: 6,
          cellHeight: 40.0,
          margin: 8.0,
          float: true,
          staticGrid: true,
          minRow: 2,
          maxRow: 10,
          className: 'nested',
          acceptWidgets: false,
          children: [
            AutoGridNode(id: 'c1', x: 0, y: 0, w: 3, h: 2, locked: true),
            AutoGridNode(id: 'c2', x: 3, y: 0, w: 3, h: 1),
          ],
        );

        final jsonStr = jsonEncode(original.toJson());
        final decoded = AutoGridSubGridOptions.fromJson(
            jsonDecode(jsonStr) as Map<String, dynamic>);

        expect(decoded.id, equals(original.id));
        expect(decoded.column, equals(original.column));
        expect(decoded.cellHeight, equals(original.cellHeight));
        expect(decoded.margin, equals(original.margin));
        expect(decoded.float, equals(original.float));
        expect(decoded.staticGrid, equals(original.staticGrid));
        expect(decoded.minRow, equals(original.minRow));
        expect(decoded.maxRow, equals(original.maxRow));
        expect(decoded.className, equals(original.className));
        expect(decoded.acceptWidgets, equals(original.acceptWidgets));
        expect(decoded.children?.length, equals(original.children?.length));
      });

      test('should handle deeply nested subGridOpts', () {
        final deepNested = AutoGridSubGridOptions(
          id: 'level1',
          children: [
            AutoGridNode(
              id: 'parent',
              x: 0,
              y: 0,
              w: 4,
              h: 3,
              subGridOpts: AutoGridSubGridOptions(
                id: 'level2',
                column: 2,
                children: [
                  AutoGridNode(id: 'grandchild', x: 0, y: 0, w: 1, h: 1),
                ],
              ),
            ),
          ],
        );

        final json = deepNested.toJson();
        final restored = AutoGridSubGridOptions.fromJson(json);

        expect(restored.children![0].subGridOpts, isNotNull);
        expect(restored.children![0].subGridOpts!.id, equals('level2'));
        expect(restored.children![0].subGridOpts!.children![0].id,
            equals('grandchild'));
      });
    });
  });

  group('AutoGridNode with subGridOpts', () {
    test('should create node with subGridOpts', () {
      final node = AutoGridNode(
        id: 'parent',
        x: 0,
        y: 0,
        w: 4,
        h: 4,
        subGridOpts: AutoGridSubGridOptions(
          column: 4,
          children: [
            AutoGridNode(id: 'child1', x: 0, y: 0),
            AutoGridNode(id: 'child2', x: 1, y: 0),
          ],
        ),
      );

      expect(node.subGridOpts, isNotNull);
      expect(node.subGridOpts!.column, equals(4));
      expect(node.subGridOpts!.children, hasLength(2));
    });

    test('should create node with sizeToContent boolean', () {
      final node = AutoGridNode(
        id: 'test',
        x: 0,
        y: 0,
        w: 4,
        h: 4,
        sizeToContent: true,
      );

      expect(node.sizeToContent, isTrue);
    });

    test('should create node with sizeToContent number', () {
      final node = AutoGridNode(
        id: 'test',
        x: 0,
        y: 0,
        w: 4,
        h: 4,
        sizeToContent: 5, // max height of 5 before scrolling
      );

      expect(node.sizeToContent, equals(5));
    });

    test('should copyWith subGridOpts', () {
      final node = AutoGridNode(
        id: 'parent',
        x: 0,
        y: 0,
        w: 4,
        h: 4,
      );

      final withSubGrid = node.copyWith(
        subGridOpts: const AutoGridSubGridOptions(column: 6),
      );

      expect(node.subGridOpts, isNull); // original unchanged
      expect(withSubGrid.subGridOpts, isNotNull);
      expect(withSubGrid.subGridOpts!.column, equals(6));
    });

    test('should copyWith sizeToContent', () {
      final node = AutoGridNode(
        id: 'parent',
        x: 0,
        y: 0,
        w: 4,
        h: 4,
      );

      final withSizeToContent = node.copyWith(sizeToContent: true);

      expect(node.sizeToContent, isNull); // original unchanged
      expect(withSizeToContent.sizeToContent, isTrue);
    });
  });

  group('Nested grid JSON serialization (like autogrid.js demo)', () {
    test('should serialize nested grid structure like JS demo', () {
      // This mirrors the autogrid.js nested.html demo structure:
      // {x:1, y:0, w:4, h:4, sizeToContent: true, subGridOpts: {children: sub1}}
      final parentNode = AutoGridNode(
        id: 'nested-parent',
        x: 1,
        y: 0,
        w: 4,
        h: 4,
        sizeToContent: true,
        subGridOpts: AutoGridSubGridOptions(
          id: 'sub1_grid',
          className: 'sub1',
          children: [
            AutoGridNode(id: '0', x: 0, y: 0, w: 1, h: 1),
            AutoGridNode(id: '1', x: 1, y: 0, w: 1, h: 1),
            AutoGridNode(id: '2', x: 2, y: 0, w: 1, h: 1),
            AutoGridNode(id: '3', x: 3, y: 0, w: 1, h: 1),
            AutoGridNode(id: '4', x: 0, y: 1, w: 1, h: 1),
            AutoGridNode(id: '5', x: 1, y: 1, w: 1, h: 1),
          ],
        ),
      );

      final json = parentNode.subGridOpts!.toJson();

      expect(json['id'], equals('sub1_grid'));
      expect(json['class'], equals('sub1'));
      expect(json['children'], hasLength(6));

      // Verify children are correctly serialized
      final children = json['children'] as List;
      expect(children[0]['id'], equals('0'));
      expect(children[0]['x'], equals(0));
      expect(children[0]['y'], equals(0));
    });

    test('should handle acceptWidgets option', () {
      // From autogrid.js: acceptWidgets: true on main grid
      final subGridOpts = AutoGridSubGridOptions(
        id: 'sub1',
        acceptWidgets: true,
        children: [
          AutoGridNode(id: 'c1', x: 0, y: 0),
        ],
      );

      final json = subGridOpts.toJson();
      expect(json['acceptWidgets'], isTrue);

      final restored = AutoGridSubGridOptions.fromJson(json);
      expect(restored.acceptWidgets, isTrue);
    });
  });

  group('AutoGridController nested serialization', () {
    test('should save and load nodes with subGridOpts', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );

      // Add a regular node
      controller.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2);

      // Add a node directly to engine with subGridOpts
      final nestedNode = AutoGridNode(
        id: 'nested-parent',
        x: 2,
        y: 0,
        w: 4,
        h: 4,
        sizeToContent: true,
        subGridOpts: AutoGridSubGridOptions(
          id: 'sub1',
          column: 4,
          children: [
            AutoGridNode(id: 'child1', x: 0, y: 0, w: 2, h: 1),
            AutoGridNode(id: 'child2', x: 2, y: 0, w: 2, h: 1),
          ],
        ),
      );
      controller.engine.addNode(nestedNode);

      // Save
      final saved = controller.save();
      expect(saved, hasLength(2));

      // Find the nested parent
      final nestedSaved = saved.firstWhere((s) => s['id'] == 'nested-parent');
      expect(nestedSaved['sizeToContent'], isTrue);
      expect(nestedSaved['subGridOpts'], isNotNull);
      expect(nestedSaved['subGridOpts']['id'], equals('sub1'));
      expect(nestedSaved['subGridOpts']['column'], equals(4));
      expect(nestedSaved['subGridOpts']['children'], hasLength(2));

      // Create new controller and load
      final controller2 = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      controller2.load(saved);

      expect(controller2.nodes, hasLength(2));

      final loadedNested =
          controller2.getNode('nested-parent');
      expect(loadedNested, isNotNull);
      expect(loadedNested!.sizeToContent, isTrue);
      expect(loadedNested.subGridOpts, isNotNull);
      expect(loadedNested.subGridOpts!.id, equals('sub1'));
      expect(loadedNested.subGridOpts!.column, equals(4));
      expect(loadedNested.subGridOpts!.children, hasLength(2));

      controller.dispose();
      controller2.dispose();
    });

    test('should round-trip nested grid through toJson/fromJson', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );

      // Add nested node
      final nestedNode = AutoGridNode(
        id: 'parent',
        x: 0,
        y: 0,
        w: 6,
        h: 4,
        sizeToContent: true,
        subGridOpts: AutoGridSubGridOptions(
          id: 'subgrid',
          column: 3,
          margin: 5.0,
          children: [
            AutoGridNode(id: 'c1', x: 0, y: 0, w: 1, h: 1),
            AutoGridNode(id: 'c2', x: 1, y: 0, w: 2, h: 1),
          ],
        ),
      );
      controller.engine.addNode(nestedNode);

      // Convert to JSON string and back
      final jsonStr = controller.toJson();

      final controller2 = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      controller2.fromJson(jsonStr);

      expect(controller2.nodes, hasLength(1));

      final loaded = controller2.getNode('parent');
      expect(loaded, isNotNull);
      expect(loaded!.sizeToContent, isTrue);
      expect(loaded.subGridOpts, isNotNull);
      expect(loaded.subGridOpts!.id, equals('subgrid'));
      expect(loaded.subGridOpts!.column, equals(3));
      expect(loaded.subGridOpts!.margin, equals(5.0));
      expect(loaded.subGridOpts!.children, hasLength(2));
      expect(loaded.subGridOpts!.children![0].id, equals('c1'));
      expect(loaded.subGridOpts!.children![1].id, equals('c2'));

      controller.dispose();
      controller2.dispose();
    });

    test('should handle deeply nested subGridOpts in toJson/fromJson', () {
      final controller = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );

      // Three levels of nesting
      final deepNode = AutoGridNode(
        id: 'level1',
        x: 0,
        y: 0,
        w: 8,
        h: 6,
        subGridOpts: AutoGridSubGridOptions(
          id: 'sub-level1',
          children: [
            AutoGridNode(
              id: 'level2',
              x: 0,
              y: 0,
              w: 4,
              h: 3,
              subGridOpts: AutoGridSubGridOptions(
                id: 'sub-level2',
                children: [
                  AutoGridNode(id: 'level3', x: 0, y: 0, w: 2, h: 1),
                ],
              ),
            ),
          ],
        ),
      );
      controller.engine.addNode(deepNode);

      // Round trip
      final jsonStr = controller.toJson();
      final controller2 = AutoGridController(
        options: const AutoGridOptions(column: 12),
      );
      controller2.fromJson(jsonStr);

      // Verify all levels
      final l1 = controller2.getNode('level1');
      expect(l1?.subGridOpts?.children, hasLength(1));

      final l2 = l1!.subGridOpts!.children![0];
      expect(l2.id, equals('level2'));
      expect(l2.subGridOpts?.children, hasLength(1));

      final l3 = l2.subGridOpts!.children![0];
      expect(l3.id, equals('level3'));

      controller.dispose();
      controller2.dispose();
    });
  });
}
