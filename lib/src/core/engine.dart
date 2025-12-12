// AutoGridEngine - Pure Dart layout engine with no Flutter dependencies
// Ported from autogrid.js autogrid-engine.ts v12.4.0
// Handles collision detection, node positioning, packing, and layout caching

import 'events.dart';
import 'types.dart';
import 'utils.dart';

/// Callback for when nodes change
typedef OnChangeCB = void Function(List<AutoGridNode> changedNodes);

/// Callback for engine events
typedef OnEventCB = void Function(AutoGridEvent event);

/// The core engine that handles all grid layout calculations
class AutoGridEngine {
  /// Number of columns in the grid
  int column;
  
  /// Maximum rows (0 = unlimited)
  int maxRow;
  
  /// Float mode - when true, items don't pack to top
  bool _float;
  
  /// All nodes in the grid
  final List<AutoGridNode> _nodes = [];
  
  /// Nodes added during current operation
  final List<AutoGridNode> addedNodes = [];
  
  /// Nodes removed during current operation  
  final List<AutoGridNode> removedNodes = [];
  
  /// Callback for change notifications
  OnChangeCB? onChange;

  /// Callback for event notifications
  OnEventCB? onEvent;

  /// Batch mode flag - when true, layout updates are deferred
  bool _batchMode = false;
  
  /// Previous float value before batch mode
  bool? _prevFloat;

  /// Default column count (used for layout caching)
  int defaultColumn = 12;

  /// Cached layouts for different column counts (column -> list of snapshots)
  Map<int, List<AutoGridNodeSnapshot>>? _layouts;

  /// Flag during column resize to skip certain operations
  bool _inColumnResize = false;

  /// Skip cache update flag (when grid.load() already cached)
  bool skipCacheUpdate = false;

  /// True if we have some locked items
  bool _hasLocked = false;

  /// Set during loading (sorted) so item gets added AFTER collision nodes
  final bool _loading = false;

  /// Internal ID sequence counter
  static int _idSeq = 0;

  AutoGridEngine({
    this.column = 12,
    this.maxRow = 0,
    bool float = false,
    List<AutoGridNode>? nodes,
    this.onChange,
    this.onEvent,
  }) : _float = float {
    if (column > defaultColumn) defaultColumn = column;
    if (nodes != null) {
      for (final node in nodes) {
        // Prepare each node to assign internalId and validate
        prepareNode(node);
        _nodes.add(node);
      }
    }
  }

  /// Get all nodes (unmodifiable view)
  List<AutoGridNode> get nodes => List.unmodifiable(_nodes);

  /// Get/set batch mode
  bool get batchMode => _batchMode;

  /// Get/set float mode
  bool get float => _float;
  set float(bool value) {
    if (_float == value) return;
    _float = value;
    if (!value) {
      _packNodes();
      _notify();
    }
  }

  /// Enable/disable batch mode for multiple operations
  /// When enabled, layout updates are deferred until batch mode is disabled.
  AutoGridEngine batchUpdate([bool flag = true, bool doPack = true]) {
    if (_batchMode == flag) return this;
    _batchMode = flag;

    if (flag) {
      _prevFloat = _float;
      _float = true; // Let things go anywhere for now
      cleanNodes();
      saveInitial(); // Save starting positions
    } else {
      _float = _prevFloat ?? false;
      _prevFloat = null;
      if (doPack) _packNodes();
      _notify();
    }
    return this;
  }

  /// Check if we should use entire row for collision checking
  bool _useEntireRowArea(AutoGridNode node, GridPosition nn) {
    return (!float || _batchMode && _prevFloat != true) && 
           !_hasLocked && 
           (!node.moving || node.skipDown || nn.y <= node.y);
  }

  /// Return the first node that collides with the given area
  AutoGridNode? collide(AutoGridNode skip, [GridPosition? area, AutoGridNode? skip2]) {
    area ??= skip.position;
    final skipId = skip.internalId;
    final skip2Id = skip2?.internalId;
    
    for (final n in _nodes) {
      if (n.internalId == skipId) continue;
      if (skip2Id != null && n.internalId == skip2Id) continue;
      if (n.temporaryRemoved) continue; // Skip nodes temporarily removed (dragged to another grid)
      if (AutoGridUtils.isNodeIntercepted(n, area)) {
        return n;
      }
    }
    return null;
  }

  /// Return all nodes that collide with the given area
  List<AutoGridNode> collideAll(AutoGridNode skip, [GridPosition? area, AutoGridNode? skip2]) {
    area ??= skip.position;
    final skipId = skip.internalId;
    final skip2Id = skip2?.internalId;
    final result = <AutoGridNode>[];
    
    for (final n in _nodes) {
      if (n.internalId == skipId) continue;
      if (skip2Id != null && n.internalId == skip2Id) continue;
      if (n.temporaryRemoved) continue; // Skip nodes temporarily removed (dragged to another grid)
      if (AutoGridUtils.isNodeIntercepted(n, area)) {
        result.add(n);
      }
    }
    return result;
  }

