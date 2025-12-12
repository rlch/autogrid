import 'package:flutter/material.dart';
import 'package:autogrid/autogrid.dart';

class BasicDemo extends StatefulWidget {
  const BasicDemo({super.key});

  @override
  State<BasicDemo> createState() => _BasicDemoState();
}

class _BasicDemoState extends State<BasicDemo> {
  late AutoGridController _controller;

  int _widgetCount = 0;
  String? _savedLayout;

  // Fixed cell size - grid columns adjust, not cell size
  static const double cellSize = 80.0;

  // Settings
  ColumnLayoutMode _layoutMode = ColumnLayoutMode.moveScale;
  CompactMode _compactMode = CompactMode.compact;
  bool _float = false;
  bool _draggable = true;
  bool _resizable = true;

  @override
  void initState() {
    super.initState();
    _controller = AutoGridController(
      options: AutoGridOptions(
        column: 12,
        cellHeight: cellSize,
        margin: 8,
        float: _float,
      ),
    );
    _addInitialWidgets();
  }

  void _addInitialWidgets() {
    _controller.addWidget(id: 'widget-1', x: 0, y: 0, w: 4, h: 2);
    _controller.addWidget(id: 'widget-2', x: 4, y: 0, w: 4, h: 3);
    _controller.addWidget(id: 'widget-3', x: 8, y: 0, w: 4, h: 2);
    _controller.addWidget(id: 'widget-4', x: 0, y: 2, w: 4, h: 2);
    _widgetCount = 4;
  }

  void _addWidget() {
    _widgetCount++;
    _controller.addWidget(
      id: 'widget-$_widgetCount',
      w: 3,
      h: 2,
      autoPosition: true,
    );
    setState(() {});
  }

  void _compact() {
    _controller.compact(_compactMode);
  }

  void _setFloat(bool value) {
    setState(() {
      _float = value;
      _controller.setFloat(value);
    });
  }

