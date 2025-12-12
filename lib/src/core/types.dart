// Core types for AutoGrid - pure Dart, no Flutter dependencies
// Ported from autogrid.js types.ts v12.4.0

/// Position and size in grid units
class GridPosition {
  final int x;
  final int y;
  final int w;
  final int h;

  const GridPosition({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  GridPosition copyWith({int? x, int? y, int? w, int? h}) {
    return GridPosition(
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPosition &&
          x == other.x &&
          y == other.y &&
          w == other.w &&
          h == other.h;

  @override
  int get hashCode => Object.hash(x, y, w, h);

  @override
  String toString() => 'GridPosition(x: $x, y: $y, w: $w, h: $h)';
}

/// Position in pixels used during collision check
class PixelPosition {
  double x;
  double y;
  double w;
  double h;

  PixelPosition({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
  });

  PixelPosition copyWith({double? x, double? y, double? w, double? h}) {
    return PixelPosition(
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
    );
  }
}

/// A node in the grid representing a widget's state
/// Corresponds to AutoGridNode in types.ts
class AutoGridNode {
  /// User-assigned id for `gs-id` stored on the widget
  final String id;

  /// Internal id used to match when cloning engines or saving column layouts
  int? internalId;

  /// Widget position x (default: 0)
  int x;

  /// Widget position y (default: 0)  
  int y;

  /// Widget dimension width (default: 1)
  int w;

  /// Widget dimension height (default: 1)
  int h;

  /// Minimum width allowed during resize/creation
  int? minW;

  /// Maximum width allowed during resize/creation
  int? maxW;

  /// Minimum height allowed during resize/creation
  int? minH;

  /// Maximum height allowed during resize/creation
  int? maxH;

  /// Prevents being pushed by other widgets or api
  bool locked;

  /// Prevents direct moving by the user
  bool noMove;

  /// Prevents direct resizing by the user
  bool noResize;

  /// If true then x, y parameters will be ignored and widget will be placed on the first available position
  bool autoPosition;

  /// Html content to append inside
  String? content;

  /// Optional nested grid options - when set, this item contains a sub-grid
  /// The sub-grid will be created with these options and children
  AutoGridSubGridOptions? subGridOpts;

  /// Local override - when true, parent item will auto-resize based on nested content height
  /// Can also be a number to specify max height before scrolling
  dynamic sizeToContent;

  // --- Internal runtime state ---

  /// Does the node need to be updated due to changed x,y,w,h values
  bool dirty = false;

  /// Is in update mode
  bool updating = false;

  /// True when over trash/another grid
  bool isAboutToRemove = false;

  /// True if item came from outside of the grid
  bool isExternal = false;

  /// Moving vs resizing
  bool moving = false;

  /// Is resizing?
  bool resizing = false;

  /// True if we jumped down past item below
  bool skipDown = false;

  /// Original values before a drag/size
  GridPosition? orig;

  /// Position in pixels used during collision check
  PixelPosition? rect;

  /// Last positions we've tried (but failed) during drag/resize
  GridPosition? lastTried;

  /// Position willItFit() will use to position the item
  GridPosition? willFitPos;

  /// True if we've removed the item from ourself (dragging out) but might revert
  bool temporaryRemoved = false;

  /// True if we should remove DOM element on notify
  bool removeDOM = false;

  AutoGridNode({
    required this.id,
    this.internalId,
    this.x = 0,
    this.y = 0,
    this.w = 1,
    this.h = 1,
    this.minW,
    this.maxW,
    this.minH,
    this.maxH,
    this.locked = false,
    this.noMove = false,
    this.noResize = false,
    this.autoPosition = false,
    this.content,
    this.subGridOpts,
    this.sizeToContent,
    this.isExternal = false,
  });

  GridPosition get position => GridPosition(x: x, y: y, w: w, h: h);

  void setPosition(GridPosition pos) {
    x = pos.x;
    y = pos.y;
    w = pos.w;
    h = pos.h;
  }

  AutoGridNode copyWith({
    String? id,
    int? internalId,
    int? x,
    int? y,
    int? w,
    int? h,
    int? minW,
    int? maxW,
    int? minH,
    int? maxH,
    bool? locked,
    bool? noMove,
    bool? noResize,
    bool? autoPosition,
    String? content,
    AutoGridSubGridOptions? subGridOpts,
    dynamic sizeToContent,
  }) {
    return AutoGridNode(
      id: id ?? this.id,
      internalId: internalId ?? this.internalId,
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      minW: minW ?? this.minW,
      maxW: maxW ?? this.maxW,
      minH: minH ?? this.minH,
      maxH: maxH ?? this.maxH,
      locked: locked ?? this.locked,
      noMove: noMove ?? this.noMove,
      noResize: noResize ?? this.noResize,
      autoPosition: autoPosition ?? this.autoPosition,
      content: content ?? this.content,
      subGridOpts: subGridOpts ?? this.subGridOpts,
      sizeToContent: sizeToContent ?? this.sizeToContent,
    );
  }

  /// Create a snapshot for layout caching
  AutoGridNodeSnapshot toSnapshot() {
    return AutoGridNodeSnapshot(
      id: id,
      internalId: internalId,
      x: x,
      y: y,
      w: w,
      h: h,
      autoPosition: autoPosition,
    );
  }

  /// Restore position from snapshot
  void restoreFromSnapshot(AutoGridNodeSnapshot snapshot) {
    x = snapshot.x;
    y = snapshot.y;
    w = snapshot.w;
    h = snapshot.h;
    if (snapshot.autoPosition) autoPosition = true;
  }

  @override
  String toString() =>
      'AutoGridNode(id: $id, x: $x, y: $y, w: $w, h: $h, locked: $locked)';
}

/// Lightweight snapshot of node position for layout caching
class AutoGridNodeSnapshot {
  final String id;
  final int? internalId;
  final int x;
  final int y;
  final int w;
  final int h;
  final bool autoPosition;

  const AutoGridNodeSnapshot({
    required this.id,
    this.internalId,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.autoPosition = false,
  });
}

/// Options for configuring the grid behavior
class AutoGridOptions {
  /// Number of columns (default: 12)
  final int column;

  /// Cell height in pixels - null means auto (square cells)
  final double? cellHeight;

  /// Margin between items in pixels
  final double margin;

  /// Allow items to float up when space appears
  final bool float;

  /// Make grid static (no drag/resize)
  final bool staticGrid;

  /// Minimum number of rows
  final int minRow;

  /// Maximum number of rows (0 = unlimited)
  final int maxRow;

  /// RTL mode
  final bool rtl;

  /// Animation duration for layout changes
  final Duration animationDuration;

  /// Delay before processing drag collision detection.
  /// Like autogrid.js pauseDrag - when set, dragging placement and collision
  /// detection will only happen after the user pauses movement for this duration.
  /// This is especially useful for nested grids to prevent immediate collision
  /// when dragging over nested sub-grids.
  /// Default: 500ms. Set to Duration.zero to disable.
  final Duration dragPause;

  /// When true, nested grids inherit their column count from their width (w)
  /// in the parent grid. This ensures items in nested grids are similarly sized
  /// to items in the parent grid.
  /// 
  /// For example, if a nested grid is placed with w: 4 in a 12-column parent,
  /// the nested grid will have 4 columns.
  /// 
  /// This option is ignored for top-level grids (no parent).
  final bool inheritParentColumns;

  const AutoGridOptions({
    this.column = 12,
    this.cellHeight,
    this.margin = 10.0,
    this.float = false,
    this.staticGrid = false,
    this.minRow = 0,
    this.maxRow = 0,
    this.rtl = false,
    this.animationDuration = const Duration(milliseconds: 300),
    this.dragPause = const Duration(milliseconds: 500),
    this.inheritParentColumns = false,
  });

  AutoGridOptions copyWith({
    int? column,
    double? cellHeight,
    double? margin,
    bool? float,
    bool? staticGrid,
    int? minRow,
    int? maxRow,
    bool? rtl,
    Duration? animationDuration,
    Duration? dragPause,
    bool? inheritParentColumns,
  }) {
    return AutoGridOptions(
      column: column ?? this.column,
      cellHeight: cellHeight ?? this.cellHeight,
      margin: margin ?? this.margin,
      float: float ?? this.float,
      staticGrid: staticGrid ?? this.staticGrid,
      minRow: minRow ?? this.minRow,
      maxRow: maxRow ?? this.maxRow,
      rtl: rtl ?? this.rtl,
      animationDuration: animationDuration ?? this.animationDuration,
      dragPause: dragPause ?? this.dragPause,
      inheritParentColumns: inheritParentColumns ?? this.inheritParentColumns,
    );
  }
}

/// Responsive breakpoint configuration
class AutoGridBreakpoint {
  /// Maximum width for this breakpoint to be active
  final double maxWidth;

  /// Number of columns when this breakpoint is active
  final int column;

  const AutoGridBreakpoint({
    required this.maxWidth,
    required this.column,
  });
}

/// Different layout options when changing the number of columns
enum ColumnLayoutMode {
  /// Treat items as a sorted list, keeping them sequentially without resizing
  list,
  
  /// Similar to list, but uses compact() to fill empty slots by reordering
  compact,
  
  /// Scale and move items by the ratio of newColumnCount / oldColumnCount
  moveScale,
  
  /// Only move items, keep their sizes
  move,
  
  /// Only scale items, keep their positions
  scale,
  
  /// Leave items unchanged unless they don't fit in the new column count
  none,
}

/// Options for the compact() method
enum CompactMode {
  /// Keep items in order, move them up sequentially
  list,
  
  /// Find truly empty spaces, may reorder items for optimal fit
  compact,
}

/// Options for moving a node
class MoveOptions {
  final int? x;
  final int? y;
  final int? w;
  final int? h;
  final AutoGridNode? skip;
  final bool pack;
  final bool nested;
  final bool forceCollide;
  final bool resizing;
  final PixelPosition? rect;
  final AutoGridNode? collide;

  const MoveOptions({
    this.x,
    this.y,
    this.w,
    this.h,
    this.skip,
    this.pack = true,
    this.nested = false,
    this.forceCollide = false,
    this.resizing = false,
    this.rect,
    this.collide,
  });

  MoveOptions copyWith({
    int? x,
    int? y,
    int? w,
    int? h,
    AutoGridNode? skip,
    bool? pack,
    bool? nested,
    bool? forceCollide,
    bool? resizing,
    PixelPosition? rect,
    AutoGridNode? collide,
  }) {
    return MoveOptions(
      x: x ?? this.x,
      y: y ?? this.y,
      w: w ?? this.w,
      h: h ?? this.h,
      skip: skip ?? this.skip,
      pack: pack ?? this.pack,
      nested: nested ?? this.nested,
      forceCollide: forceCollide ?? this.forceCollide,
      resizing: resizing ?? this.resizing,
      rect: rect ?? this.rect,
      collide: collide ?? this.collide,
    );
  }
}

/// Height data with value and unit
class HeightData {
  final double h;
  final String unit;

  const HeightData({required this.h, required this.unit});
}

/// Options for nested sub-grids inside a AutoGridNode
/// This extends AutoGridOptions with additional nested-specific features
class AutoGridSubGridOptions {
  /// Unique ID for this sub-grid
  final String? id;

  /// Number of columns (default: 12, or 'auto' behavior when null)
  /// When null, columns auto-adjust based on parent width
  final int? column;

  /// Cell height in pixels - null means auto (square cells)
  final double? cellHeight;

  /// Margin between items in pixels
  final double margin;

  /// Allow items to float up when space appears
  final bool float;

  /// Make grid static (no drag/resize)
  final bool staticGrid;

  /// Minimum number of rows
  final int minRow;

  /// Maximum number of rows (0 = unlimited)
  final int maxRow;

  /// CSS class to add to sub-grid element
  final String? className;

  /// Initial children for this sub-grid
  final List<AutoGridNode>? children;

  /// Whether to accept widgets from other grids
  final bool acceptWidgets;

  const AutoGridSubGridOptions({
    this.id,
    this.column,
    this.cellHeight,
    this.margin = 10.0,
    this.float = false,
    this.staticGrid = false,
    this.minRow = 0,
    this.maxRow = 0,
    this.className,
    this.children,
    this.acceptWidgets = true,
  });

  /// Convert to AutoGridOptions for use with AutoGrid widget
  AutoGridOptions toAutoGridOptions() {
    return AutoGridOptions(
      column: column ?? 12,
      cellHeight: cellHeight,
      margin: margin,
      float: float,
      staticGrid: staticGrid,
      minRow: minRow,
      maxRow: maxRow,
    );
  }

  AutoGridSubGridOptions copyWith({
    String? id,
    int? column,
    double? cellHeight,
    double? margin,
    bool? float,
    bool? staticGrid,
    int? minRow,
    int? maxRow,
    String? className,
    List<AutoGridNode>? children,
    bool? acceptWidgets,
  }) {
    return AutoGridSubGridOptions(
      id: id ?? this.id,
      column: column ?? this.column,
      cellHeight: cellHeight ?? this.cellHeight,
      margin: margin ?? this.margin,
      float: float ?? this.float,
      staticGrid: staticGrid ?? this.staticGrid,
      minRow: minRow ?? this.minRow,
      maxRow: maxRow ?? this.maxRow,
      className: className ?? this.className,
      children: children ?? this.children,
      acceptWidgets: acceptWidgets ?? this.acceptWidgets,
    );
  }

  /// Convert to JSON map for serialization
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (column != null) 'column': column,
      if (cellHeight != null) 'cellHeight': cellHeight,
      'margin': margin,
      'float': float,
      'staticGrid': staticGrid,
      'minRow': minRow,
      'maxRow': maxRow,
      if (className != null) 'class': className,
      if (children != null && children!.isNotEmpty)
        'children': children!.map((n) => _nodeToJson(n)).toList(),
      'acceptWidgets': acceptWidgets,
    };
  }

  /// Create from JSON map
  factory AutoGridSubGridOptions.fromJson(Map<String, dynamic> json) {
    return AutoGridSubGridOptions(
      id: json['id'] as String?,
      column: json['column'] as int?,
      cellHeight: (json['cellHeight'] as num?)?.toDouble(),
      margin: (json['margin'] as num?)?.toDouble() ?? 10.0,
      float: json['float'] as bool? ?? false,
      staticGrid: json['staticGrid'] as bool? ?? false,
      minRow: json['minRow'] as int? ?? 0,
      maxRow: json['maxRow'] as int? ?? 0,
      className: json['class'] as String?,
      children: (json['children'] as List<dynamic>?)
          ?.map((c) => _nodeFromJson(c as Map<String, dynamic>))
          .toList(),
      acceptWidgets: json['acceptWidgets'] as bool? ?? true,
    );
  }

  @override
  String toString() =>
      'AutoGridSubGridOptions(id: $id, column: $column, children: ${children?.length ?? 0})';
}

/// Helper to convert a node to JSON (handles recursive subGridOpts)
Map<String, dynamic> _nodeToJson(AutoGridNode node) {
  return {
    'id': node.id,
    'x': node.x,
    'y': node.y,
    'w': node.w,
    'h': node.h,
    if (node.minW != null) 'minW': node.minW,
    if (node.maxW != null) 'maxW': node.maxW,
    if (node.minH != null) 'minH': node.minH,
    if (node.maxH != null) 'maxH': node.maxH,
    if (node.locked) 'locked': node.locked,
    if (node.noMove) 'noMove': node.noMove,
    if (node.noResize) 'noResize': node.noResize,
    if (node.autoPosition) 'autoPosition': node.autoPosition,
    if (node.content != null) 'content': node.content,
    if (node.sizeToContent != null) 'sizeToContent': node.sizeToContent,
    if (node.subGridOpts != null) 'subGridOpts': node.subGridOpts!.toJson(),
  };
}

/// Helper to create a node from JSON (handles recursive subGridOpts)
AutoGridNode _nodeFromJson(Map<String, dynamic> json) {
  return AutoGridNode(
    id: json['id'] as String? ?? '',
    x: json['x'] as int? ?? 0,
    y: json['y'] as int? ?? 0,
    w: json['w'] as int? ?? 1,
    h: json['h'] as int? ?? 1,
    minW: json['minW'] as int?,
    maxW: json['maxW'] as int?,
    minH: json['minH'] as int?,
    maxH: json['maxH'] as int?,
    locked: json['locked'] as bool? ?? false,
    noMove: json['noMove'] as bool? ?? false,
    noResize: json['noResize'] as bool? ?? false,
    autoPosition: json['autoPosition'] as bool? ?? false,
    content: json['content'] as String?,
    sizeToContent: json['sizeToContent'],
    subGridOpts: json['subGridOpts'] != null
        ? AutoGridSubGridOptions.fromJson(
            json['subGridOpts'] as Map<String, dynamic>)
        : null,
  );
}