  /// Does a pixel coverage collision based on where we started
  /// Returns the node with most coverage > 50%
  AutoGridNode? directionCollideCoverage(
    AutoGridNode node, 
    MoveOptions o, 
    List<AutoGridNode> collides,
  ) {
    if (o.rect == null || node.rect == null) return null;
    
    final r0 = node.rect!; // Where we started
    final r = o.rect!.copyWith(); // Where we are

    // Update dragged rect to show where it's coming from
    if (r.y > r0.y) {
      r.h += r.y - r0.y;
      r.y = r0.y;
    } else {
      r.h += r0.y - r.y;
    }
    if (r.x > r0.x) {
      r.w += r.x - r0.x;
      r.x = r0.x;
    } else {
      r.w += r0.x - r.x;
    }

    AutoGridNode? collideNode;
    double overMax = 0.5; // Need >50%

    for (final n in collides) {
      if (n.locked || n.rect == null) break;
      
      final r2 = n.rect!;
      double yOver = double.maxFinite;
      double xOver = double.maxFinite;

      // Compute overlap % based on direction
      if (r0.y < r2.y) {
        // From above
        yOver = ((r.y + r.h) - r2.y) / r2.h;
      } else if (r0.y + r0.h > r2.y + r2.h) {
        // From below
        yOver = ((r2.y + r2.h) - r.y) / r2.h;
      }
      if (r0.x < r2.x) {
        // From left
        xOver = ((r.x + r.w) - r2.x) / r2.w;
      } else if (r0.x + r0.w > r2.x + r2.w) {
        // From right
        xOver = ((r2.x + r2.w) - r.x) / r2.w;
      }

      final over = xOver < yOver ? xOver : yOver;
      if (over > overMax) {
        overMax = over;
        collideNode = n;
      }
    }
    
    return collideNode;
  }

  /// Cache pixel rectangles for all nodes (for collision detection during drag)
  AutoGridEngine cacheRects(
    double w, double h, 
    double top, double right, double bottom, double left,
  ) {
    for (final n in _nodes) {
      n.rect = PixelPosition(
        y: n.y * h + top,
        x: n.x * w + left,
        w: n.w * w - left - right,
        h: n.h * h - top - bottom,
      );
    }
    return this;
  }

  /// Attempt to swap two nodes if they meet swapping criteria
  bool? swap(AutoGridNode a, AutoGridNode b) {
    // Don't swap with locked nodes
    if (b.locked || a.locked) return false;
    
    // Can't swap if both nodes are at the exact same position - this happens
    // when a node re-enters its source grid and another node has filled its spot.
    // In this case, we need to push 'b' out of the way instead of swapping.
    if (a.x == b.x && a.y == b.y) {
      return null; // Return null to signal swap not applicable, allowing fallback to push
    }

    void doSwap() {
      final bx = b.x;
      final by = b.y;
      b.x = a.x;
      b.y = a.y;
      
      if (a.h != b.h) {
        a.x = bx;
        a.y = b.y + b.h;
      } else if (a.w != b.w) {
        a.x = b.x + b.w;
        a.y = by;
      } else {
        a.x = bx;
        a.y = by;
      }
      a.dirty = true;
      b.dirty = true;
    }

    bool? touching;

    // Same size and same row/column, and touching
    if (a.w == b.w && a.h == b.h && (a.x == b.x || a.y == b.y)) {
      touching = AutoGridUtils.isNodeTouching(a, b);
      if (touching) {
        doSwap();
        return true;
      }
    }
    if (touching == false) return null;

    // Same columns (different height) and touching
    if (a.w == b.w && a.x == b.x) {
      touching ??= AutoGridUtils.isNodeTouching(a, b);
      if (touching) {
        // Ensure a is first
        var nodeA = a;
        var nodeB = b;
        if (b.y < a.y) {
          nodeA = b;
          nodeB = a;
        }
        final bx = nodeB.x;
        nodeB.x = nodeA.x;
        nodeB.y = nodeA.y;
        nodeA.x = bx;
        nodeA.y = nodeB.y + nodeB.h;
        nodeA.dirty = true;
        nodeB.dirty = true;
        return true;
      }
    }
    if (touching == false) return null;

    // Same row (different width) and touching
    if (a.h == b.h && a.y == b.y) {
      touching ??= AutoGridUtils.isNodeTouching(a, b);
      if (touching) {
        var nodeA = a;
        var nodeB = b;
        if (b.x < a.x) {
          nodeA = b;
          nodeB = a;
        }
        final by = nodeB.y;
        nodeB.x = nodeA.x;
        nodeB.y = nodeA.y;
        nodeA.x = nodeB.x + nodeB.w;
        nodeA.y = by;
        nodeA.dirty = true;
        nodeB.dirty = true;
        return true;
      }
    }

    return false;
  }

  /// Check if the specified area is empty
  bool isAreaEmpty(int x, int y, int w, int h) {
    final nn = GridPosition(x: x, y: y, w: w, h: h);
    return collide(AutoGridNode(id: '_test', x: x, y: y, w: w, h: h), nn) == null;
  }