  void _saveLayout() {
    _savedLayout = _controller.toJson();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${_controller.nodes.length} widgets'),
        action: SnackBarAction(
          label: 'VIEW',
          onPressed: () => _showJsonDialog(_savedLayout!),
        ),
      ),
    );
  }

  void _showJsonDialog(String json) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Saved Layout'),
        content: SingleChildScrollView(
          child: SelectableText(json),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  void _loadLayout() {
    if (_savedLayout == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No saved layout')),
      );
      return;
    }
    _controller.fromJson(_savedLayout!);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Layout restored')),
    );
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
        title: const Text('Basic Demo'),
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return Row(
            children: [
              _buildSettingsSidebar(),
              Expanded(
                child: Column(
                  children: [
                    _buildToolbar(),
                    Expanded(child: _buildGridArea()),
                  ],
                ),
              ),
              _buildDraggableSidebar(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text('Grid', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(width: 16),
            IconButton(
              icon: const Icon(Icons.save_outlined, size: 20),
              onPressed: _saveLayout,
              tooltip: 'Save Layout',
            ),
            IconButton(
              icon: const Icon(Icons.restore, size: 20),
              onPressed: _loadLayout,
              tooltip: 'Load Layout',
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: _clearAll,
              tooltip: 'Clear All',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsSidebar() {
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(right: BorderSide(color: Colors.grey.shade300)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader('Grid Settings'),
            const SizedBox(height: 12),
            _buildInfoRow('Cell Size', '${cellSize.toInt()}px (fixed)'),
            _buildInfoRow('Current Columns', '${_controller.column}'),

            const SizedBox(height: 16),
            _buildSectionHeader('Column Layout Mode'),
            const SizedBox(height: 8),
            _buildLayoutModeDescription(),
            const SizedBox(height: 8),
            ...ColumnLayoutMode.values.map(_buildLayoutModeOption),

            const SizedBox(height: 16),
            _buildSectionHeader('Compact Mode'),
            const SizedBox(height: 8),
            ...CompactMode.values.map(_buildCompactModeOption),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _compact,
              icon: const Icon(Icons.compress, size: 18),
              label: const Text('Compact Now'),
            ),

            const SizedBox(height: 16),
            _buildSectionHeader('Behavior'),
            const SizedBox(height: 8),
            _buildSwitchRow('Float', _float, _setFloat, 'Allow items to float up when space appears'),
            _buildSwitchRow('Draggable', _draggable, (v) => setState(() => _draggable = v), 'Allow dragging items'),
            _buildSwitchRow('Resizable', _resizable, (v) => setState(() => _resizable = v), 'Allow resizing items'),

            const SizedBox(height: 16),
            _buildSectionHeader('Info'),
            const SizedBox(height: 8),
            _buildInfoRow('Widgets', '${_controller.nodes.length}'),
            _buildInfoRow('Rows', '${_controller.rowCount}'),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: Colors.grey.shade700,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildLayoutModeDescription() {
    final descriptions = {
      ColumnLayoutMode.list: 'Items flow sequentially, pushed down if needed',
      ColumnLayoutMode.compact: 'Like list, but fills empty slots by reordering',
      ColumnLayoutMode.moveScale: 'Move position proportionally, shrink only if needed',
      ColumnLayoutMode.move: 'Only move items, keep their sizes',
      ColumnLayoutMode.scale: 'Shrink items only if they don\'t fit',
      ColumnLayoutMode.none: 'No changes unless item doesn\'t fit',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.blue.shade100),
          ),
          child: Text(
            descriptions[_layoutMode]!,
            style: TextStyle(fontSize: 11, color: Colors.blue.shade800),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _applyLayoutMode,
          icon: const Icon(Icons.grid_view, size: 18),
          label: const Text('Apply Layout'),
        ),
      ],
    );
  }

  void _applyLayoutMode() {
    _controller.reLayout(layout: _layoutMode);
    setState(() {});
  }

  Widget _buildLayoutModeOption(ColumnLayoutMode mode) {
    final isSelected = mode == _layoutMode;
    return InkWell(
      onTap: () {
        setState(() => _layoutMode = mode);
        _controller.layoutMode = mode; // Sync with controller
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 18,
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(mode.name, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactModeOption(CompactMode mode) {
    final isSelected = mode == _compactMode;
    return InkWell(
      onTap: () => setState(() => _compactMode = mode),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 18,
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(mode.name, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow(String label, bool value, ValueChanged<bool> onChanged, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const Spacer(),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDraggableSidebar() {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        border: Border(left: BorderSide(color: Colors.grey.shade300)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionHeader('Drag to Grid'),
            const SizedBox(height: 12),
            _buildDraggableWidget('Small', 2, 1, Colors.blue),
            _buildDraggableWidget('Medium', 3, 2, Colors.green),
            _buildDraggableWidget('Large', 4, 3, Colors.orange),
            _buildDraggableWidget('Wide', 6, 2, Colors.purple),
            const Divider(height: 24),
            ElevatedButton.icon(
              onPressed: _addWidget,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Widget'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - 32; // padding
        final columns = (availableWidth / cellSize).floor().clamp(1, 12);

        // Update column if needed
        if (_controller.column != columns) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _controller.setColumn(columns, layout: _layoutMode);
              setState(() {});
            }
          });
        }

        final gridWidth = columns * cellSize;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Info bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(bottom: 8),
                color: Colors.grey.shade200,
                child: Text(
                  'Available: ${availableWidth.toInt()}px | Grid: ${gridWidth.toInt()}px | '
                  'Columns: $columns | Cell: ${cellSize.toInt()}px',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
              ),
              // Centered grid
              Center(
                child: SizedBox(
                  width: gridWidth,
                  child: AutoGrid(
                    controller: _controller,
                    options: AutoGridOptions(
                      column: columns,
                      cellHeight: cellSize,
                      margin: 8,
                      float: _float,
                    ),
                    draggable: _draggable,
                    resizable: _resizable,
                    background: AutoGridBackground(
                      column: columns,
                      cellHeight: cellSize,
                      margin: 8,
                      lineColor: Colors.grey.shade300,
                      cellColor: Colors.grey.shade100,
                    ),
                    onExternalDrop: _onExternalDrop,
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
              ),
            ],
          ),
        );
      },
    );
  }

  Widget? _onExternalDrop(AutoGridDragData data, AutoGridNode node) {
    _widgetCount++;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    final extra = data.extra as Map<String, dynamic>?;
    return _buildWidgetContent(node, extra: extra);
  }

  Widget _buildDraggableWidget(String label, int w, int h, MaterialColor color) {
    final preview = Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade300),
      ),
      child: Row(
        children: [
          Icon(Icons.widgets, color: color.shade700, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: TextStyle(color: color.shade800, fontWeight: FontWeight.bold)),
                Text('${w}x$h', style: TextStyle(color: color.shade600, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );

    return AutoGridDraggable(
      data: AutoGridDragData(
        id: 'widget-${_widgetCount + 1}',
        w: w,
        h: h,
        extra: {
          'colorIndex': _getMaterialColorIndex(color),
          'label': label,
        },
      ),
      feedback: SizedBox(width: 150, height: 60, child: preview),
      child: preview,
    );
  }

  int _getMaterialColorIndex(MaterialColor color) {
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red, Colors.teal, Colors.pink, Colors.indigo];
    return colors.indexOf(color);
  }

  MaterialColor _getMaterialColorFromIndex(int index) {
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red, Colors.teal, Colors.pink, Colors.indigo];
    return colors[index.abs() % colors.length];
  }

  Widget _buildWidgetContent(AutoGridNode node, {Map<String, dynamic>? extra}) {
    final colors = <MaterialColor>[
      Colors.blue, Colors.green, Colors.orange, Colors.purple,
      Colors.red, Colors.teal, Colors.pink, Colors.indigo,
    ];

    MaterialColor color;
    if (extra != null) {
      color = _getMaterialColorFromIndex(extra['colorIndex'] as int? ?? 0);
    } else {
      final index = int.tryParse(node.id.split('-').last) ?? node.id.hashCode;
      color = colors[index.abs() % colors.length];
    }

    return Container(
      decoration: BoxDecoration(
        color: color.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.shade300),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(8),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  node.id,
                  style: TextStyle(fontWeight: FontWeight.bold, color: color.shade800, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
                Text('(${node.x}, ${node.y}) ${node.w}×${node.h}',
                    style: TextStyle(fontSize: 10, color: color.shade700)),
              ],
            ),
          ),
          Positioned(
            top: -4,
            right: -4,
            child: IconButton(
              icon: Icon(Icons.close, size: 14, color: color.shade800),
              onPressed: () {
                _controller.removeWidget(node.id);
                setState(() {});
              },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              iconSize: 14,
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
