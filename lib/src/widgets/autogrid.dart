import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../core/types.dart';
import 'autogrid_controller.dart';
import 'autogrid_item.dart';

/// Custom resize handle that uses RawGestureDetector with ImmediateMultiDragGestureRecognizer
/// to win the gesture arena against the parent Draggable.
///
/// Why this works: Both Draggable and this handle use ImmediateMultiDragGestureRecognizer.
/// In Flutter's gesture arena, the innermost widget enters first and wins when using
/// the same recognizer type. This ensures resize gestures are handled here, not by Draggable.
class _ResizeHandle extends StatelessWidget {
  final void Function(DragStartDetails) onResizeStart;
  final void Function(DragUpdateDetails) onResizeUpdate;
  final VoidCallback onResizeEnd;

  const _ResizeHandle({
    required this.onResizeStart,
    required this.onResizeUpdate,
    required this.onResizeEnd,
  });

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        ImmediateMultiDragGestureRecognizer: GestureRecognizerFactoryWithHandlers<ImmediateMultiDragGestureRecognizer>(
          () => ImmediateMultiDragGestureRecognizer(),
          (ImmediateMultiDragGestureRecognizer instance) {
            instance.onStart = (Offset position) {
              onResizeStart(DragStartDetails(globalPosition: position));
              return _ResizeDrag(
                onUpdate: onResizeUpdate,
                onEnd: onResizeEnd,
              );
            };
          },
        ),
      },
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.5),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
          ),
        ),
        child: const Icon(
          Icons.drag_handle,
          size: 14,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Drag object that handles the resize gesture updates and completion.
class _ResizeDrag extends Drag {
  final void Function(DragUpdateDetails) onUpdate;
  final VoidCallback onEnd;

  _ResizeDrag({required this.onUpdate, required this.onEnd});

  @override
  void update(DragUpdateDetails details) {
    onUpdate(details);
  }

  @override
  void end(DragEndDetails details) {
    onEnd();
  }

  @override
  void cancel() {
    onEnd();
  }
}

/// An AnimatedPositioned that delays position changes.
/// Used for nested grid items to prevent jitter during drag operations.
/// When a new position is set, it waits for [delay] before animating to it.
/// If another position change comes in during the delay, it resets the timer.
class _DelayedAnimatedPositioned extends StatefulWidget {
  final Duration delay;
  final Duration duration;
  final Curve curve;
  final double left;
  final double top;
  final double width;
  final double height;
  final Widget child;

  const _DelayedAnimatedPositioned({
    super.key,
    required this.delay,
    required this.duration,
    required this.curve,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.child,
  });

  @override
  State<_DelayedAnimatedPositioned> createState() => _DelayedAnimatedPositionedState();
}

class _DelayedAnimatedPositionedState extends State<_DelayedAnimatedPositioned> {
  Timer? _delayTimer;
  
  // The position we're currently animating to (or at)
  late double _targetLeft;
  late double _targetTop;
  late double _targetWidth;
  late double _targetHeight;
  
  @override
  void initState() {
    super.initState();
    _targetLeft = widget.left;
    _targetTop = widget.top;
    _targetWidth = widget.width;
    _targetHeight = widget.height;
  }

  @override
  void didUpdateWidget(_DelayedAnimatedPositioned oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Check if position changed
    final positionChanged = widget.left != oldWidget.left ||
        widget.top != oldWidget.top ||
        widget.width != oldWidget.width ||
        widget.height != oldWidget.height;
    
    if (positionChanged) {
      // Cancel any pending delayed update
      _delayTimer?.cancel();
      _delayTimer = null;
      
      // If delay is zero, update immediately
      if (widget.delay == Duration.zero) {
        _targetLeft = widget.left;
        _targetTop = widget.top;
        _targetWidth = widget.width;
        _targetHeight = widget.height;
        return;
      }
      
      // Schedule the position update after delay
      _delayTimer = Timer(widget.delay, () {
        if (mounted) {
          setState(() {
            _targetLeft = widget.left;
            _targetTop = widget.top;
            _targetWidth = widget.width;
            _targetHeight = widget.height;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPositioned(
      duration: widget.duration,
      curve: widget.curve,
      left: _targetLeft,
      top: _targetTop,
      width: _targetWidth,
      height: _targetHeight,
      child: widget.child,
    );
  }
}

/// Coordinates drops between nested AutoGrid widgets.
/// When multiple DragTargets are nested, Flutter calls onAccept on ALL of them.
/// This tracker ensures only the innermost grid processes the drop.
class _DropClaimTracker {
  /// The ID of the currently claimed drop (to prevent duplicate processing)
  static String? _claimedDropId;
  
  /// Attempt to claim a drop by ID. Returns true if this is the first claim.
  static bool tryClaim(String dropId) {
    // If already claimed this ID, reject
    if (_claimedDropId == dropId) {
      return false;
    }
    
    // Claim it
    _claimedDropId = dropId;
    
    // Reset after this frame completes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _claimedDropId = null;
    });
    
    return true;
  }
}

/// Manages inter-grid drag sessions with proper engine ownership transfer.
/// 
/// Like autogrid.js DDManager, this tracks the active drag session globally
/// and coordinates node ownership between grids. At any time, exactly ONE
/// grid's engine owns the active node for collision detection.
/// 
/// Key invariants:
/// - When drag starts, source grid owns the node
/// - When entering another grid, source grid's _leave() removes node from its engine
/// - Target grid's dropover adds a clone to its engine
/// - On drop/cancel, ownership is committed or reverted
/// 
/// IMPORTANT: Like autogrid.js DDManager.dropElement, we track which grid
/// currently "owns" the drop target. When Flutter's DragTarget fires
/// onWillAcceptWithDetails on parent grids (due to hit test bubbling),
/// parent grids must check if the pointer is actually inside a nested grid
/// and defer to that nested grid.
class InterGridDragSession {
  // Singleton instance
  static InterGridDragSession? _current;
  
  /// Get the current active session, if any
  static InterGridDragSession? get current => _current;
  
  /// Like autogrid.js DDManager.dropElement - the grid currently receiving
  /// drop events. When entering a nested grid, the parent must yield to it.
  static _AutoGridState? _activeDropTarget;
  
  /// Whether there's an active inter-grid drag session
  static bool get isActive => _current != null;
  
  /// Default delay before entering a nested grid (like autogrid.js pauseDrag)
  /// This can be overridden per-grid via AutoGridOptions.dragPause
  static const Duration defaultNestedEnterDelay = Duration(milliseconds: 500);
  
  /// The source grid's state (where the drag started)
  final _AutoGridState sourceGrid;
  
  /// The source grid's controller
  AutoGridController get sourceController => sourceGrid._controller;
  
  /// The original node in the source grid (before any modifications)
  final AutoGridNode sourceNode;
  
  /// The drag data being transferred
  final AutoGridDragData dragData;
  
  /// The grid currently owning the node for collision (may differ from source)
  _AutoGridState? _currentOwner;
  
  /// The active node in the current owner's engine
  AutoGridNode? _activeNode;
  
  /// Cell dimensions from source grid (for consistent sizing)
  final double cellWidth;
  final double cellHeight;
  final double margin;
  
  /// Grab offset from source grid (computed on first drag update)
  Offset grabOffset;
  
  /// Timer for delayed entry into nested grids
  Timer? _pendingEnterTimer;
  
  /// The grid we're pending to enter (waiting for debounce)
  _AutoGridState? _pendingEnterGrid;
  
  /// Cached position for pending enter
  int _pendingGridX = 0;
  int _pendingGridY = 0;
  Offset _pendingWidgetTopLeft = Offset.zero;
  
  InterGridDragSession._({
    required this.sourceGrid,
    required this.sourceNode,
    required this.dragData,
    required this.cellWidth,
    required this.cellHeight,
    required this.margin,
    required this.grabOffset,
  }) {
    _currentOwner = sourceGrid;
    _activeNode = sourceNode;
  }
  
  /// Whether we're waiting to enter a nested grid
  bool get hasPendingEnter => _pendingEnterTimer != null;
  
  /// The grid we're pending to enter
  _AutoGridState? get pendingEnterGrid => _pendingEnterGrid;
  
  /// Schedule entering a nested grid after a delay.
  /// This prevents immediate collision when dragging over nested grids.
  void scheduleEnterGrid(
    _AutoGridState targetGrid,
    int gridX,
    int gridY,
    Offset widgetTopLeft, {
    Duration delay = defaultNestedEnterDelay,
  }) {
    // If already pending for this grid, just update position
    if (_pendingEnterGrid == targetGrid) {
      _pendingGridX = gridX;
      _pendingGridY = gridY;
      _pendingWidgetTopLeft = widgetTopLeft;
      return;
    }
    
    // Cancel any existing pending enter
    cancelPendingEnter();
    
    _pendingEnterGrid = targetGrid;
    _pendingGridX = gridX;
    _pendingGridY = gridY;
    _pendingWidgetTopLeft = widgetTopLeft;
    
    _pendingEnterTimer = Timer(delay, () {
      _executePendingEnter();
    });
  }
  
  /// Cancel any pending grid enter
  void cancelPendingEnter() {
    _pendingEnterTimer?.cancel();
    _pendingEnterTimer = null;
    _pendingEnterGrid = null;
  }
  
  /// Execute the pending enter (called after delay)
  void _executePendingEnter() {
    final targetGrid = _pendingEnterGrid;
    if (targetGrid == null) return;
    
    final gridX = _pendingGridX;
    final gridY = _pendingGridY;
    final widgetTopLeft = _pendingWidgetTopLeft;
    
    // Clear pending state
    _pendingEnterTimer = null;
    _pendingEnterGrid = null;
    
    // Actually enter the grid
    final clone = enterGrid(targetGrid, gridX, gridY);
    
    // Trigger collision detection
    if (clone != null) {
      final margin = targetGrid.widget.options.margin;
      final rect = PixelPosition(
        x: widgetTopLeft.dx,
        y: widgetTopLeft.dy,
        w: clone.w * targetGrid._cellWidth - margin * 2,
        h: clone.h * targetGrid._cellHeight - margin * 2,
      );
      updatePosition(gridX, gridY, rect, forceCollide: true);
    }
    
    targetGrid._notifyNeedsRebuild();
  }
  
  /// Start a new inter-grid drag session
  static InterGridDragSession start({
    required _AutoGridState sourceGrid,
    required AutoGridNode sourceNode,
    required AutoGridDragData dragData,
    required double cellWidth,
    required double cellHeight,
    required double margin,
    required Offset grabOffset,
  }) {
    // End any existing session
    _current?.cancel();
    
    _current = InterGridDragSession._(
      sourceGrid: sourceGrid,
      sourceNode: sourceNode,
      dragData: dragData,
      cellWidth: cellWidth,
      cellHeight: cellHeight,
      margin: margin,
      grabOffset: grabOffset,
    );
    return _current!;
  }
  
  /// The grid currently showing the placeholder and handling collision
  _AutoGridState? get currentOwner => _currentOwner;
  
  /// The active node in the current owner's engine
  AutoGridNode? get activeNode => _activeNode;
  
  /// Whether the drag is currently over the source grid
  bool get isOverSource => _currentOwner == sourceGrid;
  
  /// Whether the source node has been temporarily removed from source engine
  bool get isSourceTemporaryRemoved => sourceNode.temporaryRemoved;
  
  /// Called when drag enters a different grid (implements autogrid.js dropover)
  /// Returns the cloned node added to the target grid's engine
  AutoGridNode? enterGrid(_AutoGridState targetGrid, int gridX, int gridY) {
    if (targetGrid == sourceGrid) {
      return _reenterSourceGrid(gridX, gridY);
    }
    
    // First, leave the current grid (if not source, clean up there)
    if (_currentOwner != null && _currentOwner != sourceGrid) {
      _leaveCurrentTarget();
    }
    
    // If source hasn't been left yet, leave it now
    if (!sourceNode.temporaryRemoved) {
      _leaveSourceGrid();
    }
    
    // Create clone for target grid's engine (like autogrid.js)
    final clone = AutoGridNode(
      id: sourceNode.id,
      x: gridX,
      y: gridY,
      w: sourceNode.w,
      h: sourceNode.h,
      minW: sourceNode.minW,
      maxW: sourceNode.maxW,
      minH: sourceNode.minH,
      maxH: sourceNode.maxH,
      isExternal: true,
    );
    // NOTE: Don't set moving=true yet! Per autogrid.js:
    // "dropover are not initially moving so they can go exactly where they enter
    // (will push stuff out of the way)"
    // moving=true causes swap behavior; we want push behavior for initial entry
    
    // Add clone to target grid's engine - this handles initial collision (push)
    targetGrid._controller.engine.addNode(clone, triggerAddEvent: false);
    
    // NOW set moving=true for subsequent drag operations (swap behavior)
    clone.moving = true;
    
    targetGrid._controller.engine.beginUpdate(clone);
    targetGrid._controller.engine.cacheRects(
      targetGrid._cellWidth,
      targetGrid._cellHeight,
      targetGrid.widget.options.margin,
      targetGrid.widget.options.margin,
      targetGrid.widget.options.margin,
      targetGrid.widget.options.margin,
    );
    
    _currentOwner = targetGrid;
    _activeNode = clone;
    
    return clone;
  }
  
  /// Leave the source grid (mark node as temporarily removed but keep in engine)
  /// IMPORTANT: We do NOT remove the node from the engine because that would
  /// cause the parent widget to stop rendering it, which unmounts the Draggable
  /// and kills the active drag gesture. Instead, we mark it temporaryRemoved
  /// so collision detection skips it while the widget tree stays intact.
  void _leaveSourceGrid() {
    if (sourceNode.temporaryRemoved) return;
    debugPrint('InterGridDragSession._leaveSourceGrid: ${sourceNode.id} at y=${sourceNode.y}');
    sourceNode.temporaryRemoved = true;
    // Keep moving=true so _packNodes() skips this node during endUpdate().
    // The node is being temporarily removed - it shouldn't be packed.
    // sourceNode.moving = false;  // DON'T clear moving here!
    sourceNode.updating = false;  // Clear updating flag directly
    sourceNode.skipDown = false;
    // DON'T call endUpdate() which would pack nodes - just clear the updating state
    // sourceController.engine.endUpdate();
    // DON'T remove from engine - just mark it so collision detection skips it
    // sourceController.engine.removeNode(sourceNode, triggerEvent: false);
    
    // Force source grid to rebuild (hide the item via Offstage)
    sourceGrid._notifyNeedsRebuild();
  }
  
  /// Leave a target grid (not the source)
  void _leaveCurrentTarget() {
    if (_currentOwner == null || _currentOwner == sourceGrid) return;
    if (_activeNode == null) return;
    
    _currentOwner!._controller.engine.endUpdate();
    _currentOwner!._controller.engine.removeNode(_activeNode!, triggerEvent: false);
    
    // Clear target grid's external drag state
    _currentOwner!._clearExternalDragState();
    
    _activeNode = null;
  }
  
  /// Re-enter the source grid after being in another grid
  AutoGridNode? _reenterSourceGrid(int gridX, int gridY) {
    // Leave current target if we're in one
    if (_currentOwner != null && _currentOwner != sourceGrid) {
      _leaveCurrentTarget();
    }
    
    // Re-activate source node (it was never removed, just marked temporaryRemoved)
    if (sourceNode.temporaryRemoved) {
      sourceNode.temporaryRemoved = false;
      sourceNode.moving = true;
      
      // CRITICAL FIX: Update the node's grid position to WHERE THE USER IS DRAGGING.
      // While the node was temporarily removed, other nodes may have moved to fill
      // its original position. If we leave x/y at the original position, cacheRects
      // will calculate node.rect at that position, but another node may now be there
      // with the same rect. This breaks directionCollideCoverage because it compares
      // node.rect (start) with colliding node's rect - if both are the same position,
      // the direction/overlap calculation fails.
      //
      // By setting x/y to the TARGET position (where user is dragging), cacheRects
      // gives us a rect at the drag position, allowing proper collision detection
      // with whatever node is now at the original position.
      sourceNode.x = gridX;
      sourceNode.y = gridY;
      
      // Node is still in engine, just restart the update session
      sourceController.engine.beginUpdate(sourceNode);
      sourceController.engine.cacheRects(
        cellWidth,
        cellHeight,
        margin,
        margin,
        margin,
        margin,
      );
    }
    
    _currentOwner = sourceGrid;
    _activeNode = sourceNode;
    
    // Force source grid to rebuild (show the item again)
    sourceGrid._notifyNeedsRebuild();
    
    return sourceNode;
  }
  
  /// Update the active node's position during drag
  void updatePosition(int gridX, int gridY, PixelPosition rect, {bool forceCollide = false}) {
    if (_activeNode == null || _currentOwner == null) return;
    
    _currentOwner!._controller.engine.moveNode(
      _activeNode!,
      MoveOptions(x: gridX, y: gridY, rect: rect, forceCollide: forceCollide),
    );
  }
  
  /// Complete the drag - commit to current location
  void complete() {
    cancelPendingEnter();
    
    if (_currentOwner == null || _activeNode == null) {
      cancel();
      return;
    }
    
    if (_currentOwner == sourceGrid) {
      // Stayed in or returned to source grid
      sourceNode.temporaryRemoved = false;
      // Clear moving BEFORE endUpdate so _packNodes() can pack this node when float=false
      sourceNode.moving = false;
      sourceController.engine.endUpdate();
      
      // Clear transferred-out flag since item is back in source grid
      sourceGrid._markTransferredIn(sourceNode.id);
    } else {
      // Dropped in another grid - the target grid's onExternalDrop handles this
      _activeNode!.moving = false;
      _activeNode!.isExternal = false;
      _currentOwner!._controller.engine.endUpdate();
      _currentOwner!._controller.engine.cleanupNode(_activeNode!);
      
      // Clear source grid's internal drag state to remove placeholder
      sourceGrid._clearInternalDragState();
      
      // Update transfer tracking:
      // - Source grid: mark item as transferred out (won't re-add from static children)
      // - Target grid: mark item as transferred in (clear any previous transfer-out flag)
      sourceGrid._markTransferredOut(sourceNode.id);
      _currentOwner!._markTransferredIn(_activeNode!.id);
      
      // Notify source grid to remove the widget
      dragData.onTransferAccepted?.call();
    }
    
    _current = null;
  }
  
  /// Cancel the drag - revert to original state
  void cancel() {
    cancelPendingEnter();
    
    // Clean up target grid if we're in one
    if (_currentOwner != null && _currentOwner != sourceGrid && _activeNode != null) {
      _currentOwner!._controller.engine.endUpdate();
      _currentOwner!._controller.engine.removeNode(_activeNode!, triggerEvent: false);
    }
    
    // Restore source node if it was temporarily removed (node is still in engine)
    if (sourceNode.temporaryRemoved) {
      sourceNode.temporaryRemoved = false;
      // Node was never removed from engine, just marked - no need to re-add
    }
    sourceNode.moving = false;
    
    // End any pending update on source
    final updatingNode = sourceController.engine.nodes.where((n) => n.updating).firstOrNull;
    if (updatingNode != null) {
      sourceController.engine.endUpdate();
    }
    
    _current = null;
  }
  
  /// Check if a grid is the source of the current drag
  static bool isDraggingFrom(_AutoGridState grid) {
    return _current?.sourceGrid == grid;
  }
  
  /// Check if a grid is the current owner of the drag
  static bool isCurrentOwner(_AutoGridState grid) {
    return _current?.currentOwner == grid;
  }
  
  /// Set the active drop target grid (like autogrid.js DDManager.dropElement)
  /// This ensures only ONE grid processes drop events at a time.
  static void setActiveDropTarget(_AutoGridState? grid) {
    if (_activeDropTarget == grid) return;
    
    _activeDropTarget = grid;
  }
  
  /// Get the active drop target
  static _AutoGridState? get activeDropTarget => _activeDropTarget;
  
  /// Check if a grid is the active drop target
  static bool isActiveDropTarget(_AutoGridState grid) {
    return _activeDropTarget == grid;
  }
  
  /// Clear the active drop target (called when drag ends)
  static void clearActiveDropTarget() {
    _activeDropTarget = null;
  }
}

/// Data transferred during external drag operations
class AutoGridDragData {
  /// Unique identifier for the new widget
  final String id;

  /// Width in grid units
  final int w;

  /// Height in grid units
  final int h;

  /// Optional constraints
  final int? minW;
  final int? maxW;
  final int? minH;
  final int? maxH;

  /// Custom data to pass through
  final dynamic extra;

  /// Source grid ID (null for external drags from AutoGridDraggable)
  /// When set, indicates this is an inter-grid transfer from another AutoGrid
  final String? sourceGridId;

  /// The widget being dragged (for inter-grid transfers)
  final Widget? child;

  /// Callback to notify source grid that transfer was accepted
  /// Called by target grid after successfully adding the item
  final VoidCallback? onTransferAccepted;

  const AutoGridDragData({
    required this.id,
    this.w = 1,
    this.h = 1,
    this.minW,
    this.maxW,
    this.minH,
    this.maxH,
    this.extra,
    this.sourceGridId,
    this.child,
    this.onTransferAccepted,
  });

  /// Whether this drag originates from another AutoGrid (inter-grid transfer)
  bool get isFromGrid => sourceGridId != null;
}

/// InheritedWidget that provides the parent item's node ID to nested grids.
/// This allows nested grids to look up their container's width for inheritParentColumns.
class _AutoGridItemScope extends InheritedWidget {
  final String nodeId;
  
  const _AutoGridItemScope({
    required this.nodeId,
    required super.child,
  });
  
  static String? of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_AutoGridItemScope>()?.nodeId;
  }
  
  /// Returns the parent item's node ID without creating a dependency.
  /// Use this when you need to check the value without rebuilding on changes.
  static String? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<_AutoGridItemScope>()?.nodeId;
  }
  
  @override
  bool updateShouldNotify(_AutoGridItemScope oldWidget) => nodeId != oldWidget.nodeId;
}

/// A drag-and-drop grid layout widget similar to autogrid.js
class AutoGrid extends StatefulWidget {
  /// The items to display in the grid
  final List<AutoGridItem> children;

  /// Controller for programmatic control
  final AutoGridController? controller;

  /// Unique identifier for this grid (required for inter-grid transfers)
  final String? id;

  /// Grid options
  final AutoGridOptions options;

  /// Callback when an item is moved
  final void Function(AutoGridNode node)? onItemMoved;

  /// Callback when an item is resized
  final void Function(AutoGridNode node)? onItemResized;

  /// Callback when items change (add/remove/move/resize)
  final void Function(List<AutoGridNode> nodes)? onChanged;

  /// Callback when an external item is dropped onto the grid
  /// Return the widget to add, or null to reject the drop
  final Widget? Function(AutoGridDragData data, AutoGridNode node)? onExternalDrop;

  /// Whether items can be dragged
  final bool draggable;

  /// Whether items can be resized
  final bool resizable;

  /// Whether to accept external drags (from AutoGridDraggable)
  final bool acceptExternalDrag;

  /// Whether to accept widgets from other grids (for inter-grid transfer)
  /// When false, items dragged from other AutoGrid widgets will be rejected.
  /// Note: acceptExternalDrag must also be true for this to take effect.
  final bool acceptWidgets;

  /// Placeholder widget shown during drag
  final Widget? placeholder;

  /// Background widget
  final Widget? background;

  const AutoGrid({
    super.key,
    required this.children,
    this.controller,
    this.id,
    this.options = const AutoGridOptions(),
    this.onItemMoved,
    this.onItemResized,
    this.onChanged,
    this.onExternalDrop,
    this.draggable = true,
    this.resizable = true,
    this.acceptExternalDrag = true,
    this.acceptWidgets = true,
    this.placeholder,
    this.background,
  });

  @override
  State<AutoGrid> createState() => _AutoGridState();
}

class _AutoGridState extends State<AutoGrid> with TickerProviderStateMixin {
  late AutoGridController _controller;
  bool _ownsController = false;

  // Drag state
  String? _draggingId;
  AutoGridNode? _dragNode;
  Offset? _dragStartOffset; // Offset from item top-left to pointer at drag start

  // External drag state
  AutoGridDragData? _externalDragData;
  AutoGridNode? _externalDragNode;

  // Widgets added via external drops (inter-grid transfers or AutoGridDraggable)
  // These are rendered automatically alongside the children prop
  final Map<String, Widget> _droppedWidgets = {};

  // Resize state
  String? _resizingId;
  AutoGridNode? _resizeNode;
  double _resizeAccumW = 0;
  double _resizeAccumH = 0;

  // Layout state
  double _cellWidth = 0;
  double _cellHeight = 0;

  // Auto-scroll during drag
  EdgeDraggingAutoScroller? _autoScroller;

  // Reference to parent grid (if nested)
  _AutoGridState? _parentGrid;
  
  // The parent item ID this grid inherits columns from (for resize tracking)
  String? _inheritedFromParentItemId;
  
  // Last known width of parent item (to detect resize changes)
  int? _lastParentItemWidth;
  
  @override
  void initState() {
    super.initState();
    _setupController();
    // Sync external controller's options if they differ from widget options.
    // BUT skip this sync if inheritParentColumns is enabled, because the
    // controller's column count is managed by inheritance, not by widget options.
    if (widget.controller != null && 
        !widget.options.inheritParentColumns &&
        widget.controller!.options.column != widget.options.column) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.updateOptions(widget.options);
        }
      });
    }
    // Register with parent grid after first frame (when context is ready)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _registerWithParentGrid();
      }
    });
  }
  
  void _registerWithParentGrid() {
    // Find parent AutoGrid by walking up the element tree
    _AutoGridState? parent;
    context.visitAncestorElements((element) {
      if (element is StatefulElement && element.state is _AutoGridState) {
        parent = element.state as _AutoGridState;
        return false; // Stop searching
      }
      return true; // Continue searching
    });
    
    if (parent != null) {
      _parentGrid = parent;
      parent!._registerNestedGrid(this);
      
      // If inheritParentColumns is enabled, sync column count with parent item width.
      // This runs on mount AND when parent item is resized.
      if (widget.options.inheritParentColumns) {
        final parentItemId = _AutoGridItemScope.of(context);
        if (parentItemId != null) {
          _inheritedFromParentItemId = parentItemId;
          final parentNode = parent!._controller.getNode(parentItemId);
          if (parentNode != null) {
            _lastParentItemWidth = parentNode.w;
            if (parentNode.w != _controller.options.column) {
              // Use compact layout mode to reposition items optimally when
              // inheriting columns, rather than scaling positions proportionally
              final oldLayoutMode = _controller.layoutMode;
              _controller.layoutMode = ColumnLayoutMode.compact;
              _controller.updateOptions(widget.options.copyWith(column: parentNode.w));
              _controller.layoutMode = oldLayoutMode;
            }
          }
          
          // Listen to parent controller for resize changes
          parent!._controller.addListener(_onParentControllerChanged);
        }
      }
    }
  }
  
  /// Called when parent controller changes - check if parent item was resized
  void _onParentControllerChanged() {
    if (_parentGrid == null || _inheritedFromParentItemId == null) return;
    if (!widget.options.inheritParentColumns) return;
    
    final parentNode = _parentGrid!._controller.getNode(_inheritedFromParentItemId!);
    if (parentNode == null) return;
    
    // Check if width actually changed
    if (parentNode.w != _lastParentItemWidth) {
      _lastParentItemWidth = parentNode.w;
      if (parentNode.w != _controller.options.column) {
        final oldLayoutMode = _controller.layoutMode;
        _controller.layoutMode = ColumnLayoutMode.compact;
        _controller.updateOptions(widget.options.copyWith(column: parentNode.w));
        _controller.layoutMode = oldLayoutMode;
      }
    }
  }

  @override
  void didUpdateWidget(AutoGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _disposeControllerIfOwned();
      _setupController();
    }
    if (widget.options != oldWidget.options) {
      _controller.updateOptions(widget.options);
    }
    // Sync children if they changed (for external controller case)
    if (!_ownsController && widget.children != oldWidget.children) {
      _syncChildrenToEngine();
    }
  }

  void _setupController() {
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
      // Sync children nodes to the external controller's engine
      _syncChildrenToEngine();
    } else {
      _controller = AutoGridController(
        options: widget.options,
        initialNodes: widget.children.map((c) => c.node).toList(),
      );
      _ownsController = true;
    }
    // Always listen for changes - needed for inheritParentColumns to trigger rebuild
    _controller.addListener(_onControllerChanged);
  }

  /// Track IDs of nodes that have been transferred out (via inter-grid drag)
  /// These should NOT be re-added by _syncChildrenToEngine even if they're in widget.children
  final Set<String> _transferredOutIds = {};
  
  /// Mark a node as transferred out of this grid (call when inter-grid drag completes)
  void _markTransferredOut(String id) {
    _transferredOutIds.add(id);
  }
  
  /// Mark a node as transferred back into this grid (clears the transferred-out flag)
  void _markTransferredIn(String id) {
    _transferredOutIds.remove(id);
  }
  
  /// Sync widget children to the engine when using an external controller
  void _syncChildrenToEngine() {
    for (final item in widget.children) {
      final node = item.node;
      // Don't re-add nodes that were transferred to another grid
      if (_transferredOutIds.contains(node.id)) {
        continue;
      }
      // Only add if not already in the engine
      if (_controller.getNode(node.id) == null) {
        _controller.engine.addNode(node.copyWith());
      }
    }
  }

  void _disposeControllerIfOwned() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      _controller.dispose();
    }
  }

  void _onControllerChanged() {
    // Defer setState to avoid calling during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
        widget.onChanged?.call(_controller.nodes);
      }
    });
  }

  @override
  void dispose() {
    // Unregister from parent grid and remove listener
    if (_parentGrid != null) {
      _parentGrid!._controller.removeListener(_onParentControllerChanged);
      _parentGrid!._unregisterNestedGrid(this);
    }
    _disposeControllerIfOwned();
    super.dispose();
  }

  /// Check if the currently dragged item is over a different grid than this one
  /// This is used to hide the source grid's item/placeholder during inter-grid drags
  bool _isItemOverDifferentGrid() {
    final session = InterGridDragSession.current;
    if (session == null) return false;
    // This grid is the source, and the current owner is someone else
    return session.sourceGrid == this && session.currentOwner != this;
  }

  /// Check if a drag data represents an item currently being dragged from this grid
  bool _isSameGridDrag(AutoGridDragData data) {
    // Primary check: sourceGridId matches this grid's ID
    // This is the most reliable check as it's set when the Draggable is created
    if (data.sourceGridId == widget.id && widget.id != null) {
      return true;
    }
    
    // Secondary check: active session from this grid with matching node ID
    // (Handles case where sourceGridId might be null for older drag data)
    if (InterGridDragSession.isDraggingFrom(this)) {
      if (data.id == InterGridDragSession.current!.sourceNode.id) {
        return true;
      }
    }
    
    // For external drags (sourceGridId == null), check if the node was
    // originally in this grid (not just added as external drag target).
    // External nodes are marked with isExternal=true.
    if (data.sourceGridId == null) {
      final node = _controller.getNode(data.id);
      // If no node or node is external, it's NOT a same-grid drag
      if (node == null || node.isExternal) {
        return false;
      }
      // Node exists and is NOT external - it's from this grid
      return true;
    }
    return false;
  }
  
  /// Helper to trigger rebuild from InterGridDragSession
  void _notifyNeedsRebuild() {
    if (mounted) setState(() {});
  }
  
  /// Check if this grid is inside the drag feedback (i.e., nested inside the item being dragged).
  /// When an item containing a nested grid is dragged, the nested grid's DragTarget
  /// should NOT process events - otherwise it interferes with the parent drag session.
  bool _isInsideDragFeedback() {
    final session = InterGridDragSession.current;
    if (session == null) return false;
    
    // Get the parent item ID from the scope (works even without inheritParentColumns)
    final parentItemId = _AutoGridItemScope.maybeOf(context);
    
    // Check if this grid is nested inside the item being dragged.
    // We do this by checking if our parent item ID matches the source node ID.
    if (_parentGrid == session.sourceGrid && parentItemId == session.sourceNode.id) {
      return true;
    }
    
    // Also check recursively - if our parent grid is inside drag feedback
    if (_parentGrid != null && _parentGrid!._isInsideDragFeedback()) {
      return true;
    }
    
    // CRITICAL: Handle feedback grids in the overlay.
    // When Flutter renders the drag feedback (rootOverlay: true), the feedback
    // widget tree is rendered in an Overlay at the root of the app.
    // Nested AutoGrids inside the feedback have NO parent grid (_parentGrid == null)
    // because the overlay widget tree has no AutoGrid ancestor.
    // 
    // We detect this by checking if:
    // 1. We have no _parentGrid (orphan in widget tree)
    // 2. We're NOT the source grid or current owner (legitimate top-level grids)
    // 3. The source grid has nested grids registered (meaning the drag source could contain us)
    // 4. Our State instance is NOT registered in the source grid's _nestedGrids
    //    (feedback creates new State instances that aren't registered)
    if (_parentGrid == null) {
      if (this != session.sourceGrid && this != session.currentOwner) {
        // Check if source grid has nested grids AND we're not registered with it
        if (session.sourceGrid._nestedGrids.isNotEmpty) {
          final isRegistered = session.sourceGrid._nestedGrids.contains(this);
          if (!isRegistered) {
            return true;
          }
        }
      }
    }
    
    return false;
  }
  
  /// Check if this grid is visually nested inside another grid
  /// Returns true if this grid's RenderBox is contained within the other grid's bounds
  bool _isNestedInsideGrid(_AutoGridState otherGrid) {
    if (this == otherGrid) return false;
    
    final myRenderBox = context.findRenderObject() as RenderBox?;
    final otherRenderBox = otherGrid.context.findRenderObject() as RenderBox?;
    
    if (myRenderBox == null || otherRenderBox == null) return false;
    
    // Get global positions of both grids
    final myGlobalPos = myRenderBox.localToGlobal(Offset.zero);
    final otherGlobalPos = otherRenderBox.localToGlobal(Offset.zero);
    
    // Check if this grid is inside the other grid's bounds
    final otherRect = Rect.fromLTWH(
      otherGlobalPos.dx,
      otherGlobalPos.dy,
      otherRenderBox.size.width,
      otherRenderBox.size.height,
    );
    
    // This grid is nested if its top-left is inside the other grid
    return otherRect.contains(myGlobalPos);
  }
  
  /// Helper to clear external drag state from InterGridDragSession
  void _clearExternalDragState() {
    if (mounted) {
      setState(() {
        _externalDragNode = null;
        _externalDragData = null;
      });
    }
  }
  
  /// Find a nested AutoGrid that contains the given global offset.
  /// Returns the innermost nested grid, or null if the offset is directly in this grid.
  /// This implements the autogrid.js pattern where the innermost grid wins.
  _AutoGridState? _findNestedGridAtOffset(Offset globalOffset) {
    _AutoGridState? innermostGrid;
    int maxDepth = -1;
    
    for (final nestedGrid in _nestedGrids) {
      if (nestedGrid == this) continue;
      if (!nestedGrid.mounted) continue;
      
      final renderBox = nestedGrid.context.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.attached) {
        final globalPos = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        // Shrink rect by 2px to add hysteresis - prevents flickering at boundaries
        final rect = Rect.fromLTWH(
          globalPos.dx + 2, 
          globalPos.dy + 2, 
          size.width - 4, 
          size.height - 4,
        );
        
        if (rect.contains(globalOffset)) {
          // Use nesting depth to find truly innermost grid
          final depth = nestedGrid._nestingDepth;
          if (depth > maxDepth) {
            maxDepth = depth;
            innermostGrid = nestedGrid;
          }
        }
      }
    }
    
    return innermostGrid;
  }
  
  /// Calculate nesting depth by walking parent chain
  int get _nestingDepth {
    int depth = 0;
    _AutoGridState? current = _parentGrid;
    while (current != null) {
      depth++;
      current = current._parentGrid;
    }
    return depth;
  }
  
  // Registry of all nested grids within this grid
  final Set<_AutoGridState> _nestedGrids = {};
  
  void _registerNestedGrid(_AutoGridState nested) {
    _nestedGrids.add(nested);
  }
  
  void _unregisterNestedGrid(_AutoGridState nested) {
    _nestedGrids.remove(nested);
  }
  
  /// Helper to clear internal drag state from InterGridDragSession
  /// Called when inter-grid drop completes to ensure source grid clears its placeholder
  void _clearInternalDragState() {
    if (mounted) {
      setState(() {
        _draggingId = null;
        _dragNode = null;
        _dragStartOffset = null;
      });
    }
  }

  Widget _buildGridContent(BoxConstraints constraints) {
    final availableWidth = constraints.maxWidth;
    
    // Cells scale to fill available width
    // Use controller's column count which may differ from widget.options
    // if inheritParentColumns updated it
    _cellWidth = availableWidth / _controller.options.column;

    // Calculate cell height
    if (widget.options.cellHeight != null) {
      _cellHeight = widget.options.cellHeight!;
    } else {
      // Auto: make cells square
      _cellHeight = _cellWidth;
    }

    var rowCount = _controller.rowCount;
    
    // If dragging, account for the potential new position of the dragged widget
    // The grid should expand to fit: current content + dragged widget height
    if (_dragNode != null) {
      final dragBottom = _dragNode!.y + _dragNode!.h;
      if (dragBottom > rowCount) {
        rowCount = dragBottom;
      }
    }

    // Also account for external drag
    if (_externalDragNode != null) {
      final dragBottom = _externalDragNode!.y + _externalDragNode!.h;
      if (dragBottom > rowCount) {
        rowCount = dragBottom;
      }
    }
    
    final minRows = widget.options.minRow;
    final effectiveRows = rowCount > minRows ? rowCount : minRows;
    // Grid height = rows * cellHeight. No extra margin needed since items
    // already position themselves with margin offsets (top = y * cellHeight + margin)
    final gridHeight = effectiveRows * _cellHeight;

    // Determine which placeholder to show:
    // 1. If this grid is the current owner of an inter-grid drag, show that node
    // 2. If dragging within this grid (not over different grid), show _dragNode
    // 3. If external drag is entering, show _externalDragNode
    final session = InterGridDragSession.current;
    final showInterGridPlaceholder = session != null && session.currentOwner == this;
    final showInternalPlaceholder = _draggingId != null && _dragNode != null && !_isItemOverDifferentGrid() && !showInterGridPlaceholder;
    return SizedBox(
      width: availableWidth,
      height: gridHeight,
      child: Stack(
        children: [
          // Background
          if (widget.background != null) widget.background!,

          // Grid items - skip any that have been transferred out
          ...widget.children
              .where((item) => !_transferredOutIds.contains(item.node.id))
              .map((item) => _buildItem(item)),

          // Placeholder for inter-grid drag (this grid is current owner)
          if (showInterGridPlaceholder && session.activeNode != null)
            _buildPlaceholder(session.activeNode!),

          // Placeholder during internal drag (same grid, not transferred)
          if (showInternalPlaceholder)
            _buildPlaceholder(_dragNode!),

          // Placeholder during external drag from AutoGridDraggable (not inter-grid)
          if (_externalDragNode != null && session == null)
            _buildPlaceholder(_externalDragNode!),

          // Render widgets added via external drops (inter-grid transfers or AutoGridDraggable)
          // Skip any that already exist in widget.children to avoid duplicate keys
          // Also skip entries where the node no longer exists (was transferred out)
          ..._droppedWidgets.entries
              .where((entry) => 
                  !widget.children.any((c) => c.node.id == entry.key) &&
                  _controller.getNode(entry.key) != null)
              .map((entry) {
            final node = _controller.getNode(entry.key)!;
            return _buildItem(AutoGridItem.fromNode(node: node, child: entry.value));
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Wrap with scope so nested grids can detect they're nested
    Widget result;
    
    // Wrap with DragTarget for external drags and inter-grid transfers
    if (widget.acceptExternalDrag) {
      result = DragTarget<AutoGridDragData>(
        onWillAcceptWithDetails: (details) {
          final data = details.data;
          final session = InterGridDragSession.current;
          
          // CRITICAL: Check if this drag is from an ancestor grid that contains this nested grid.
          // This can happen when clicking in empty space within the nested grid - the gesture
          // bubbles up to the parent item's Draggable (which contains this nested grid).
          // The DragTarget receives onWillAcceptWithDetails BEFORE Draggable.onDragStarted,
          // so there may be no InterGridDragSession yet.
          if (data.sourceGridId != null && _parentGrid != null) {
            // Check if the source grid is our parent (or ancestor)
            _AutoGridState? ancestor = _parentGrid;
            while (ancestor != null) {
              if (ancestor.widget.id == data.sourceGridId) {
                // The drag is from an ancestor grid - we're nested inside the item being dragged!
                // Reject this to prevent adding a duplicate node.
                return false;
              }
              ancestor = ancestor._parentGrid;
            }
          }
          
          // CRITICAL: If this grid is inside the drag feedback (nested in the dragged item),
          // it should NOT process any drag events. This prevents interference with the
          // parent drag session.
          if (_isInsideDragFeedback()) {
            return false;
          }
          
          // CRITICAL: details.offset is the top-left of the drag feedback,
          // NOT the actual pointer position. Add grabOffset to get pointer position.
          final pointerOffset = session != null
              ? details.offset + session.grabOffset
              : details.offset;
          
          // CRITICAL: Like autogrid.js DDDroppable._mouseEnter, we need to
          // track which grid is the "active drop target". Due to Flutter's
          // hit testing, parent grids receive events even when the pointer
          // is over a nested grid. We must check if a NESTED grid should
          // be handling this event instead.
          
          // Check if there's a nested grid under the pointer that should handle this
          final nestedGrid = _findNestedGridAtOffset(pointerOffset);
          if (nestedGrid != null && nestedGrid != this && !nestedGrid._isInsideDragFeedback()) {
            // A nested grid should handle this - set it as active and ignore
            InterGridDragSession.setActiveDropTarget(nestedGrid);
            return true; // Accept to prevent rejection, but don't process
          }
          
          // If dragging within the same grid, accept to prevent bubbling
          // and set this grid as the active drop target
          if (_isSameGridDrag(data)) {
            InterGridDragSession.setActiveDropTarget(this);
            return true;
          }
          
          // Reject inter-grid transfers if acceptWidgets is false
          if (data.isFromGrid && !widget.acceptWidgets) {
            return false;
          }
          
          // This grid is the innermost grid at the pointer location
          // Set as active drop target and process the enter
          InterGridDragSession.setActiveDropTarget(this);
          _onExternalDragEnter(data, details.offset);
          return true;
        },
        onMove: (details) {
          // CRITICAL: If this grid is inside the drag feedback, ignore all events
          if (_isInsideDragFeedback()) {
            return;
          }
          
          final session = InterGridDragSession.current;
          
          // CRITICAL: details.offset is the top-left of the drag feedback,
          // NOT the actual pointer position. Add grabOffset to get pointer position.
          final pointerOffset = session != null
              ? details.offset + session.grabOffset
              : details.offset;
          
          // CRITICAL: Check if we're still the active drop target.
          // If a nested grid should be handling this, update the active target
          // and let it process the event instead.
          final nestedGrid = _findNestedGridAtOffset(pointerOffset);
          if (nestedGrid != null && nestedGrid != this) {
            // CRITICAL: Don't delegate to nested grids inside the drag feedback
            // (e.g., a nested grid inside the item being dragged)
            if (nestedGrid._isInsideDragFeedback()) {
              // Skip this nested grid, continue processing as if it's not there
            } else {
              // Unified path: all drags entering nested grids use the same code path
              if (InterGridDragSession.activeDropTarget != nestedGrid) {
                InterGridDragSession.setActiveDropTarget(nestedGrid);
                
                // Enter the nested grid - works for both same-grid and inter-grid drags
                if (session != null && !nestedGrid._isSameGridDrag(details.data)) {
                  nestedGrid._onExternalDragEnter(details.data, pointerOffset);
                }
              }
              return; // Don't process - nested grid will handle it
            }
          }
          
          // Not over nested grid - cancel any pending enter
          // BUT only if we're still the active target (don't interfere with nested grid processing)
          if (session != null && InterGridDragSession.activeDropTarget == this) {
            session.cancelPendingEnter();
          }
          
          // We ARE the innermost grid, ensure we're the active target
          if (InterGridDragSession.activeDropTarget != this) {
            InterGridDragSession.setActiveDropTarget(this);
            
            // If we weren't the active target before, we may need to enter this grid
            if (session != null && !_isSameGridDrag(details.data)) {
              _onExternalDragEnter(details.data, details.offset);
              return;
            }
          }
          
          // Handle same-grid drag
          if (_isSameGridDrag(details.data) && session != null) {
            // Drag is returning to its source grid
            if (session.sourceGrid == this && session.currentOwner != this) {
              _onInterGridReenter(pointerOffset);
            } else if (session.currentOwner == this) {
              // Already in source grid, just update position
              // Use pointerOffset (details.offset + grabOffset) since _onInterGridMove
              // expects pointer position, not feedback top-left
              _onInterGridMove(pointerOffset);
            }
            return;
          }
          
          // Handle inter-grid drag moving within this (target) grid
          if (session != null && session.currentOwner == this) {
            // Use pointerOffset (details.offset + grabOffset) since _onInterGridMove
            // expects pointer position, not feedback top-left
            _onInterGridMove(pointerOffset);
            return;
          }
          
          // Handle external drag (from AutoGridDraggable, not inter-grid)
          if (session == null) {
            _onExternalDragMove(details.offset);
          }
        },
        onLeave: (data) {
          // CRITICAL: If this grid is inside the drag feedback, ignore all events
          if (_isInsideDragFeedback()) {
            return;
          }
          // Don't handle leave for same-grid drags (source grid)
          if (data != null && _isSameGridDrag(data)) return;
          _onExternalDragLeave();
        },
        onAcceptWithDetails: (details) {
          final data = details.data;
          final session = InterGridDragSession.current;
          
          // Same-grid drops are handled by the Draggable's onDragEnd
          // BUT only if this grid is also the session owner (for inter-grid drags,
          // the sourceGridId still points to original grid even after transfer)
          if (_isSameGridDrag(data) && (session == null || session.currentOwner == this)) {
            _DropClaimTracker.tryClaim(data.id);
            InterGridDragSession.clearActiveDropTarget();
            return;
          }
          
          // INTER-GRID DROPS: session.currentOwner is the source of truth
          // This grid processes the drop if it owns the node in its engine
          if (session != null) {
            if (session.currentOwner == this) {
              if (_DropClaimTracker.tryClaim(data.id)) {
                _onInterGridDrop(data);
                InterGridDragSession.clearActiveDropTarget();
              }
            } else {
              // Not the owner - delegate to the actual owner
              // This handles the case where a parent grid's DragTarget intercepts
              // the drop event before the nested (owner) grid receives it
              if (_DropClaimTracker.tryClaim(data.id)) {
                session.currentOwner!._onInterGridDrop(data);
                InterGridDragSession.clearActiveDropTarget();
              }
            }
            // Clear any stale state
            setState(() {
              _externalDragData = null;
              _externalDragNode = null;
            });
            return;
          }
          
          // EXTERNAL DROPS (AutoGridDraggable): use activeDropTarget + claim tracker
          if (InterGridDragSession.activeDropTarget != null && 
              InterGridDragSession.activeDropTarget != this) {
            setState(() {
              _externalDragData = null;
              _externalDragNode = null;
            });
            return;
          }
          
          if (_DropClaimTracker.tryClaim(data.id)) {
            _onExternalDrop(data);
            InterGridDragSession.clearActiveDropTarget();
          } else {
            // Another grid (inner) already claimed this drop - just clear our state
            setState(() {
              _externalDragData = null;
              _externalDragNode = null;
            });
          }
        },
        builder: (context, candidateData, rejectedData) {
          return LayoutBuilder(
            builder: (context, constraints) => _buildGridContent(constraints),
          );
        },
      );
    } else {
      result = LayoutBuilder(
        builder: (context, constraints) => _buildGridContent(constraints),
      );
    }

    return result;
  }

  Widget _buildItem(AutoGridItem item) {
    final node = _controller.getNode(item.node.id) ?? item.node;
    final isDragging = _draggingId == node.id;
    
    // Check if this item has been temporarily removed (dragged to another grid)
    // The node is removed from engine but we still have the widget in children
    final session = InterGridDragSession.current;
    final isTemporarilyRemoved = session != null && 
        session.sourceGrid == this && 
        session.sourceNode.id == node.id &&
        session.sourceNode.temporaryRemoved;
    
    // Check if dragging within same grid but over a different grid
    final isOverDifferentGrid = isDragging && _isItemOverDifferentGrid();
    
    // IMPORTANT: We must maintain the widget tree structure even when hiding items.
    // Returning SizedBox.shrink() without a key causes Flutter to unmount the Draggable,
    // which kills the active drag operation. Instead, we build the full widget tree
    // but use Visibility to hide it while maintaining the Draggable's State.
    final shouldHide = isTemporarilyRemoved || isOverDifferentGrid;

    // Calculate pixel position
    // Each cell is _cellWidth wide, item starts at margin offset within its cell
    final margin = widget.options.margin;
    final left = node.x * _cellWidth + margin;
    final top = node.y * _cellHeight + margin;
    // Item spans w cells but loses margin on each side
    final itemWidth = node.w * _cellWidth - margin * 2;
    final itemHeight = node.h * _cellHeight - margin * 2;

    // Ensure child fills the available space and wrap with item scope
    // so nested grids can find their parent item's node ID
    Widget child = _AutoGridItemScope(
      nodeId: node.id,
      child: SizedBox.expand(child: item.child),
    );

    // Wrap with drag handler if draggable
    if (widget.draggable && !widget.options.staticGrid && !node.noMove) {
      child = _wrapWithDragHandler(child, node);
    }

    // Add resize handle OUTSIDE the draggable so it gets its own gesture recognition.
    // IMPORTANT: Always wrap with resize handle (even when dragging) to maintain
    // consistent widget tree structure. Changing the tree (adding/removing Stack wrapper)
    // causes Flutter to unmount the Draggable's State, which breaks onDragEnd callbacks.
    // Hide the resize handle with Visibility instead.
    if (widget.resizable && !widget.options.staticGrid && !node.noResize) {
      child = _wrapWithResizeHandle(child, node, hideHandle: isDragging);
    }

    // Use grid ID in key to prevent duplicate keys when nested grids both have
    // items with the same ID during inter-grid drag transfers
    final gridKey = widget.id ?? hashCode.toString();
    
    // CRITICAL: Always use the same widget tree structure to preserve Draggable state.
    // Changing widget type (e.g., Positioned vs AnimatedPositioned) causes Flutter to
    // unmount and remount, killing any active drag gesture. Use Offstage to hide
    // while keeping the exact same widget hierarchy.
    
    // For nested grids during active drags, use delayed animation to prevent jitter.
    // The delay gives time for the drag to settle before moving items around.
    final isNestedGrid = _nestingDepth > 0;
    final hasActiveDrag = session != null;
    final useDelayedAnimation = isNestedGrid && hasActiveDrag && !isDragging && !shouldHide;
    
    final childWidget = Offstage(
      offstage: shouldHide,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: isDragging ? 0.3 : 1.0,
        child: child,
      ),
    );
    
    // Use _DelayedAnimatedPositioned for all items in nested grids to maintain
    // consistent widget tree structure. The delay is only active during drags.
    if (isNestedGrid) {
      return _DelayedAnimatedPositioned(
        key: ValueKey('item_${gridKey}_${node.id}'),
        delay: useDelayedAnimation ? const Duration(milliseconds: 150) : Duration.zero,
        duration: isDragging || shouldHide ? Duration.zero : widget.options.animationDuration,
        curve: Curves.easeOutCubic,
        left: shouldHide ? 0 : left,
        top: shouldHide ? 0 : top,
        width: shouldHide ? 0 : itemWidth,
        height: shouldHide ? 0 : itemHeight,
        child: childWidget,
      );
    }
    
    return AnimatedPositioned(
      key: ValueKey('item_${gridKey}_${node.id}'),
      duration: isDragging || shouldHide ? Duration.zero : widget.options.animationDuration,
      curve: Curves.easeOutCubic,
      left: shouldHide ? 0 : left,
      top: shouldHide ? 0 : top,
      width: shouldHide ? 0 : itemWidth,
      height: shouldHide ? 0 : itemHeight,
      child: childWidget,
    );
  }

  Widget _wrapWithDragHandler(Widget child, AutoGridNode node) {
    final item = widget.children.where((c) => c.node.id == node.id).firstOrNull;
    final margin = widget.options.margin;
    final itemWidth = node.w * _cellWidth - margin * 2;
    final itemHeight = node.h * _cellHeight - margin * 2;

    // Build the feedback widget that follows the pointer during drag
    final feedbackWidget = SizedBox(
      width: itemWidth,
      height: itemHeight,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(4),
        child: item?.child ?? child,
      ),
    );

    // Like autogrid.js: feedback offset is Offset.zero so the widget's top-left
    // follows the pointer. The pointer position relative to the widget is preserved
    // because Draggable captures the initial touch offset internally.
    // This matches the reference: grab anywhere on widget, that point follows cursor.

    final nodeId = node.id;
    final gridKey = widget.id ?? hashCode.toString();
    return Draggable<AutoGridDragData>(
      // Key ensures the Draggable state is preserved across rebuilds during drag.
      // Without this, setState in onDragStarted causes the Draggable to be recreated,
      // which disconnects the onDragEnd callback from the active drag gesture.
      // Include grid ID to prevent key collisions in nested grids.
      key: ValueKey('draggable_${gridKey}_$nodeId'),
      // rootOverlay: true enables the drag feedback to appear above all widgets,
      // which is essential for inter-grid transfers where the dragged item
      // needs to visually cross grid boundaries.
      rootOverlay: true,
      data: AutoGridDragData(
        id: node.id,
        w: node.w,
        h: node.h,
        minW: node.minW,
        maxW: node.maxW,
        minH: node.minH,
        maxH: node.maxH,
        sourceGridId: widget.id,
        child: item?.child,
        onTransferAccepted: () {
          // Remove from this grid when transfer is accepted by another grid
          debugPrint('[TRANSFER] grid=${widget.id} node=${node.id} - adding to _transferredOutIds');
          debugPrint('[TRANSFER] _transferredOutIds BEFORE: $_transferredOutIds');
          _transferredOutIds.add(node.id); // Prevent re-add on rebuild
          debugPrint('[TRANSFER] _transferredOutIds AFTER: $_transferredOutIds');
          debugPrint('[TRANSFER] calling removeWidget(${node.id})');
          _controller.removeWidget(node.id);
          debugPrint('[TRANSFER] engine after remove: ${_controller.nodes.map((n) => n.id).toList()}');
        },
      ),
      // Use the actual widget as feedback so it visually follows the pointer
      // across grid boundaries (rootOverlay: true makes this work)
      feedback: feedbackWidget,
      // NOTE: Using null instead of SizedBox.shrink() to preserve Draggable state.
      // SizedBox.shrink() was causing onDragEnd to not be called.
      // The item's opacity is reduced via AnimatedOpacity instead.
      // childWhenDragging: const SizedBox.shrink(),
      // IMPORTANT: Use nodeId (captured once at build time) to look up current node
      // from controller during callbacks. This ensures callbacks work correctly even
      // after widget rebuilds during drag (Flutter's Draggable captures callback
      // closures at drag start and doesn't update them on rebuild).
      onDragStarted: () => _onDragStartById(nodeId),
      onDragUpdate: (details) => _onDragUpdateById(details, nodeId),
      onDragEnd: (details) => _onDragEndById(details, nodeId),
      onDraggableCanceled: (velocity, offset) => _onDragCancel(),
      child: child,
    );
  }

  Widget _wrapWithResizeHandle(Widget child, AutoGridNode node, {bool hideHandle = false}) {
    return Stack(
      children: [
        child,
        Positioned(
          right: 0,
          bottom: 0,
          child: Visibility(
            visible: !hideHandle,
            maintainState: true,
            maintainSize: true,
            maintainAnimation: true,
            child: _ResizeHandle(
              onResizeStart: (details) => _onResizeStart(node, details),
              onResizeUpdate: (details) => _onResizeUpdate(node, details),
              onResizeEnd: () => _onResizeEnd(node),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder(AutoGridNode node) {
    final margin = widget.options.margin;
    final left = node.x * _cellWidth + margin;
    final top = node.y * _cellHeight + margin;
    final itemWidth = node.w * _cellWidth - margin * 2;
    final itemHeight = node.h * _cellHeight - margin * 2;

    return Positioned(
      left: left,
      top: top,
      width: itemWidth,
      height: itemHeight,
      child: widget.placeholder ??
          Container(
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              border: Border.all(
                color: Colors.blue,
                width: 2,
                strokeAlign: BorderSide.strokeAlignInside,
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
    );
  }

  // --- Drag handling ---
  
  // These "ById" variants look up the node fresh from the controller.
  // This is essential because Flutter's Draggable captures callback closures
  // at drag start and doesn't update them when the widget rebuilds.
  // By using IDs and looking up nodes, we ensure callbacks use fresh state.
  
  void _onDragStartById(String nodeId) {
    final node = _controller.getNode(nodeId);
    if (node == null) return;
    _onDragStart(node);
  }
  
  void _onDragUpdateById(DragUpdateDetails details, String nodeId) {
    final node = _controller.getNode(nodeId);
    if (node == null) return;
    _onDragUpdate(details, node);
  }
  
  void _onDragEndById(DraggableDetails details, String nodeId) {
    final node = _controller.getNode(nodeId);
    if (node == null) {
      // Node was removed (e.g., transferred to another grid) - clean up state
      setState(() {
        _draggingId = null;
        _dragNode = null;
        _dragStartOffset = null;
      });
      return;
    }
    _onDragEnd(details, node);
  }

  void _onDragStart(AutoGridNode node) {
    final engineNode = _controller.getNode(node.id);
    if (engineNode == null) return;
    
    engineNode.moving = true;
    _controller.engine.beginUpdate(engineNode);

    // Emit dragStart event
    _controller.emitEvent(AutoGridDragStartEvent(engineNode));

    // Cache pixel rects for coverage-based collision (like JS)
    _controller.engine.cacheRects(
      _cellWidth,
      _cellHeight,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
    );

    // NOTE: We don't know the actual grab offset yet (Draggable doesn't expose it
    // in onDragStarted). We set it to null and compute it on first drag update
    // by comparing pointer position to the widget's known position.
    _dragStartOffset = null;

    // Find the child widget for the drag data
    final item = widget.children.where((c) => c.node.id == node.id).firstOrNull;
    final margin = widget.options.margin;
    
    // Start inter-grid drag session with placeholder grabOffset (will be computed on first update)
    InterGridDragSession.start(
      sourceGrid: this,
      sourceNode: engineNode,
      dragData: AutoGridDragData(
        id: node.id,
        w: node.w,
        h: node.h,
        minW: node.minW,
        maxW: node.maxW,
        minH: node.minH,
        maxH: node.maxH,
        sourceGridId: widget.id,
        child: item?.child,
        onTransferAccepted: () {
          // Remove from this grid's controller when transfer is accepted
          // Note: _transferredOutIds tracking is handled by InterGridDragSession.complete()
          _controller.removeWidget(node.id);
        },
      ),
      cellWidth: _cellWidth,
      cellHeight: _cellHeight,
      margin: margin,
      grabOffset: Offset.zero, // Placeholder - computed on first drag update
    );

    // Initialize auto-scroller if we're inside a scrollable
    final scrollableState = Scrollable.maybeOf(context);
    if (scrollableState != null) {
      _autoScroller = EdgeDraggingAutoScroller(
        scrollableState,
        velocityScalar: 20.0,
        onScrollViewScrolled: () {
          if (mounted) setState(() {});
        },
      );
    }

    setState(() {
      _draggingId = node.id;
      _dragNode = node.copyWith();
    });
  }

  void _onDragUpdate(DragUpdateDetails details, AutoGridNode node) {
    if (_draggingId == null || _dragNode == null) return;
    
    final session = InterGridDragSession.current;
    
    // Compute grab offset on first drag update
    // Flutter's Draggable doesn't expose the touch offset in onDragStarted,
    // so we compute it by comparing the pointer position to the widget's position.
    if (_dragStartOffset == null) {
      final renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox == null) return;
      
      final margin = widget.options.margin;
      
      // Calculate where the widget's top-left is in global coordinates
      // Widget position = grid origin + (node.x * cellWidth + margin, node.y * cellHeight + margin)
      final gridOrigin = renderBox.localToGlobal(Offset.zero);
      final widgetGlobalTopLeft = Offset(
        gridOrigin.dx + _dragNode!.x * _cellWidth + margin,
        gridOrigin.dy + _dragNode!.y * _cellHeight + margin,
      );
      
      // Grab offset = pointer position - widget top-left
      _dragStartOffset = Offset(
        details.globalPosition.dx - widgetGlobalTopLeft.dx,
        details.globalPosition.dy - widgetGlobalTopLeft.dy,
      );
      
      // Clamp to widget bounds (in case of edge cases)
      final widgetWidth = _dragNode!.w * _cellWidth - margin * 2;
      final widgetHeight = _dragNode!.h * _cellHeight - margin * 2;
      _dragStartOffset = Offset(
        _dragStartOffset!.dx.clamp(0, widgetWidth),
        _dragStartOffset!.dy.clamp(0, widgetHeight),
      );
      
      // Update session's grab offset too
      if (session != null) {
        session.grabOffset = _dragStartOffset!;
      }
    }
    
    // If there's an active session and this grid is the current owner,
    // delegate to the inter-grid move handler for consistency
    if (session != null && session.currentOwner == this) {
      _onInterGridMove(details.globalPosition);
      
      // Handle auto-scroll
      if (_autoScroller != null) {
        final margin = widget.options.margin;
        final itemWidth = _dragNode!.w * _cellWidth - margin * 2;
        final itemHeight = _dragNode!.h * _cellHeight - margin * 2;
        _autoScroller!.startAutoScrollIfNecessary(
          Rect.fromLTWH(details.globalPosition.dx, details.globalPosition.dy, itemWidth, itemHeight),
        );
      }
      return;
    }

    // Fallback for non-session drags (shouldn't happen in normal flow)
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _dragStartOffset == null) return;

    final localPointer = renderBox.globalToLocal(details.globalPosition);
    final margin = widget.options.margin;

    final widgetTopLeft = Offset(
      localPointer.dx - _dragStartOffset!.dx,
      localPointer.dy - _dragStartOffset!.dy,
    );

    setState(() {
      final gridX = ((widgetTopLeft.dx - margin) / _cellWidth).round();
      final gridY = ((widgetTopLeft.dy - margin) / _cellHeight).round();

      final maxX = widget.options.column - _dragNode!.w;
      final clampedX = gridX.clamp(0, maxX);
      
      int clampedY;
      if (widget.options.maxRow > 0) {
        final maxY = widget.options.maxRow - _dragNode!.h;
        clampedY = gridY.clamp(0, maxY);
      } else {
        clampedY = gridY < 0 ? 0 : gridY;
      }

      if (_dragNode!.x != clampedX || _dragNode!.y != clampedY) {
        _dragNode!.x = clampedX;
        _dragNode!.y = clampedY;

        final rect = PixelPosition(
          x: widgetTopLeft.dx,
          y: widgetTopLeft.dy,
          w: _dragNode!.w * _cellWidth - widget.options.margin * 2,
          h: _dragNode!.h * _cellHeight - widget.options.margin * 2,
        );

        final moved = _controller.updateWidget(
          _draggingId!,
          x: clampedX,
          y: clampedY,
          rect: rect,
        );
        
        // Emit drag event if position changed
        if (moved) {
          _controller.emitEvent(AutoGridDragEvent(_dragNode!));
        }
      }
    });

    if (_autoScroller != null) {
      final itemWidth = _dragNode!.w * _cellWidth - margin * 2;
      final itemHeight = _dragNode!.h * _cellHeight - margin * 2;
      _autoScroller!.startAutoScrollIfNecessary(
        Rect.fromLTWH(details.globalPosition.dx, details.globalPosition.dy, itemWidth, itemHeight),
      );
    }
  }

  void _onDragEnd(DraggableDetails details, AutoGridNode node) {
    // Stop auto-scrolling
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;

    final session = InterGridDragSession.current;
    if (session != null && session.sourceGrid == this) {
      // This is the source grid - complete the session
      if (session.currentOwner == this) {
        session.complete();
        final movedNode = _controller.getNode(node.id);
        if (movedNode != null) {
          // Emit dragStop event
          _controller.emitEvent(AutoGridDragStopEvent(movedNode));
          widget.onItemMoved?.call(movedNode);
        }
      }
      // If currentOwner is different, the target grid's onAccept will handle completion
    }

    // Clear the active drop target
    InterGridDragSession.clearActiveDropTarget();
    
    setState(() {
      _draggingId = null;
      _dragNode = null;
      _dragStartOffset = null;
    });
  }

  void _onDragCancel() {
    // Stop auto-scrolling
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;

    final session = InterGridDragSession.current;
    if (session != null && session.sourceGrid == this) {
      session.cancel();
    }
    
    // Clear the active drop target
    InterGridDragSession.clearActiveDropTarget();

    setState(() {
      _draggingId = null;
      _dragNode = null;
      _dragStartOffset = null;
    });
  }

  // --- Resize handling ---

  void _onResizeStart(AutoGridNode node, DragStartDetails details) {
    final engineNode = _controller.getNode(node.id);
    if (engineNode == null) return;

    engineNode.resizing = true;
    _controller.engine.beginUpdate(engineNode);

    // Emit resizeStart event
    _controller.emitEvent(AutoGridResizeStartEvent(engineNode));

    // Cache pixel rects for collision detection
    _controller.engine.cacheRects(
      _cellWidth,
      _cellHeight,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
    );

    setState(() {
      _resizingId = node.id;
      _resizeNode = engineNode.copyWith();
      // Initialize accumulated size in pixels from engine node
      _resizeAccumW = engineNode.w * _cellWidth;
      _resizeAccumH = engineNode.h * _cellHeight;
    });
  }

  void _onResizeUpdate(AutoGridNode node, DragUpdateDetails details) {
    final currentNode = _controller.getNode(node.id);
    if (currentNode == null || _resizeNode == null) return;

    // Accumulate delta in pixels
    _resizeAccumW += details.delta.dx;
    _resizeAccumH += details.delta.dy;

    // Convert accumulated pixels to grid units
    final newW = (_resizeAccumW / _cellWidth).round().clamp(
          currentNode.minW ?? 1,
          currentNode.maxW ?? widget.options.column,
        );
    final newH = (_resizeAccumH / _cellHeight).round().clamp(
          currentNode.minH ?? 1,
          currentNode.maxH ?? 100,
        );

    if (newW != currentNode.w || newH != currentNode.h) {
      _controller.updateWidget(node.id, w: newW, h: newH, resizing: true);
      // Emit resize event
      _controller.emitEvent(AutoGridResizeEvent(currentNode));
      setState(() {});
    }
  }

  void _onResizeEnd(AutoGridNode node) {
    if (_resizingId != null) {
      final engineNode = _controller.getNode(_resizingId!);
      if (engineNode != null) {
        engineNode.resizing = false;
        _controller.engine.endUpdate();
        // Emit resizeStop event
        _controller.emitEvent(AutoGridResizeStopEvent(engineNode));
        widget.onItemResized?.call(engineNode);
      }
    }

    setState(() {
      _resizingId = null;
      _resizeNode = null;
      _resizeAccumW = 0;
      _resizeAccumH = 0;
    });
  }

  // --- External drag handling (from AutoGridDraggable, NOT inter-grid) ---

  void _onExternalDragEnter(AutoGridDragData data, Offset globalOffset) {
    // Check if this is an inter-grid drag
    final session = InterGridDragSession.current;
    if (session != null && data.id == session.sourceNode.id) {
      // This is an inter-grid drag entering this grid
      _onInterGridEnter(globalOffset);
      return;
    }
    
    // External drag from AutoGridDraggable
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _cellWidth <= 0) return;

    final localOffset = renderBox.globalToLocal(globalOffset);
    final maxX = (widget.options.column - data.w).clamp(0, widget.options.column - 1);
    final gridX = ((localOffset.dx - widget.options.margin) / _cellWidth).round().clamp(0, maxX);
    final gridY = ((localOffset.dy - widget.options.margin) / _cellHeight).round();
    final clampedY = gridY < 0 ? 0 : gridY;

    final externalNode = AutoGridNode(
      id: data.id,
      x: gridX,
      y: clampedY,
      w: data.w,
      h: data.h,
      minW: data.minW,
      maxW: data.maxW,
      minH: data.minH,
      maxH: data.maxH,
      isExternal: true,
    );
    externalNode.moving = true;

    // Add to engine for collision detection
    _controller.engine.addNode(externalNode, triggerAddEvent: false);
    _controller.engine.beginUpdate(externalNode);
    _controller.engine.cacheRects(
      _cellWidth,
      _cellHeight,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
      widget.options.margin,
    );

    setState(() {
      _externalDragData = data;
      _externalDragNode = externalNode;
    });
  }

  void _onExternalDragMove(Offset globalOffset) {
    if (_externalDragData == null || _externalDragNode == null) return;

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _cellWidth <= 0) return;

    final localOffset = renderBox.globalToLocal(globalOffset);
    final margin = widget.options.margin;
    
    // Calculate widget top-left position (assume center grab point)
    final halfW = _externalDragNode!.w * _cellWidth / 2 - margin;
    final halfH = _externalDragNode!.h * _cellHeight / 2 - margin;
    final widgetTopLeft = Offset(
      localOffset.dx - halfW,
      localOffset.dy - halfH,
    );
    
    final maxX = (widget.options.column - _externalDragNode!.w).clamp(0, widget.options.column - 1);
    final gridX = ((widgetTopLeft.dx - margin) / _cellWidth).round().clamp(0, maxX);
    final gridY = ((widgetTopLeft.dy - margin) / _cellHeight).round();
    final clampedY = gridY < 0 ? 0 : gridY;

    if (_externalDragNode!.x != gridX || _externalDragNode!.y != clampedY) {
      final rect = PixelPosition(
        x: widgetTopLeft.dx,
        y: widgetTopLeft.dy,
        w: _externalDragNode!.w * _cellWidth - margin * 2,
        h: _externalDragNode!.h * _cellHeight - margin * 2,
      );
      
      _controller.engine.moveNode(
        _externalDragNode!,
        MoveOptions(x: gridX, y: clampedY, rect: rect),
      );
      
      setState(() {});
    }
  }

  void _onExternalDragLeave() {
    final session = InterGridDragSession.current;
    
    // Check if this is an inter-grid leave - session handles cleanup when entering another grid
    if (session != null && session.currentOwner == this && session.sourceGrid != this) {
      return;
    }
    
    // Cancel pending enter if leaving the grid we were about to enter
    if (session != null && session.pendingEnterGrid == this) {
      session.cancelPendingEnter();
    }
    
    // External drag from AutoGridDraggable is leaving
    if (_externalDragNode != null) {
      _controller.engine.endUpdate();
      _controller.engine.removeNode(_externalDragNode!, triggerEvent: false);
    }
    
    setState(() {
      _externalDragData = null;
      _externalDragNode = null;
    });
  }

  void _onExternalDrop(AutoGridDragData data) {
    if (_externalDragNode == null) return;

    final node = _externalDragNode!;
    
    _controller.engine.endUpdate();
    
    // Call the callback to get the widget
    final childWidget = widget.onExternalDrop?.call(data, node);
    
    if (childWidget != null) {
      // Accept the drop - clean up node flags
      node.isExternal = false;
      node.moving = false;
      _controller.engine.cleanupNode(node);
      
      // Emit dropped event (external drop, no previous node)
      _controller.emitEvent(AutoGridDroppedEvent(newNode: node));
      
      // Store the widget for rendering
      _droppedWidgets[data.id] = childWidget;
    } else {
      // Reject the drop
      _controller.engine.removeNode(node, triggerEvent: false);
    }

    setState(() {
      _externalDragData = null;
      _externalDragNode = null;
    });
  }

  // --- Inter-grid drag handling ---

  void _onInterGridEnter(Offset globalOffset) {
    final session = InterGridDragSession.current;
    if (session == null) return;
    
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _cellWidth <= 0) return;

    final localOffset = renderBox.globalToLocal(globalOffset);
    final margin = widget.options.margin;
    
    // Use grab offset from session for consistent positioning
    final widgetTopLeft = Offset(
      localOffset.dx - session.grabOffset.dx,
      localOffset.dy - session.grabOffset.dy,
    );
    
    final w = session.sourceNode.w;
    final maxX = (widget.options.column - w).clamp(0, widget.options.column - 1);
    final gridX = ((widgetTopLeft.dx - margin) / _cellWidth).round().clamp(0, maxX);
    final gridY = ((widgetTopLeft.dy - margin) / _cellHeight).round();
    final clampedY = gridY < 0 ? 0 : gridY;

    // Cancel any pending enter since we're entering this grid now
    session.cancelPendingEnter();

    // Enter this grid - session handles removing from previous grid and adding clone
    // Unified path: all drags (same-grid or inter-grid) use immediate entry
    final clone = session.enterGrid(this, gridX, clampedY);
    
    // Trigger initial collision detection by calling moveNode with forceCollide
    // Without forceCollide, moveNode skips if position matches (which it does since
    // enterGrid just created the node at this position)
    if (clone != null) {
      final rect = PixelPosition(
        x: widgetTopLeft.dx,
        y: widgetTopLeft.dy,
        w: clone.w * _cellWidth - margin * 2,
        h: clone.h * _cellHeight - margin * 2,
      );
      session.updatePosition(gridX, clampedY, rect, forceCollide: true);
    }
    
    setState(() {});
  }

  void _onInterGridReenter(Offset globalOffset) {
    final session = InterGridDragSession.current;
    if (session == null || session.sourceGrid != this) return;
    
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _cellWidth <= 0) return;

    final localOffset = renderBox.globalToLocal(globalOffset);
    final margin = widget.options.margin;
    
    final widgetTopLeft = Offset(
      localOffset.dx - session.grabOffset.dx,
      localOffset.dy - session.grabOffset.dy,
    );
    
    final w = session.sourceNode.w;
    final maxX = (widget.options.column - w).clamp(0, widget.options.column - 1);
    final gridX = ((widgetTopLeft.dx - margin) / _cellWidth).round().clamp(0, maxX);
    final gridY = ((widgetTopLeft.dy - margin) / _cellHeight).round();
    final clampedY = gridY < 0 ? 0 : gridY;

    // Re-enter source grid
    final node = session.enterGrid(this, gridX, clampedY);
    
    // Trigger initial collision detection with forceCollide
    if (node != null) {
      // Calculate opt.rect for moveNode - this is "where we are now"
      // Note: widgetTopLeft can be negative when re-entering from outside the grid,
      // so we clamp it to ensure valid pixel coordinates within the grid.
      final clampedX = widgetTopLeft.dx.clamp(0.0, (widget.options.column - node.w) * _cellWidth);
      final clampedPixelY = widgetTopLeft.dy.clamp(0.0, double.infinity);
      
      final rect = PixelPosition(
        x: clampedX,
        y: clampedPixelY,
        w: node.w * _cellWidth - margin * 2,
        h: node.h * _cellHeight - margin * 2,
      );
      
      // DO NOT set node.rect here! cacheRects in _reenterSourceGrid already set
      // node.rect correctly based on the clamped grid position (gridX, clampedY).
      // node.rect is "where we started" for directionCollideCoverage.
      // Setting it to a negative or out-of-bounds position breaks collision detection.
      
      session.updatePosition(gridX, clampedY, rect, forceCollide: true);
    }
    
    setState(() {});
  }

  void _onInterGridMove(Offset globalOffset) {
    final session = InterGridDragSession.current;
    if (session == null || session.currentOwner != this) return;
    
    // Skip if grab offset hasn't been computed yet (happens on first frame
    // when DragTarget.onMove fires before Draggable.onDragUpdate)
    if (session.grabOffset == Offset.zero && session.sourceGrid == this) return;
    
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || _cellWidth <= 0) return;

    final localOffset = renderBox.globalToLocal(globalOffset);
    final margin = widget.options.margin;
    
    final widgetTopLeft = Offset(
      localOffset.dx - session.grabOffset.dx,
      localOffset.dy - session.grabOffset.dy,
    );
    
    final activeNode = session.activeNode;
    if (activeNode == null) return;
    
    final maxX = (widget.options.column - activeNode.w).clamp(0, widget.options.column - 1);
    final gridX = ((widgetTopLeft.dx - margin) / _cellWidth).round().clamp(0, maxX);
    final gridY = ((widgetTopLeft.dy - margin) / _cellHeight).round();
    final clampedY = gridY < 0 ? 0 : gridY;
    if (activeNode.x != gridX || activeNode.y != clampedY) {
      final rect = PixelPosition(
        x: widgetTopLeft.dx,
        y: widgetTopLeft.dy,
        w: activeNode.w * _cellWidth - margin * 2,
        h: activeNode.h * _cellHeight - margin * 2,
      );
      
      session.updatePosition(gridX, clampedY, rect);
      setState(() {});
    }
  }

  void _onInterGridDrop(AutoGridDragData data) {
    final session = InterGridDragSession.current;
    if (session == null || session.currentOwner != this) return;
    
    final activeNode = session.activeNode;
    if (activeNode == null) return;
    
    // Capture source node before completing session (for dropped event)
    final previousNode = session.sourceNode;
    
    // Call onExternalDrop callback if provided (for custom widget handling)
    final childWidget = widget.onExternalDrop?.call(data, activeNode);
    
    // Store the widget for rendering if provided
    if (childWidget != null) {
      _droppedWidgets[data.id] = childWidget;
    }
    
    // Complete the session - this handles engine cleanup and notifies source
    session.complete();
    
    // Emit dropped event (inter-grid drop, has previous node from source)
    _controller.emitEvent(AutoGridDroppedEvent(
      previousNode: previousNode,
      newNode: activeNode,
    ));
    
    setState(() {});
  }
}

/// A draggable widget that can be dropped onto a AutoGrid
class AutoGridDraggable extends StatelessWidget {
  /// The data to transfer when dropped
  final AutoGridDragData data;

  /// The widget to display during drag
  final Widget feedback;

  /// The widget to display when not dragging
  final Widget child;

  /// Optional child shown in place when dragging
  final Widget? childWhenDragging;

  /// Called when drag starts
  final VoidCallback? onDragStarted;

  /// Called when drag ends (whether accepted or not)
  final void Function(DraggableDetails)? onDragEnd;

  /// Called when drag is cancelled
  final VoidCallback? onDraggableCanceled;

  const AutoGridDraggable({
    super.key,
    required this.data,
    required this.feedback,
    required this.child,
    this.childWhenDragging,
    this.onDragStarted,
    this.onDragEnd,
    this.onDraggableCanceled,
  });

  @override
  Widget build(BuildContext context) {
    return Draggable<AutoGridDragData>(
      data: data,
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(4),
        child: feedback,
      ),
      childWhenDragging: childWhenDragging ?? Opacity(opacity: 0.5, child: child),
      onDragStarted: onDragStarted,
      onDragEnd: onDragEnd,
      onDraggableCanceled: (_, __) => onDraggableCanceled?.call(),
      child: child,
    );
  }
}