  /// Re-layout grid items to reclaim empty space
  AutoGridEngine compact([CompactMode layout = CompactMode.compact, bool doSort = true]) {
    if (_nodes.isEmpty) return this;
    if (doSort) sortNodes();
    
    final wasBatch = _batchMode;
    if (!wasBatch) batchUpdate();
    final wasColumnResize = _inColumnResize;
    if (!wasColumnResize) _inColumnResize = true;

    final copyNodes = List<AutoGridNode>.from(_nodes);
    _nodes.clear();

    for (var i = 0; i < copyNodes.length; i++) {
      final n = copyNodes[i];
      AutoGridNode? after;
      if (!n.locked) {
        n.autoPosition = true;
        if (layout == CompactMode.list && i > 0) {
          after = copyNodes[i - 1];
        }
      }
      addNode(n, triggerAddEvent: false, after: after);
    }

    if (!wasColumnResize) _inColumnResize = false;
    if (!wasBatch) batchUpdate(false);
    return this;
  }

  /// Sort nodes by position (y first, then x)
  AutoGridEngine sortNodes([int dir = 1]) {
    AutoGridUtils.sortInPlace(_nodes, dir: dir);
    return this;
  }

  /// Pack nodes using top gravity (move up to fill gaps)
  AutoGridEngine _packNodes() {
    if (_batchMode) return this;
    sortNodes();

    if (_float) {
      // Restore original Y pos in float mode
      for (final n in _nodes) {
        if (n.updating || n.orig == null || n.y == n.orig!.y) continue;
        var newY = n.y;
        while (newY > n.orig!.y) {
          newY--;
          final testPos = GridPosition(x: n.x, y: newY, w: n.w, h: n.h);
          if (collide(n, testPos) == null) {
            n.dirty = true;
            n.y = newY;
          }
        }
      }
    } else {
      // Top gravity pack
      for (var i = 0; i < _nodes.length; i++) {
        final n = _nodes[i];
        if (n.locked || n.moving) continue;
        
        while (n.y > 0) {
          final newY = i == 0 ? 0 : n.y - 1;
          final testPos = GridPosition(x: n.x, y: newY, w: n.w, h: n.h);
          final canBeMoved = i == 0 || collide(n, testPos) == null;
          if (!canBeMoved) break;
          
          n.dirty = (n.y != newY);
          n.y = newY;
        }
      }
    }
    return this;
  }

  /// Prepare and validate node coordinates for the current grid
  /// Note: Unlike JS version, Dart has typed fields, so x/y are always set (defaults to 0)
  /// The autoPosition flag handles the "undefined position" case
  AutoGridNode prepareNode(AutoGridNode node, [bool resizing = false]) {
    // Assign internal ID if not set
    node.internalId ??= _idSeq++;

    // Sanitize min/max (remove zero values)
    if (node.minW != null && node.minW == 0) node.minW = null;
    if (node.minH != null && node.minH == 0) node.minH = null;
    if (node.maxW != null && node.maxW == 0) node.maxW = null;
    if (node.maxH != null && node.maxH == 0) node.maxH = null;

    // Set defaults
    if (node.w < 1) node.w = 1;
    if (node.h < 1) node.h = 1;
    if (node.x < 0) node.x = 0;
    if (node.y < 0) node.y = 0;

    // Clamp to grid bounds (also applies min/max constraints)
    nodeBoundFix(node, resizing);

    return node;
  }

  /// Fix node bounds to grid constraints
  AutoGridEngine nodeBoundFix(AutoGridNode node, [bool resizing = false]) {
    final before = node.orig ?? node.position;

    // Apply min/max constraints first
    if (node.maxW != null) node.w = node.w < node.maxW! ? node.w : node.maxW!;
    if (node.maxH != null) node.h = node.h < node.maxH! ? node.h : node.maxH!;
    if (node.minW != null) node.w = node.w > node.minW! ? node.w : node.minW!;
    if (node.minH != null) node.h = node.h > node.minH! ? node.h : node.minH!;

    // If user loaded a larger than allowed widget for current # of columns,
    // remember its position & width so we can restore back (1 -> 12 column) #1655 #1985
    // IFF we're not in the middle of column resizing!
    final saveOrig = node.x + node.w > column;
    if (saveOrig && column < defaultColumn && !_inColumnResize && !skipCacheUpdate && 
        node.internalId != null && findCacheLayout(node, defaultColumn) == -1) {
      final copyX = node.autoPosition ? -1 : (node.x < defaultColumn - 1 ? node.x : defaultColumn - 1);
      final copyY = node.autoPosition ? -1 : node.y;
      final copyW = node.w < defaultColumn ? node.w : defaultColumn;
      cacheOneLayout(AutoGridNode(
        id: node.id,
        internalId: node.internalId,
        x: copyX,
        y: copyY,
        w: copyW,
        h: node.h,
        autoPosition: node.autoPosition,
      ), defaultColumn);
    }

    // Clamp width
    if (node.w > column) node.w = column;
    if (node.w < 1) node.w = 1;

    // Clamp height
    if (maxRow > 0 && node.h > maxRow) node.h = maxRow;
    if (node.h < 1) node.h = 1;

    // Clamp x
    if (node.x < 0) node.x = 0;
    if (node.y < 0) node.y = 0;
    
    if (node.x + node.w > column) {
      if (resizing) {
        node.w = column - node.x;
      } else {
        node.x = column - node.w;
      }
    }

    // Clamp y
    if (maxRow > 0 && node.y + node.h > maxRow) {
      if (resizing) {
        node.h = maxRow - node.y;
      } else {
        node.y = maxRow - node.h;
      }
    }

    if (!AutoGridUtils.samePos(node.position, before)) {
      node.dirty = true;
    }

    return this;
  }
  
