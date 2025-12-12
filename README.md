# AutoGrid for Flutter

A Flutter drag-and-drop grid layout library for building dashboard layouts.

> **Note:** This package is based on [gridstack.js](https://gridstackjs.com/), ported to pure Dart/Flutter with small variations and improvements for the Flutter ecosystem.

## Features

- **Drag & Drop**: Move widgets around the grid with smooth animations
- **Touch Support**: Works on mobile devices out of the box
- **Resizable Widgets**: Resize widgets from the corner handle
- **Auto-positioning**: Automatically find empty space for new widgets
- **Collision Detection**: Widgets push others out of the way
- **Responsive**: Support for different column counts
- **Layout Caching**: Preserve layouts when changing column counts
- **Float Mode**: Allow gaps in the grid
- **Constraints**: Min/max width and height per widget
- **External Drag**: Drag items from outside the grid
- **Sub-grids**: Nested grids, rows, and columns
- **Serialization**: Save/load layouts to JSON
- **Grid Background**: Visual grid lines and patterns

## Architecture

The package is organized in two layers:

### Core Layer (Pure Dart)
- `AutoGridEngine`: Layout calculations, collision detection, packing
- `AutoGridNode`: Widget state (position, size, constraints)
- `AutoGridOptions`: Grid configuration
- `AutoGridUtils`: Utility functions for geometry

### Flutter Layer
- `AutoGrid`: Main widget
- `AutoGridItem`: Individual grid item
- `AutoGridController`: Programmatic control
- `AutoGridBackground`: Grid line backgrounds
- `AutoGridDraggable`: External drag source
- `AutoGridRow/Column/Split`: Sub-grid layouts
- `AutoGridResponsive`: Responsive breakpoints

## Usage

```dart
import 'package:autogrid/autogrid.dart';

class MyDashboard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AutoGrid(
      options: const AutoGridOptions(
        column: 12,
        cellHeight: 80,
        margin: 10,
      ),
      children: [
        AutoGridItem(
          id: 'widget-1',
          x: 0, y: 0,
          w: 4, h: 2,
          child: MyWidgetContent(),
        ),
        AutoGridItem(
          id: 'widget-2',
          x: 4, y: 0,
          w: 4, h: 3,
          child: AnotherWidget(),
        ),
      ],
      onItemMoved: (node) {
        print('Widget ${node.id} moved to (${node.x}, ${node.y})');
      },
      onItemResized: (node) {
        print('Widget ${node.id} resized to ${node.w}x${node.h}');
      },
    );
  }
}
```

### Using a Controller

```dart
class DashboardState extends State<Dashboard> {
  final controller = AutoGridController(
    options: const AutoGridOptions(column: 12),
  );

  void addWidget() {
    controller.addWidget(
      id: 'new-widget',
      w: 3,
      h: 2,
      autoPosition: true,
    );
  }

  void removeWidget(String id) {
    controller.removeWidget(id);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return AutoGrid(
          controller: controller,
          children: controller.nodes.map((node) {
            return AutoGridItem.fromNode(
              node: node,
              child: buildContent(node),
            );
          }).toList(),
        );
      },
    );
  }
}
```

### External Drag (Drag from Outside)

```dart
// In your sidebar or toolbar:
AutoGridDraggable(
  data: AutoGridDragData(
    id: 'new-widget',
    w: 3,
    h: 2,
  ),
  feedback: MyWidgetPreview(),
  child: DraggableButton(),
)

// In your grid:
AutoGrid(
  acceptExternalDrag: true,
  onExternalDrop: (data, node) {
    // Return widget to add, or null to reject
    return MyNewWidget(data: data.extra);
  },
  children: [...],
)
```

### Grid Background

```dart
AutoGrid(
  background: AutoGridBackground(
    column: 12,
    cellHeight: 80,
    margin: 10,
    lineColor: Colors.grey.shade300,
    cellColor: Colors.grey.shade50,
  ),
  children: [...],
)

// Or dotted pattern:
AutoGrid(
  background: AutoGridDottedBackground(
    column: 12,
    cellHeight: 80,
    margin: 10,
    dotColor: Colors.grey.shade400,
    dotSize: 4,
  ),
  children: [...],
)
```

### Sub-grids (Rows & Columns)

```dart
// Horizontal row layout
AutoGridRow(
  gap: 8,
  widths: [1, 2, 1], // Proportional widths
  children: [
    WidgetA(),
    WidgetB(),
    WidgetC(),
  ],
)

// Vertical column layout
AutoGridColumn(
  gap: 8,
  heights: [1, 2, 1], // Proportional heights
  children: [
    WidgetA(),
    WidgetB(),
    WidgetC(),
  ],
)

// Split layout
AutoGridSplit(
  horizontal: true,
  ratio: 0.3, // First child gets 30%
  first: Sidebar(),
  second: MainContent(),
)
```

### Serialization (Save/Load)

```dart
// Save current layout
final layout = controller.save();  // List<Map<String, dynamic>>
final json = controller.toJson();  // String

// Load layout
controller.load(layout);
controller.fromJson(json);
```

### Responsive Grid

```dart
AutoGridResponsive(
  breakpoints: {
    600: 1,   // 1 column below 600px
    900: 2,   // 2 columns below 900px
    1200: 3,  // 3 columns below 1200px
  },
  defaultColumn: 12,  // 12 columns above 1200px
  children: [...],
)
```

## Options

### AutoGridOptions

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `column` | int | 12 | Number of columns |
| `cellHeight` | double? | null (auto) | Height of each cell in pixels |
| `margin` | double | 10.0 | Gap between widgets |
| `float` | bool | false | Allow gaps in the grid |
| `staticGrid` | bool | false | Disable drag/resize |
| `minRow` | int | 0 | Minimum number of rows |
| `maxRow` | int | 0 | Maximum rows (0 = unlimited) |
| `animationDuration` | Duration | 300ms | Animation duration |

### AutoGridNode Properties

| Property | Type | Description |
|----------|------|-------------|
| `id` | String | Unique identifier |
| `x`, `y` | int | Position in grid units |
| `w`, `h` | int | Size in grid units |
| `minW`, `maxW` | int? | Width constraints |
| `minH`, `maxH` | int? | Height constraints |
| `locked` | bool | Prevent all interactions |
| `noMove` | bool | Prevent dragging |
| `noResize` | bool | Prevent resizing |
| `autoPosition` | bool | Find empty space on add |

## API Reference

### AutoGridController

```dart
// Add a widget
controller.addWidget(id: 'id', w: 2, h: 2, autoPosition: true);

// Remove a widget
controller.removeWidget('id');

// Update position/size
controller.updateWidget('id', x: 2, y: 3, w: 4, h: 2);

// Compact the grid
controller.compact();

// Change columns
controller.setColumn(6);

// Batch updates
controller.batchUpdate();
// ... multiple operations ...
controller.commit();

// Serialization
final json = controller.toJson();
controller.fromJson(json);
```

### Events

AutoGrid provides a comprehensive event system via streams on the controller:

```dart
// Listen to all events
controller.events.listen((event) {
  print('Event: $event');
});

// Listen to specific event types
controller.onAdded.listen((event) {
  print('Added: ${event.nodes.map((n) => n.id)}');
});

controller.onRemoved.listen((event) {
  print('Removed: ${event.nodes.map((n) => n.id)}');
});

controller.onChangeEvent.listen((event) {
  print('Changed: ${event.nodes.map((n) => n.id)}');
});

controller.onDragStart.listen((event) {
  print('Drag started: ${event.node.id}');
});

controller.onDrag.listen((event) {
  print('Dragging: ${event.node.id} at (${event.node.x}, ${event.node.y})');
});

controller.onDragStop.listen((event) {
  print('Drag stopped: ${event.node.id}');
});

controller.onResizeStart.listen((event) {
  print('Resize started: ${event.node.id}');
});

controller.onResize.listen((event) {
  print('Resizing: ${event.node.id} to ${event.node.w}x${event.node.h}');
});

controller.onResizeStop.listen((event) {
  print('Resize stopped: ${event.node.id}');
});

controller.onDropped.listen((event) {
  print('Dropped: ${event.newNode.id}');
  if (event.previousNode != null) {
    print('  from grid with node: ${event.previousNode!.id}');
  }
});
```

#### Event Types

| Event Type | Description |
|------------|-------------|
| `AutoGridAddedEvent` | Widgets added to the grid |
| `AutoGridRemovedEvent` | Widgets removed from the grid |
| `AutoGridChangeEvent` | Widget positions/sizes changed |
| `AutoGridDragStartEvent` | Drag operation started |
| `AutoGridDragEvent` | Widget being dragged |
| `AutoGridDragStopEvent` | Drag operation ended |
| `AutoGridResizeStartEvent` | Resize operation started |
| `AutoGridResizeEvent` | Widget being resized |
| `AutoGridResizeStopEvent` | Resize operation ended |
| `AutoGridDroppedEvent` | External widget dropped onto grid |
| `AutoGridDisableEvent` | Grid disabled (staticGrid=true) |
| `AutoGridEnableEvent` | Grid enabled (staticGrid=false) |

## Example

See the [example](example/) directory for a complete demo application demonstrating:
- Basic drag and drop
- External drag from sidebar
- Sub-grid layouts (rows/columns)
- Save/load functionality
- Grid background

## Differences from gridstack.js

- Pure Flutter implementation (no JS interop)
- Uses Flutter's gesture system for drag/drop
- Animations via Flutter's AnimatedPositioned
- Touch support built-in via Flutter gestures

## Acknowledgements

This package is a Flutter port of [gridstack.js](https://github.com/gridstack/gridstack.js), an excellent JavaScript library for dashboard layouts. The core algorithms and API design are inspired by the original project.

## License

MIT - see LICENSE file
