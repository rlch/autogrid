import 'package:flutter/material.dart';
import 'package:autogrid/autogrid.dart';

class LargeGridDemo extends StatefulWidget {
  const LargeGridDemo({super.key});

  @override
  State<LargeGridDemo> createState() => _LargeGridDemoState();
}

class _LargeGridDemoState extends State<LargeGridDemo> {
  late AutoGridController _controller;

  int _widgetCount = 0;
  static const int columns = 200;
  static const double cellSize = 20.0;

  @override
  void initState() {
    super.initState();
    _controller = AutoGridController(
      options: AutoGridOptions(
        column: columns,
        cellHeight: cellSize,
        margin: 2,
        float: false,
      ),
    );
    _addInitialWidgets();
  }

  void _addInitialWidgets() {
    _controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 20, h: 20);
    _controller.addWidget(id: 'widget-2', x: 20, y: 0, w: 20, h: 20);
    _controller.addWidget(id: 'widget-3', x: 40, y: 0, w: 20, h: 20);
    _controller.addWidget(id: 'widget-4', x: 60, y: 0, w: 20, h: 20);
    _controller.addWidget(id: 'widget-5', x: 0, y: 20, w: 20, h: 20);
    _controller.addWidget(id: 'widget-6', x: 20, y: 20, w: 20, h: 20);
    _widgetCount = 6;
  }

  void _addWidget() {
    _widgetCount++;
    _controller.addWidget(
      id: 'widget-$_widgetCount',
      w: 20,
      h: 20,
      autoPosition: true,
    );
    setState(() {});
  }

  void _clearAll() {
    _controller.removeAll();
    _widgetCount = 0;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Large Grid Demo (200 columns, 20x20 widgets)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addWidget,
            tooltip: 'Add Widget',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _clearAll,
            tooltip: 'Clear All',
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final gridWidth = columns * cellSize;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 8),
                    color: Colors.grey.shade200,
                    child: Text(
                      'Grid: ${gridWidth.toInt()}px × ${_controller.rowCount * cellSize.toInt()}px | '
                      'Columns: $columns | Cell: ${cellSize.toInt()}px | '
                      'Widgets: ${_controller.nodes.length}',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                    ),
                  ),
                  SizedBox(
                    width: gridWidth,
                    child: AutoGrid(
                      controller: _controller,
                      options: AutoGridOptions(
                        column: columns,
                        cellHeight: cellSize,
                        margin: 2,
                        float: false,
                      ),
                      draggable: true,
                      resizable: true,
                      background: AutoGridBackground(
                        column: columns,
                        cellHeight: cellSize,
                        margin: 2,
                        lineColor: Colors.grey.shade300,
                        cellColor: Colors.grey.shade100,
                      ),
                      children: _controller.nodes.map((node) {
                        return AutoGridItem.fromNode(
                          node: node,
                          child: _buildWidgetContent(node),
                        );
                      }).toList(),
                      onItemMoved: (node) {},
                      onItemResized: (node) {},
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWidgetContent(AutoGridNode node) {
    final colors = <MaterialColor>[
      Colors.blue, Colors.green, Colors.orange, Colors.purple,
      Colors.red, Colors.teal, Colors.pink, Colors.indigo,
    ];

    final index = int.tryParse(node.id.split('-').last) ?? node.id.hashCode;
    final color = colors[index.abs() % colors.length];

    return Container(
      decoration: BoxDecoration(
        color: color.shade100,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.shade300),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 2, offset: const Offset(0, 1))],
      ),
      padding: const EdgeInsets.all(4),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  node.id,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color.shade800, fontSize: 10),
                  overflow: TextOverflow.ellipsis,
                ),
                Text('${node.w}×${node.h}',
                    style: TextStyle(fontSize: 9, color: color.shade700)),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              icon: Icon(Icons.close, size: 12, color: color.shade800),
              onPressed: () {
                _controller.removeWidget(node.id);
                setState(() {});
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              iconSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