  /// Find a node's layout in the cache for a given column count
  /// Returns -1 if not found
  int findCacheLayout(AutoGridNode n, int col) {
    if (_layouts == null || _layouts![col] == null) return -1;
    return _layouts![col]!.indexWhere((l) => l.internalId == n.internalId);
  }

  /// Get list of dirty nodes (modified since last clean)
  List<AutoGridNode> getDirtyNodes([bool verify = false]) {
    if (verify) {
      return _nodes.where((n) => n.dirty && (n.orig == null || !AutoGridUtils.samePos(n.position, n.orig!))).toList();
    }
    return _nodes.where((n) => n.dirty).toList();
  }

  /// Notify listeners of changes (internal)
  AutoGridEngine _notify([List<AutoGridNode>? removedNodesArg]) {
    if (_batchMode) return this;
    
    // Fire added event
    if (addedNodes.isNotEmpty && onEvent != null) {
      onEvent!(AutoGridAddedEvent(List.unmodifiable(addedNodes)));
      addedNodes.clear();
    }
    
    // Fire removed event
    if (removedNodes.isNotEmpty && onEvent != null) {
      onEvent!(AutoGridRemovedEvent(List.unmodifiable(removedNodes)));
      removedNodes.clear();
    }
    
    // Fire change event for dirty nodes
    final dirtyNodes = getDirtyNodes();
    if (dirtyNodes.isNotEmpty && onEvent != null) {
      onEvent!(AutoGridChangeEvent(dirtyNodes));
    }
    
    // Also call legacy onChange for compatibility
    if (onChange != null) {
      final allChanges = <AutoGridNode>[...(removedNodesArg ?? []), ...dirtyNodes];
      onChange!(allChanges);
    }
    
    return this;
  }
  
  /// Emit an event to listeners
  void emitEvent(AutoGridEvent event) {
    onEvent?.call(event);
  }

  /// Clean dirty state from all nodes
  AutoGridEngine cleanNodes() {
    if (_batchMode) return this;
    for (final n in _nodes) {
      n.dirty = false;
      n.lastTried = null;
    }
    return this;
  }

  /// Save initial positions of all nodes (for tracking real dirty state)
  AutoGridEngine saveInitial() {
    for (final n in _nodes) {
      n.orig = GridPosition(x: n.x, y: n.y, w: n.w, h: n.h);
      n.dirty = false;
    }
    _hasLocked = _nodes.any((n) => n.locked);
    return this;
  }

  /// Restore all nodes to their initial values
  AutoGridEngine restoreInitial() {
    for (final n in _nodes) {
      if (n.orig == null || AutoGridUtils.samePos(n.position, n.orig!)) continue;
      AutoGridUtils.copyPosToNode(n, n.orig!);
      n.dirty = true;
    }
    _notify();
    return this;
  }

  /// Find an empty position for the given node dimensions
  bool findEmptyPosition(AutoGridNode node, [List<AutoGridNode>? nodeList, int? col, AutoGridNode? after]) {
    nodeList ??= _nodes;
    col ??= column;
    
    final start = after != null 
        ? after.y * col + (after.x + after.w) 
        : 0;
    
    for (var i = start; ; i++) {
      final x = i % col;
      final y = i ~/ col;
      
      if (x + node.w > col) continue;
      
      final box = GridPosition(x: x, y: y, w: node.w, h: node.h);
      if (!nodeList.any((n) => AutoGridUtils.isNodeIntercepted(n, box))) {
        if (node.x != x || node.y != y) node.dirty = true;
        node.x = x;
        node.y = y;
        node.autoPosition = false;
        return true;
      }
    }
  }

