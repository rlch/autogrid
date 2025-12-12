// AutoGrid event types - matches autogrid.js event system
// Ported from autogrid.js v12.4.0

import 'types.dart';

/// All possible AutoGrid event types
enum AutoGridEventType {
  /// Fired when widgets are added to the grid
  added,

  /// Fired when widget positions/sizes change (after drag/resize/api)
  change,

  /// Fired when grid is disabled (staticGrid becomes true)
  disable,

  /// Fired during widget drag
  drag,

  /// Fired when widget drag starts
  dragStart,

  /// Fired when widget drag ends
  dragStop,

  /// Fired when external widget is dropped onto grid
  dropped,

  /// Fired when grid is enabled (staticGrid becomes false)
  enable,

  /// Fired when widgets are removed from the grid
  removed,

  /// Fired during widget resize
  resize,

  /// Fired when widget resize starts
  resizeStart,

  /// Fired when widget resize ends
  resizeStop,
}

/// Base class for all AutoGrid events
sealed class AutoGridEvent {
  /// The type of event
  AutoGridEventType get type;

  const AutoGridEvent();
}

/// Event fired when widgets are added to the grid
class AutoGridAddedEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.added;

  /// The nodes that were added
  final List<AutoGridNode> nodes;

  const AutoGridAddedEvent(this.nodes);

  @override
  String toString() => 'AutoGridAddedEvent(nodes: ${nodes.length})';
}

/// Event fired when widgets are removed from the grid
class AutoGridRemovedEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.removed;

  /// The nodes that were removed
  final List<AutoGridNode> nodes;

  const AutoGridRemovedEvent(this.nodes);

  @override
  String toString() => 'AutoGridRemovedEvent(nodes: ${nodes.length})';
}

/// Event fired when widget positions/sizes change
class AutoGridChangeEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.change;

  /// The nodes that changed
  final List<AutoGridNode> nodes;

  const AutoGridChangeEvent(this.nodes);

  @override
  String toString() => 'AutoGridChangeEvent(nodes: ${nodes.length})';
}

/// Event fired when grid is disabled
class AutoGridDisableEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.disable;

  const AutoGridDisableEvent();

  @override
  String toString() => 'AutoGridDisableEvent()';
}

/// Event fired when grid is enabled
class AutoGridEnableEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.enable;

  const AutoGridEnableEvent();

  @override
  String toString() => 'AutoGridEnableEvent()';
}

/// Event fired when widget drag starts
class AutoGridDragStartEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.dragStart;

  /// The node being dragged
  final AutoGridNode node;

  const AutoGridDragStartEvent(this.node);

  @override
  String toString() => 'AutoGridDragStartEvent(node: ${node.id})';
}

/// Event fired during widget drag
class AutoGridDragEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.drag;

  /// The node being dragged
  final AutoGridNode node;

  const AutoGridDragEvent(this.node);

  @override
  String toString() => 'AutoGridDragEvent(node: ${node.id})';
}

/// Event fired when widget drag ends
class AutoGridDragStopEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.dragStop;

  /// The node that was dragged
  final AutoGridNode node;

  const AutoGridDragStopEvent(this.node);

  @override
  String toString() => 'AutoGridDragStopEvent(node: ${node.id})';
}

/// Event fired when widget resize starts
class AutoGridResizeStartEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.resizeStart;

  /// The node being resized
  final AutoGridNode node;

  const AutoGridResizeStartEvent(this.node);

  @override
  String toString() => 'AutoGridResizeStartEvent(node: ${node.id})';
}

/// Event fired during widget resize
class AutoGridResizeEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.resize;

  /// The node being resized
  final AutoGridNode node;

  const AutoGridResizeEvent(this.node);

  @override
  String toString() => 'AutoGridResizeEvent(node: ${node.id})';
}

/// Event fired when widget resize ends
class AutoGridResizeStopEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.resizeStop;

  /// The node that was resized
  final AutoGridNode node;

  const AutoGridResizeStopEvent(this.node);

  @override
  String toString() => 'AutoGridResizeStopEvent(node: ${node.id})';
}

/// Event fired when an external widget is dropped onto the grid
class AutoGridDroppedEvent extends AutoGridEvent {
  @override
  AutoGridEventType get type => AutoGridEventType.dropped;

  /// The previous node state (from source grid, if inter-grid drag)
  final AutoGridNode? previousNode;

  /// The new node in this grid
  final AutoGridNode newNode;

  const AutoGridDroppedEvent({
    this.previousNode,
    required this.newNode,
  });

  @override
  String toString() =>
      'AutoGridDroppedEvent(previousNode: ${previousNode?.id}, newNode: ${newNode.id})';
}

/// Callback type for AutoGrid events
typedef AutoGridEventCallback = void Function(AutoGridEvent event);

/// Typed callback for specific event types
typedef AutoGridAddedCallback = void Function(AutoGridAddedEvent event);
typedef AutoGridRemovedCallback = void Function(AutoGridRemovedEvent event);
typedef AutoGridChangeCallback = void Function(AutoGridChangeEvent event);
typedef AutoGridDragStartCallback = void Function(AutoGridDragStartEvent event);
typedef AutoGridDragCallback = void Function(AutoGridDragEvent event);
typedef AutoGridDragStopCallback = void Function(AutoGridDragStopEvent event);
typedef AutoGridResizeStartCallback = void Function(AutoGridResizeStartEvent event);
typedef AutoGridResizeCallback = void Function(AutoGridResizeEvent event);
typedef AutoGridResizeStopCallback = void Function(AutoGridResizeStopEvent event);
typedef AutoGridDroppedCallback = void Function(AutoGridDroppedEvent event);
typedef AutoGridDisableCallback = void Function(AutoGridDisableEvent event);
typedef AutoGridEnableCallback = void Function(AutoGridEnableEvent event);
