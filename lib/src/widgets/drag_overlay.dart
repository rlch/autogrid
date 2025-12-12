import 'package:flutter/material.dart';

/// Coordinates drag visuals across multiple AutoGrid widgets.
///
/// Wrap your widget tree containing multiple AutoGrids with this widget
/// to enable smooth inter-grid transfers. Without this wrapper, drag
/// feedback will be clipped to individual grid bounds.
///
/// ```dart
/// AutoGridDragOverlay(
///   child: Row(
///     children: [
///       AutoGrid(id: 'grid-a', ...),
///       AutoGrid(id: 'grid-b', ...),
///     ],
///   ),
/// )
/// ```
class AutoGridDragOverlay extends StatefulWidget {
  final Widget child;

  const AutoGridDragOverlay({
    super.key,
    required this.child,
  });

  /// Find the nearest [AutoGridDragOverlayState] in the widget tree.
  /// Returns null if not wrapped in a AutoGridDragOverlay.
  static AutoGridDragOverlayState? maybeOf(BuildContext context) {
    return context.findAncestorStateOfType<AutoGridDragOverlayState>();
  }

  @override
  State<AutoGridDragOverlay> createState() => AutoGridDragOverlayState();
}

class AutoGridDragOverlayState extends State<AutoGridDragOverlay> {
  /// The currently dragging item's data (null when not dragging)
  DragOverlayData? _activeDrag;

  /// Whether an inter-grid drag is active
  bool get isDragging => _activeDrag != null;

  /// Get the active drag data (for target grids to check)
  DragOverlayData? get activeDrag => _activeDrag;

  /// Called when a grid item starts being dragged.
  /// The source grid should call this to register the drag.
  void startDrag({
    required String itemId,
    required String? sourceGridId,
    required Size itemSize,
    required Widget child,
  }) {
    setState(() {
      _activeDrag = DragOverlayData(
        itemId: itemId,
        sourceGridId: sourceGridId,
        itemSize: itemSize,
        child: child,
      );
    });
  }

  /// Called when drag ends (whether dropped or cancelled).
  void endDrag() {
    setState(() {
      _activeDrag = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _AutoGridDragScope(
      state: this,
      child: widget.child,
    );
  }
}

/// Data about the currently dragged item
class DragOverlayData {
  final String itemId;
  final String? sourceGridId;
  final Size itemSize;
  final Widget child;

  const DragOverlayData({
    required this.itemId,
    required this.sourceGridId,
    required this.itemSize,
    required this.child,
  });
}

/// InheritedWidget to provide drag overlay state down the tree
class _AutoGridDragScope extends InheritedWidget {
  final AutoGridDragOverlayState state;

  const _AutoGridDragScope({
    required this.state,
    required super.child,
  });

  @override
  bool updateShouldNotify(_AutoGridDragScope oldWidget) {
    return state._activeDrag != oldWidget.state._activeDrag;
  }
}