  /// Fix collisions for a node moving to a new position
  bool _fixCollisions(AutoGridNode node, [GridPosition? nnIn, AutoGridNode? collideNode, MoveOptions opt = const MoveOptions()]) {
    var nn = nnIn ?? node.position;
    sortNodes(-1); // From last to first

    collideNode ??= collide(node, nn);
    if (collideNode == null) return false;

    // Swap check: if actively moving in gravity mode
    if (node.moving && !opt.nested && !_float) {
      final swapped = swap(node, collideNode);
      if (swapped == true) return true;
    }

    // Use entire row for collision checking to prevent leapfrogging
    var area = nn;
    if (!_loading && _useEntireRowArea(node, nn)) {
      area = GridPosition(x: 0, w: column, y: nn.y, h: nn.h);
      collideNode = collide(node, area, opt.skip);
    }

    var didMove = false;
    var counter = 0;

    while (true) {
      collideNode ??= collide(node, area, opt.skip);
      if (collideNode == null) break;

      if (counter++ > _nodes.length * 2) {
        throw StateError('Infinite collide check');
      }

      bool moved;
      
      // If colliding with locked item OR loading OR moving down with top gravity
      // (and collide could move up to take the space we're vacating)
      if (collideNode.locked || _loading || 
          (node.moving && !node.skipDown && nn.y > node.y && !_float &&
           (collide(collideNode, GridPosition(x: collideNode.x, y: node.y, w: collideNode.w, h: collideNode.h), node) == null ||
            collide(collideNode, GridPosition(x: collideNode.x, y: nn.y - collideNode.h, w: collideNode.w, h: collideNode.h), node) == null))) {
        
        node.skipDown = node.skipDown || nn.y > node.y;
        final newY = collideNode.y + collideNode.h;
        final newNN = GridPosition(x: nn.x, y: newY, w: nn.w, h: nn.h);
        
        // Check if we already moved to this position
        if (_loading && AutoGridUtils.sameNodePos(node, newNN)) {
          moved = true;
        } else {
          moved = moveNode(node, MoveOptions(
            x: newNN.x, y: newNN.y, w: newNN.w, h: newNN.h,
            nested: true, pack: false,
          ));
        }

        if ((collideNode.locked || _loading) && moved) {
          // Update our desired location
          nn = GridPosition(x: node.x, y: node.y, w: node.w, h: node.h);
        } else if (!collideNode.locked && moved && opt.pack) {
          _packNodes();
          nn = GridPosition(x: nn.x, y: collideNode.y + collideNode.h, w: nn.w, h: nn.h);
          AutoGridUtils.copyPosToNode(node, nn);
        }
        didMove = didMove || moved;
      } else {
        // Move collide down after where we will be
        moved = moveNode(collideNode, MoveOptions(
          x: collideNode.x,
          y: nn.y + nn.h,
          w: collideNode.w,
          h: collideNode.h,
          skip: node,
          nested: true,
          pack: false,
        ));
      }

      if (!moved) return didMove;
      collideNode = null;
    }
    return didMove;
  }

  /// Add a node to the grid
  AutoGridNode addNode(AutoGridNode node, {bool triggerAddEvent = false, AutoGridNode? after}) {
    // Check for duplicate
    final dup = _nodes.where((n) => n.internalId == node.internalId).firstOrNull;
    if (dup != null) return dup;

    // Prepare node
    if (_inColumnResize) {
      nodeBoundFix(node);
    } else {
      prepareNode(node);
    }
    node.temporaryRemoved = false;
    node.removeDOM = false;

    var skipCollision = false;
    if (node.autoPosition && findEmptyPosition(node, _nodes, column, after)) {
      node.autoPosition = false;
      skipCollision = true;
    }

    _nodes.add(node);
    if (triggerAddEvent) addedNodes.add(node);

    if (!skipCollision) _fixCollisions(node);
    if (!_batchMode) {
      _packNodes();
      _notify();
    }
    return node;
  }

  /// Remove a node from the grid
  AutoGridEngine removeNode(AutoGridNode node, {bool removeDOM = true, bool triggerEvent = false}) {
    final found = _nodes.where((n) => n.internalId == node.internalId).firstOrNull;
    if (found == null) return this;

    if (triggerEvent) removedNodes.add(node);
    if (removeDOM) node.removeDOM = true;
    
    _nodes.removeWhere((n) => n.internalId == node.internalId);
    if (!node.isAboutToRemove) _packNodes();
    _notify([node]);
    return this;
  }

  /// Remove all nodes from the grid
  AutoGridEngine removeAll({bool removeDOM = true, bool triggerEvent = true}) {
    _layouts = null;
    if (_nodes.isEmpty) return this;

    if (removeDOM) {
      for (final n in _nodes) {
        n.removeDOM = true;
      }
    }

    final removed = List<AutoGridNode>.from(_nodes);
    if (triggerEvent) {
      removedNodes.addAll(removed);
    }
    _nodes.clear();
    return _notify(removed);
  }

  /// Check if position changed after applying constraints
  bool changedPosConstrain(AutoGridNode node, MoveOptions p) {
    final x = p.x ?? node.x;
    final y = p.y ?? node.y;
    final w = p.w ?? node.w;
    final h = p.h ?? node.h;
    
    if (node.x != x || node.y != y) return true;

    // Check constrained w,h
    var constrainedW = w;
    var constrainedH = h;
    if (node.maxW != null) constrainedW = constrainedW < node.maxW! ? constrainedW : node.maxW!;
    if (node.maxH != null) constrainedH = constrainedH < node.maxH! ? constrainedH : node.maxH!;
    if (node.minW != null) constrainedW = constrainedW > node.minW! ? constrainedW : node.minW!;
    if (node.minH != null) constrainedH = constrainedH > node.minH! ? constrainedH : node.minH!;

    return node.w != constrainedW || node.h != constrainedH;
  }

