import 'package:flutter/material.dart';
import 'package:autogrid/autogrid.dart';

/// Example demonstrating basic nested grids (subGridOpts)
/// Similar to autogrid.js nested.html demo
class NestedGridExample extends StatefulWidget {
  const NestedGridExample({super.key});

  @override
  State<NestedGridExample> createState() => _NestedGridExampleState();
}

class _NestedGridExampleState extends State<NestedGridExample> {
  late AutoGridController _mainController;
  late AutoGridController _subController1;
  late AutoGridController _subController2;

  // Track dynamically dropped widgets
  final Map<String, Widget> _droppedWidgets = {};

  // Use null cellHeight for square cells (auto-calculated from width)
  static const double mainMargin = 8;
  static const double subMargin = 4;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    // Main grid controller - null cellHeight = square cells
    _mainController = AutoGridController(
      options: const AutoGridOptions(
        column: 12,
        margin: mainMargin,
      ),
    );
    
    // Add initial items to main grid (dynamic, not static children)
    _mainController.addWidget(id: 'regular', x: 0, y: 0, w: 2, h: 2);
    _mainController.addWidget(id: 'nested-1', x: 2, y: 0, w: 5, h: 4);
    _mainController.addWidget(id: 'nested-2', x: 7, y: 0, w: 5, h: 4);

    // Sub-grid 1 controller - columns inherited from parent item width
    _subController1 = AutoGridController(
      options: const AutoGridOptions(
        margin: subMargin,
        inheritParentColumns: true,
      ),
    );

    // Sub-grid 2 controller - columns inherited from parent item width
    _subController2 = AutoGridController(
      options: const AutoGridOptions(
        margin: subMargin,
        inheritParentColumns: true,
      ),
    );

    // Add initial items to sub-grid 1
    _subController1.addWidget(id: 's1-0', x: 0, y: 0, w: 1, h: 1);
    _subController1.addWidget(id: 's1-1', x: 1, y: 0, w: 1, h: 1);
    _subController1.addWidget(id: 's1-2', x: 2, y: 0, w: 1, h: 1);
    _subController1.addWidget(id: 's1-3', x: 3, y: 0, w: 1, h: 1);
    _subController1.addWidget(id: 's1-4', x: 0, y: 1, w: 1, h: 1);
    _subController1.addWidget(id: 's1-5', x: 1, y: 1, w: 1, h: 1);

    // Add initial items to sub-grid 2
    _subController2.addWidget(id: 's2-0', x: 0, y: 0, w: 1, h: 2);
    _subController2.addWidget(id: 's2-1', x: 1, y: 1, w: 2, h: 1);
  }

  @override
  void dispose() {
    _mainController.dispose();
    _subController1.dispose();
    _subController2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nested Grids'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _buildMainGrid(),
      ),
    );
  }

  Widget _buildMainGrid() {
    return ListenableBuilder(
      listenable: _mainController,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.yellow.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.yellow.shade300),
          ),
          child: AutoGrid(
            id: 'main',
            controller: _mainController,
            options: const AutoGridOptions(
              column: 12,
              margin: mainMargin,
              minRow: 6,
            ),
            acceptExternalDrag: true,
            acceptWidgets: true,
            onExternalDrop: (data, node) {
              debugPrint('MAIN GRID DROP: ${data.id} at (${node.x}, ${node.y})');
              // Store the widget for dynamic rendering
              final widget = _buildRegularItem('Dropped: ${data.id}');
              _droppedWidgets[data.id] = widget;
              return widget;
            },
            background: AutoGridBackground(
              column: 12,
              margin: mainMargin,
              lineColor: Colors.yellow.shade300,
              cellColor: Colors.yellow.shade50,
            ),
            // Build ALL children dynamically from controller.nodes
            // This ensures items that transfer out/in are properly tracked
            children: _mainController.nodes.map((node) {
              Widget child;
              switch (node.id) {
                case 'regular':
                  child = _buildRegularItem('Regular Item');
                  break;
                case 'nested-1':
                  child = _buildNestedGrid1();
                  break;
                case 'nested-2':
                  child = _buildNestedGrid2();
                  break;
                default:
                  // Dynamically dropped items
                  child = _droppedWidgets[node.id] ?? 
                      _buildRegularItem('Dropped: ${node.id}');
              }
              return AutoGridItem.fromNode(node: node, child: child);
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildRegularItem(String label) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.orange.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.orange.shade300),
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.orange.shade800,
            ),
          ),
          const Spacer(),
          Text(
            'Drag me!',
            style: TextStyle(fontSize: 10, color: Colors.orange.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildNestedGrid1() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.green.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.green.shade300),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SingleChildScrollView(
          child: ListenableBuilder(
            listenable: _subController1,
            builder: (context, _) {
              return AutoGrid(
                id: 'sub1',
                controller: _subController1,
                options: const AutoGridOptions(
                  margin: subMargin,
                  inheritParentColumns: true,
                  dragPause: Duration(seconds: 3),
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  debugPrint('SUB-GRID 1 DROP: ${data.id} at (${node.x}, ${node.y})');
                  return _buildSubGridItem(data.id, Colors.green, () => _removeFromSubGrid1(data.id));
                },
                background: AutoGridBackground(
                  column: _subController1.options.column,
                  margin: subMargin,
                  lineColor: Colors.green.shade200,
                  cellColor: Colors.green.shade50,
                ),
                children: _subController1.nodes.map((node) {
                  return AutoGridItem.fromNode(
                    node: node,
                    child: _buildSubGridItem(
                      node.id,
                      Colors.green,
                      () => _removeFromSubGrid1(node.id),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNestedGrid2() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.shade100,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.shade300),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SingleChildScrollView(
          child: ListenableBuilder(
            listenable: _subController2,
            builder: (context, _) {
              return AutoGrid(
                id: 'sub2',
                controller: _subController2,
                options: const AutoGridOptions(
                  margin: subMargin,
                  inheritParentColumns: true,
                  dragPause: Duration(seconds: 3),
                ),
                acceptExternalDrag: true,
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  debugPrint('SUB-GRID 2 DROP: ${data.id} at (${node.x}, ${node.y})');
                  return _buildSubGridItem(data.id, Colors.blue, () => _removeFromSubGrid2(data.id));
                },
                background: AutoGridBackground(
                  column: _subController2.options.column,
                  margin: subMargin,
                  lineColor: Colors.blue.shade200,
                  cellColor: Colors.blue.shade50,
                ),
                children: _subController2.nodes.map((node) {
                  return AutoGridItem.fromNode(
                    node: node,
                    child: _buildSubGridItem(
                      node.id,
                      Colors.blue,
                      () => _removeFromSubGrid2(node.id),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSubGridItem(
    String id,
    MaterialColor color,
    VoidCallback onRemove,
  ) {
    final shortId = id.split('-').last;
    return Container(
      decoration: BoxDecoration(
        color: color.shade200,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.shade400),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              shortId,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color.shade800,
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.close,
                  size: 12,
                  color: color.shade700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _removeFromSubGrid1(String id) {
    _subController1.removeWidget(id);
    setState(() {});
  }

  void _removeFromSubGrid2(String id) {
    _subController2.removeWidget(id);
    setState(() {});
  }
}
