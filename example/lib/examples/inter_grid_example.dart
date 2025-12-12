import 'package:flutter/material.dart';
import 'package:autogrid/autogrid.dart';

/// Example demonstrating inter-grid drag transfer
/// Items can be dragged between two grids
class InterGridExample extends StatefulWidget {
  const InterGridExample({super.key});

  @override
  State<InterGridExample> createState() => _InterGridExampleState();
}

class _InterGridExampleState extends State<InterGridExample> {
  late AutoGridController _gridAController;
  late AutoGridController _gridBController;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    _gridAController = AutoGridController(
      options: const AutoGridOptions(column: 4, margin: 8),
      initialNodes: [
        AutoGridNode(id: 'a1', x: 0, y: 0, w: 1, h: 1),
        AutoGridNode(id: 'a2', x: 1, y: 0, w: 1, h: 1),
        AutoGridNode(id: 'a3', x: 2, y: 0, w: 2, h: 1),
        AutoGridNode(id: 'a4', x: 0, y: 1, w: 1, h: 2),
      ],
    );

    _gridBController = AutoGridController(
      options: const AutoGridOptions(column: 4, margin: 8),
      initialNodes: [
        AutoGridNode(id: 'b1', x: 0, y: 0, w: 2, h: 1),
        AutoGridNode(id: 'b2', x: 2, y: 0, w: 1, h: 1),
      ],
    );
  }

  @override
  void dispose() {
    _gridAController.dispose();
    _gridBController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inter-Grid Transfer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _gridAController.dispose();
              _gridBController.dispose();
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _buildGridA()),
                const SizedBox(width: 16),
                Expanded(child: _buildGridB()),
              ],
            ),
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
              'Inter-Grid Drag Transfer',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              '• Drag items within either grid to rearrange\n'
              '• Drag items FROM Grid A TO Grid B (and vice versa)\n'
              '• Items are removed from source and added to target\n'
              '• Both grids have acceptWidgets: true (default)',
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text('Grid A items: ${_gridAController.nodes.length}'),
                const SizedBox(width: 24),
                Text('Grid B items: ${_gridBController.nodes.length}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridA() {
    return ListenableBuilder(
      listenable: _gridAController,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade200,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                ),
                child: Text(
                  'Grid A (${_gridAController.nodes.length} items)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
              ),
              AutoGrid(
                id: 'grid-a',
                controller: _gridAController,
                options: const AutoGridOptions(column: 4, margin: 8, minRow: 3),
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  setState(() {});
                  return _buildItem(data.id, Colors.green);
                },
                onItemMoved: (_) => setState(() {}),
                children: _gridAController.nodes.map((node) {
                  return AutoGridItem.fromNode(
                    node: node,
                    child: _buildItem(node.id, Colors.green),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGridB() {
    return ListenableBuilder(
      listenable: _gridBController,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade200,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(7)),
                ),
                child: Text(
                  'Grid B (${_gridBController.nodes.length} items)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
              ),
              AutoGrid(
                id: 'grid-b',
                controller: _gridBController,
                options: const AutoGridOptions(column: 4, margin: 8, minRow: 3),
                acceptWidgets: true,
                onExternalDrop: (data, node) {
                  setState(() {});
                  return _buildItem(data.id, Colors.blue);
                },
                onItemMoved: (_) => setState(() {}),
                children: _gridBController.nodes.map((node) {
                  return AutoGridItem.fromNode(
                    node: node,
                    child: _buildItem(node.id, Colors.blue),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItem(String id, MaterialColor color) {
    return Container(
      decoration: BoxDecoration(
        color: color.shade200,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.shade400),
      ),
      child: Center(
        child: Text(
          id,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color.shade800,
          ),
        ),
      ),
    );
  }
}