  /// Move a node to a new position
  /// Note: locked nodes CAN be moved via this API (locked only prevents being pushed by others)
  /// Returns a record of (moved, updatedOptions) where updatedOptions contains collide info
  (bool, MoveOptions) moveNodeWithOptions(AutoGridNode node, MoveOptions o) {
    // Respect explicit pack setting for nested calls (they always pass pack: false)
    // For top-level calls, default to packing if not in batch mode
    var shouldPack = o.pack;
    if (o.nested) {
      // Nested call - respect the explicit pack setting (always false for collision handling)
      shouldPack = o.pack;
    } else if (!_batchMode) {
      // Top-level call, not in batch mode - always pack
      shouldPack = true;
    }

    // Apply defaults
    final x = o.x ?? node.x;
    final y = o.y ?? node.y;
    final w = o.w ?? node.w;
    final h = o.h ?? node.h;
    final resizing = node.w != w || node.h != h;

    // Create target position with constraints
    var nn = GridPosition(x: x, y: y, w: w, h: h);
    
    // Apply min/max constraints
    var nnW = nn.w;
    var nnH = nn.h;
    if (node.minW != null) nnW = nnW > node.minW! ? nnW : node.minW!;
    if (node.maxW != null) nnW = nnW < node.maxW! ? nnW : node.maxW!;
    if (node.minH != null) nnH = nnH > node.minH! ? nnH : node.minH!;
    if (node.maxH != null) nnH = nnH < node.maxH! ? nnH : node.maxH!;
    nn = GridPosition(x: nn.x, y: nn.y, w: nnW, h: nnH);

    // Apply grid bounds
    final tempNode = AutoGridNode(id: '_temp', x: nn.x, y: nn.y, w: nn.w, h: nn.h);
    nodeBoundFix(tempNode, resizing);
    nn = tempNode.position;

    var opt = o;
    if (!opt.forceCollide && AutoGridUtils.sameNodePos(node, nn)) {
      return (false, opt);
    }

    final prevPos = node.position;

    // Check for collisions
    final collides = collideAll(node, nn, opt.skip);
    var needToMove = true;

    if (collides.isNotEmpty) {
      final activeDrag = node.moving && !opt.nested;
      AutoGridNode? collideNode;
      
      if (activeDrag) {
        // Try coverage-based collision detection first
        collideNode = directionCollideCoverage(node, opt, collides);
        // If coverage check failed (missing rect data), fallback to first collider
        // This ensures collisions are still resolved even without pixel rect info
        collideNode ??= collides.first;
      } else {
        collideNode = collides.first;
      }

      // Save the collide node for later use (e.g., swap fallback in moveNodeCheck)
      opt = opt.copyWith(collide: collideNode);
      needToMove = !_fixCollisions(node, nn, collideNode, opt);
    }

    // Now move and repack
    if (needToMove && !AutoGridUtils.sameNodePos(node, nn)) {
      node.dirty = true;
      AutoGridUtils.copyPosToNode(node, nn);
    }

    if (shouldPack) {
      _packNodes();
      _notify();
    }

    return (!AutoGridUtils.samePos(node.position, prevPos), opt);
  }

  /// Move a node to a new position
  /// Note: locked nodes CAN be moved via this API (locked only prevents being pushed by others)
  bool moveNode(AutoGridNode node, MoveOptions o) {
    final (moved, _) = moveNodeWithOptions(node, o);
    return moved;
  }

  /// Check if node can be moved considering layout constraints
  bool moveNodeCheck(AutoGridNode node, MoveOptions o) {
    if (!changedPosConstrain(node, o)) return false;
    final opts = o.copyWith(pack: true);

    // Simple case: no maxRow
    if (maxRow == 0) {
      return moveNode(node, opts);
    }

    // Complex case: clone engine to test move
    AutoGridNode? clonedNode;
    final clone = AutoGridEngine(
      column: column,
      float: float,
      nodes: _nodes.map((n) {
        if (n.internalId == node.internalId) {
          clonedNode = n.copyWith();
          return clonedNode!;
        }
        return n.copyWith();
      }).toList(),
    );

    if (clonedNode == null) return false;

    // Check if move is valid - use moveNodeWithOptions to get updated collide info
    final (moved, updatedOpts) = clone.moveNodeWithOptions(clonedNode!, opts);
    final canMove = moved && clone.getRow() <= (getRow() > maxRow ? getRow() : maxRow);

    // Try swap fallback using collide from the move attempt
    if (!canMove && !o.resizing && updatedOpts.collide != null) {
      final collideSource = _nodes.where((n) => n.internalId == updatedOpts.collide!.internalId).firstOrNull;
      if (collideSource != null && swap(node, collideSource) == true) {
        _notify();
        return true;
      }
    }

    if (!canMove) return false;

    // Apply changes from clone
    for (final c in clone._nodes) {
      if (!c.dirty) continue;
      final n = _nodes.where((a) => a.internalId == c.internalId).firstOrNull;
      if (n == null) continue;
      AutoGridUtils.copyPosToNode(n, c.position);
      n.dirty = true;
    }
    _notify();
    return true;
  }

  /// Check if node will fit in grid (considering maxRow)
  bool willItFit(AutoGridNode node) {
    node.willFitPos = null;
    if (maxRow == 0) return true;

    // Clone engine without maxRow to test
    final clone = AutoGridEngine(
      column: column,
      float: float,
      nodes: _nodes.map((n) => n.copyWith()).toList(),
    );

    final n = node.copyWith();
    cleanupNode(n);
    clone.addNode(n);

    if (clone.getRow() <= maxRow) {
      node.willFitPos = n.position;
      return true;
    }
    return false;
  }

