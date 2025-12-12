import 'package:flutter/material.dart';
import 'examples/inter_grid_example.dart';
import 'examples/nested_grid_example.dart';
import 'examples/size_to_content_example.dart';
import 'pages/basic_demo.dart';
import 'pages/large_grid_demo.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const ExampleSelector(),
    );
  }
}

class ExampleSelector extends StatelessWidget {
  const ExampleSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Examples'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ExampleCard(
            title: 'Basic Demo',
            description: 'Full-featured demo with drag, resize, save/load, and responsive columns.',
            icon: Icons.grid_view,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BasicDemo()),
            ),
          ),
          _ExampleCard(
            title: 'Large Grid (200 cols)',
            description: '200-column grid with 20×20 default widgets. Scrollable in both directions.',
            icon: Icons.grid_on,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LargeGridDemo()),
            ),
          ),
          _ExampleCard(
            title: 'Nested Grids',
            description: 'Demonstrates nested sub-grids inside parent grid items.',
            icon: Icons.layers,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NestedGridExample()),
            ),
          ),
          _ExampleCard(
            title: 'Size to Content',
            description: 'Parent items auto-resize based on nested grid content.',
            icon: Icons.height,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SizeToContentExample()),
            ),
          ),
          _ExampleCard(
            title: 'Inter-Grid Transfer',
            description: 'Drag items between two separate grids.',
            icon: Icons.swap_horiz,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InterGridExample()),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;

  const _ExampleCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          icon,
          color: enabled ? Theme.of(context).primaryColor : Colors.grey,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: enabled ? null : Colors.grey,
          ),
        ),
        subtitle: Text(
          description,
          style: TextStyle(color: enabled ? null : Colors.grey),
        ),
        trailing: enabled
            ? const Icon(Icons.chevron_right)
            : const Icon(Icons.lock_outline, color: Colors.grey),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
