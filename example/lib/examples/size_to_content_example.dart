import 'package:flutter/material.dart';
import 'package:autogrid/autogrid.dart';

/// Example demonstrating sizeToContent for nested grids
/// Parent items automatically resize based on nested grid content height
class SizeToContentExample extends StatefulWidget {
  const SizeToContentExample({super.key});

  @override
  State<SizeToContentExample> createState() => _SizeToContentExampleState();
}

class _SizeToContentExampleState extends State<SizeToContentExample> {
  late AutoGridController _mainController;
  late AutoGridController _subController;

  static const double mainMargin = 8;
  static const double subMargin = 4;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _mainController = AutoGridController(
      options: const AutoGridOptions(
        column: 12,
        margin: mainMargin,
      ),
    );

    _subController = AutoGridController(
      options: const AutoGridOptions(
        column: 4,
        margin: subMargin,
      ),
    );

    // Add initial items to sub-grid (2 rows)
    _subController.addWidget(id: 's-0', x: 0, y: 0, w: 1, h: 1);
    _subController.addWidget(id: 's-1', x: 1, y: 0, w: 1, h: 1);
    _subController.addWidget(id: 's-2', x: 2, y: 0, w: 1, h: 1);
    _subController.addWidget(id: 's-3', x: 3, y: 0, w: 1, h: 1);
    _subController.addWidget(id: 's-4', x: 0, y: 1, w: 2, h: 1);
  }

  @override
  void dispose() {
    _mainController.dispose();
    _subController.dispose();
    super.dispose();
  }

  void _addWidgetToSubGrid() {
    final id = 's-${_subController.nodes.length}';
    _subController.addWidget(id: id, w: 1, h: 1, autoPosition: true);
    setState(() {});
  }

  void _removeLastWidget() {
    if (_subController.nodes.isNotEmpty) {
      _subController.removeWidget(_subController.nodes.last.id);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Size To Content'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _mainController.dispose();
              _subController.dispose();
              _initControllers();
              setState(() {});
            },
            tooltip: 'Reset',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 16),
            _buildMainGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Size To Content Demo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'The green nested grid container automatically resizes when items are added or removed.\n'
              'Current sub-grid rows: ${_subController.rowCount}',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: _addWidgetToSubGrid,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Item'),
                ),
                ElevatedButton.icon(
                  onPressed: _removeLastWidget,
                  icon: const Icon(Icons.remove, size: 16),
                  label: const Text('Remove Item'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainGrid() {
    return ListenableBuilder(
      listenable: Listenable.merge([_mainController, _subController]),
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.yellow.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.yellow.shade300),
          ),
          child: AutoGrid(
            controller: _mainController,
            options: const AutoGridOptions(
              column: 12,
              margin: mainMargin,
              minRow: 6,
            ),
            background: AutoGridBackground(
              column: 12,
              margin: mainMargin,
              lineColor: Colors.yellow.shade300,
              cellColor: Colors.yellow.shade50,
            ),
            children: [
              // Regular item (fixed size)
              AutoGridItem(
                id: 'regular',
                x: 0,
                y: 0,
                w: 3,
                h: 2,
                child: _buildRegularItem('Fixed Size Item'),
              ),
              // Nested grid with sizeToContent
              AutoGridItem(
                id: 'nested-auto',
                x: 3,
                y: 0,
                w: 6,
                h: 3, // Initial height, will be auto-adjusted
                child: _buildNestedGridWithSizeToContent(),
              ),
              // Another regular item
              AutoGridItem(
                id: 'regular-2',
                x: 9,
                y: 0,
                w: 3,
                h: 2,
                child: _buildRegularItem('Another Item'),
              ),
            ],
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

  Widget _buildNestedGridWithSizeToContent() {
    const headerHeight = 32.0;

    return AutoGridSizeToContent(
      parentController: _mainController,
      parentItemId: 'nested-auto',
      subGridController: _subController,
      headerHeight: headerHeight,
      maxHeight: 8, // Max 8 parent grid cells
      child: Container(
        decoration: BoxDecoration(
          color: Colors.green.shade100,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.green.shade300),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              height: headerHeight,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green.shade200,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(5)),
              ),
              child: Row(
                children: [
                  Icon(Icons.drag_indicator,
                      size: 16, color: Colors.green.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Auto-sizing Grid (${_subController.rowCount} rows)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.green.shade800,
                    ),
                  ),
                ],
              ),
            ),
            // Sub-grid content (scrollable when exceeds container)
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(5)),
                child: SingleChildScrollView(
                  child: AutoGrid(
                    controller: _subController,
                    options: const AutoGridOptions(
                      column: 4,
                      margin: subMargin,
                    ),
                    background: AutoGridBackground(
                      column: 4,
                      margin: subMargin,
                      lineColor: Colors.green.shade200,
                      cellColor: Colors.green.shade50,
                    ),
                    children: _subController.nodes.map((node) {
                      return AutoGridItem.fromNode(
                        node: node,
                        child: _buildSubGridItem(node.id),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubGridItem(String id) {
    final shortId = id.split('-').last;
    return Container(
      decoration: BoxDecoration(
        color: Colors.green.shade200,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.green.shade400),
      ),
      child: Center(
        child: Text(
          shortId,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green.shade800,
          ),
        ),
      ),
    );
  }
}