  /// Get current row count
  /// When a node is moving, includes an extra padding row below it to prevent
  /// other nodes from filling that space during drag (causes jitter in nested grids).
  int getRow() {
    var maxY = 0;
    for (final n in _nodes) {
      final bottom = n.y + n.h;
      if (bottom > maxY) maxY = bottom;
      
      // Add padding row below moving node
      if (n.moving) {
        final paddingBottom = bottom + 1;
        if (paddingBottom > maxY) maxY = paddingBottom;
      }
    }
    return maxY;
  }

  /// Begin update mode for a node
  AutoGridEngine beginUpdate(AutoGridNode node) {
    if (!node.updating) {
      node.updating = true;
      node.skipDown = false;
      if (!_batchMode) saveInitial();
    }
    return this;
  }

  /// End update mode
  AutoGridEngine endUpdate() {
    final n = _nodes.where((n) => n.updating).firstOrNull;
    if (n != null) {
      n.updating = false;
      n.skipDown = false;
    }
    // Pack nodes after update ends (respects float mode)
    if (!_float) {
      _packNodes();
      _notify();
    }
    return this;
  }

  /// Save layout for serialization
  List<Map<String, dynamic>> save({bool saveElement = true}) {
    final len = _layouts?.length ?? 0;
    List<AutoGridNodeSnapshot>? layout;

    if (len > 0) {
      if (column != len - 1) {
        layout = _layouts?[len - 1];
      }
    }

    sortNodes();
    return _nodes.map((n) {
      final wl = layout?.where((l) => l.internalId == n.internalId).firstOrNull;
      final data = AutoGridUtils.nodeToSaveData(n);
      if (wl != null) {
        data['x'] = wl.x;
        data['y'] = wl.y;
        data['w'] = wl.w;
      }
      return data;
    }).toList();
  }

  /// Update cached layouts when nodes change
  AutoGridEngine layoutsNodesChange(List<AutoGridNode> nodes) {
    if (_layouts == null || _inColumnResize) return this;

    _layouts!.forEach((col, layout) {
      if (col == column) return;
      if (col < column) {
        _layouts![col] = [];
      } else {
        final ratio = col / column;
        for (final node in nodes) {
          if (node.orig == null) continue;
          final cached = layout.where((l) => l.internalId == node.internalId).firstOrNull;
          if (cached == null) continue;

          // Update Y if changed
          if (node.y != node.orig!.y) {
            final newSnapshot = AutoGridNodeSnapshot(
              id: cached.id,
              internalId: cached.internalId,
              x: cached.x,
              y: cached.y + (node.y - node.orig!.y),
              w: cached.w,
              h: cached.h,
            );
            final idx = layout.indexWhere((l) => l.internalId == cached.internalId);
            if (idx >= 0) layout[idx] = newSnapshot;
          }
          // Update X if changed
          if (node.x != node.orig!.x) {
            final newX = (node.x * ratio).round();
            final idx = layout.indexWhere((l) => l.internalId == cached.internalId);
            if (idx >= 0) {
              final old = layout[idx];
              layout[idx] = AutoGridNodeSnapshot(
                id: old.id,
                internalId: old.internalId,
                x: newX,
                y: old.y,
                w: old.w,
                h: old.h,
              );
            }
          }
          // Update W if changed
          if (node.w != node.orig!.w) {
            final newW = (node.w * ratio).round();
            final idx = layout.indexWhere((l) => l.internalId == cached.internalId);
            if (idx >= 0) {
              final old = layout[idx];
              layout[idx] = AutoGridNodeSnapshot(
                id: old.id,
                internalId: old.internalId,
                x: old.x,
                y: old.y,
                w: newW,
                h: old.h,
              );
            }
          }
        }
      }
    });
    return this;
  }

  /// Handle column count changes with layout preservation
  AutoGridEngine columnChanged(int prevColumn, int newColumn, [ColumnLayoutMode layout = ColumnLayoutMode.moveScale]) {
    if (newColumn == prevColumn) return this;
    
    // Update the column count
    column = newColumn;
    
    if (_nodes.isEmpty) return this;

    final doCompact = layout == ColumnLayoutMode.compact || layout == ColumnLayoutMode.list;
    if (doCompact) {
      sortNodes(1);
    }

    // Cache current layout before changing
    if (newColumn < prevColumn) {
      cacheLayout(_nodes, prevColumn);
    }

    batchUpdate();
    var newNodes = <AutoGridNode>[];
    var nodesToProcess = doCompact ? _nodes : AutoGridUtils.sort(_nodes, dir: -1);

    // Check for cached layout
    if (newColumn > prevColumn && _layouts != null) {
      final cacheNodes = _layouts![newColumn] ?? [];
      
      // Start with largest layout if no cache
      final lastIndex = _layouts!.keys.fold<int>(0, (max, k) => k > max ? k : max);
      if (cacheNodes.isEmpty && prevColumn != lastIndex && (_layouts![lastIndex]?.isNotEmpty ?? false)) {
        prevColumn = lastIndex;
        for (final cacheNode in _layouts![lastIndex]!) {
          final n = nodesToProcess.where((n) => n.internalId == cacheNode.internalId).firstOrNull;
          if (n != null) {
            if (!doCompact && !cacheNode.autoPosition) {
              n.x = cacheNode.x;
              n.y = cacheNode.y;
            }
            n.w = cacheNode.w;
          }
        }
      }

      // Use cached positions
      for (final cacheNode in cacheNodes) {
        final idx = nodesToProcess.indexWhere((n) => n.internalId == cacheNode.internalId);
        if (idx != -1) {
          final n = nodesToProcess[idx];
          if (doCompact) {
            n.w = cacheNode.w;
            continue;
          }
          if (cacheNode.autoPosition) {
            findEmptyPosition(n, newNodes);
          } else {
            n.x = cacheNode.x;
            n.y = cacheNode.y;
            n.w = cacheNode.w;
            newNodes.add(n);
          }
          nodesToProcess.removeAt(idx);
        }
      }
    }

    // Handle compact modes
    if (doCompact) {
      compact(layout == ColumnLayoutMode.list ? CompactMode.list : CompactMode.compact, false);
    } else {
      // Process remaining nodes
      if (nodesToProcess.isNotEmpty) {
        // ratio is 1 for 'none' mode (no scaling), otherwise proportional
        final ratio = (layout == ColumnLayoutMode.none) ? 1.0 : newColumn / prevColumn;
        final move = layout == ColumnLayoutMode.move || layout == ColumnLayoutMode.moveScale;
        final scale = layout == ColumnLayoutMode.scale || layout == ColumnLayoutMode.moveScale;

        for (final node in nodesToProcess) {
          // NOTE: x + w could be outside of the grid, but addNode() below will handle that
          // Calculate new x position
          if (newColumn == 1) {
            node.x = 0;
          } else if (move) {
            node.x = (node.x * ratio).round();
          } else {
            // For non-move modes (none, scale), just clamp x
            if (node.x >= newColumn) {
              node.x = newColumn - 1;
            }
          }
          
          // Calculate new width
          if (newColumn == 1 || prevColumn == 1) {
            // Single-column special case
            node.w = 1;
          } else if (scale) {
            // Scale width proportionally, minimum 1
            final scaledW = (node.w * ratio).round();
            node.w = scaledW > 0 ? scaledW : 1;
          } else {
            // For non-scale modes (none, move), just clamp width
            if (node.w > newColumn) {
              node.w = newColumn;
            }
          }
          
          newNodes.add(node);
        }
      }

      // Re-layout in reverse order
      newNodes = AutoGridUtils.sort(newNodes, dir: -1);
      _inColumnResize = true;
      _nodes.clear();
      for (final node in newNodes) {
        addNode(node, triggerAddEvent: false);
        node.orig = null;
      }
    }

    for (final n in _nodes) {
      n.orig = null;
    }
    batchUpdate(false, !doCompact);
    _inColumnResize = false;
    return this;
  }

  /// Cache current layout for a column count
  AutoGridEngine cacheLayout(List<AutoGridNode> nodes, int col, [bool clear = false]) {
    final copy = <AutoGridNodeSnapshot>[];
    for (final n in nodes) {
      n.internalId ??= _idSeq++;
      copy.add(AutoGridNodeSnapshot(
        id: n.id,
        internalId: n.internalId,
        x: n.x,
        y: n.y,
        w: n.w,
        h: n.h,
      ));
    }
    _layouts = clear ? {} : (_layouts ?? {});
    _layouts![col] = copy;
    return this;
  }

  /// Cache a single node's layout
  AutoGridEngine cacheOneLayout(AutoGridNode n, int col) {
    n.internalId ??= _idSeq++;
    final l = AutoGridNodeSnapshot(
      id: n.id,
      internalId: n.internalId,
      x: n.autoPosition ? -1 : n.x,
      y: n.autoPosition ? -1 : n.y,
      w: n.w,
      h: n.h,
      autoPosition: n.autoPosition,
    );

    _layouts ??= {};
    _layouts![col] ??= [];
    
    final idx = _layouts![col]!.indexWhere((x) => x.internalId == n.internalId);
    if (idx == -1) {
      _layouts![col]!.add(l);
    } else {
      _layouts![col]![idx] = l;
    }
    return this;
  }

  /// Remove a node from layout cache
  void removeNodeFromLayoutCache(AutoGridNode n) {
    if (_layouts == null) return;
    for (final col in _layouts!.keys) {
      final layout = _layouts![col]!;
      layout.removeWhere((l) => l.internalId == n.internalId);
    }
  }

  /// Clean up internal state from a node
  AutoGridEngine cleanupNode(AutoGridNode node) {
    node.dirty = false;
    node.updating = false;
    node.isAboutToRemove = false;
    node.isExternal = false;
    node.moving = false;
    node.resizing = false;
    node.skipDown = false;
    node.orig = null;
    node.rect = null;
    node.lastTried = null;
    node.willFitPos = null;
    node.temporaryRemoved = false;
    node.removeDOM = false;
    return this;
  }
}
