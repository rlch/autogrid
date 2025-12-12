import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import '../core/engine.dart';
import '../core/events.dart';
import '../core/types.dart';
import '../core/utils.dart';

export '../core/events.dart';

/// Controller for programmatic control of AutoGrid
class AutoGridController extends ChangeNotifier {
  late AutoGridEngine _engine;
  AutoGridOptions _options;
  
  /// The preferred layout mode for column changes
  ColumnLayoutMode _layoutMode = ColumnLayoutMode.moveScale;

  /// Stream controller for events
  final _eventController = StreamController<AutoGridEvent>.broadcast();

  AutoGridController({
    AutoGridOptions? options,
    List<AutoGridNode>? initialNodes,
    ColumnLayoutMode layoutMode = ColumnLayoutMode.moveScale,
  }) : _options = options ?? const AutoGridOptions(),
       _layoutMode = layoutMode {
    _engine = AutoGridEngine(
      column: _options.column,
      maxRow: _options.maxRow,
      float: _options.float,
      nodes: initialNodes,
      onChange: _onEngineChange,
      onEvent: _onEngineEvent,
    );
  }
  
  // --- Event system ---
  
  /// Stream of all grid events
  Stream<AutoGridEvent> get events => _eventController.stream;
  
  /// Stream of added events only
  Stream<AutoGridAddedEvent> get onAdded => 
      events.where((e) => e is AutoGridAddedEvent).cast<AutoGridAddedEvent>();
  
  /// Stream of removed events only
  Stream<AutoGridRemovedEvent> get onRemoved => 
      events.where((e) => e is AutoGridRemovedEvent).cast<AutoGridRemovedEvent>();
  
  /// Stream of change events only
  Stream<AutoGridChangeEvent> get onChangeEvent => 
      events.where((e) => e is AutoGridChangeEvent).cast<AutoGridChangeEvent>();
  
  /// Stream of drag start events only
  Stream<AutoGridDragStartEvent> get onDragStart => 
      events.where((e) => e is AutoGridDragStartEvent).cast<AutoGridDragStartEvent>();
  
  /// Stream of drag events only
  Stream<AutoGridDragEvent> get onDrag => 
      events.where((e) => e is AutoGridDragEvent).cast<AutoGridDragEvent>();
  
  /// Stream of drag stop events only
  Stream<AutoGridDragStopEvent> get onDragStop => 
      events.where((e) => e is AutoGridDragStopEvent).cast<AutoGridDragStopEvent>();
  
  /// Stream of resize start events only
  Stream<AutoGridResizeStartEvent> get onResizeStart => 
      events.where((e) => e is AutoGridResizeStartEvent).cast<AutoGridResizeStartEvent>();
  
  /// Stream of resize events only
  Stream<AutoGridResizeEvent> get onResize => 
      events.where((e) => e is AutoGridResizeEvent).cast<AutoGridResizeEvent>();
  
  /// Stream of resize stop events only
  Stream<AutoGridResizeStopEvent> get onResizeStop => 
      events.where((e) => e is AutoGridResizeStopEvent).cast<AutoGridResizeStopEvent>();
  
  /// Stream of dropped events only
  Stream<AutoGridDroppedEvent> get onDropped => 
      events.where((e) => e is AutoGridDroppedEvent).cast<AutoGridDroppedEvent>();
  
  /// Emit an event (used by AutoGrid widget for drag/resize events)
  void emitEvent(AutoGridEvent event) {
    _eventController.add(event);
  }
  
  void _onEngineEvent(AutoGridEvent event) {
    _eventController.add(event);
  }
  
  /// Get/set the preferred layout mode for column changes
  ColumnLayoutMode get layoutMode => _layoutMode;
  set layoutMode(ColumnLayoutMode mode) => _layoutMode = mode;

  /// Current options
  AutoGridOptions get options => _options;

  /// The underlying engine
  AutoGridEngine get engine => _engine;

  /// All nodes in the grid
  List<AutoGridNode> get nodes => _engine.nodes;

  /// Current column count
  int get column => _engine.column;

  /// Current row count (based on content)
  int get rowCount => _engine.getRow();

  /// Whether float mode is enabled
  bool get float => _engine.float;

  /// Update options
  void updateOptions(AutoGridOptions newOptions) {
    final columnChanged = newOptions.column != _options.column;
    final floatChanged = newOptions.float != _options.float;
    final oldColumn = _options.column;
    _options = newOptions;

    _engine.maxRow = newOptions.maxRow;
    
    // Use the float setter so it triggers _packNodes() when turning float off
    if (floatChanged) {
      _engine.float = newOptions.float;
    }

    if (columnChanged) {
      _engine.columnChanged(oldColumn, newOptions.column, _layoutMode);
    }
    // Don't notify here - engine's onChange callback handles it if column changed,
    // and this method is often called from didUpdateWidget during build
  }

  /// Add a new widget to the grid
  AutoGridNode addWidget({
    required String id,
    int? x,
    int? y,
    int w = 1,
    int h = 1,
    int? minW,
    int? maxW,
    int? minH,
    int? maxH,
    bool autoPosition = true,
    bool locked = false,
    bool noMove = false,
    bool noResize = false,
  }) {
    final node = AutoGridNode(
      id: id,
      x: x ?? 0,
      y: y ?? 0,
      w: w,
      h: h,
      minW: minW,
      maxW: maxW,
      minH: minH,
      maxH: maxH,
      autoPosition: autoPosition || (x == null && y == null),
      locked: locked,
      noMove: noMove,
      noResize: noResize,
    );

    _engine.addNode(node, triggerAddEvent: true);
    notifyListeners();
    return node;
  }

  /// Remove a widget by ID
  void removeWidget(String id) {
    final node = _engine.nodes.where((n) => n.id == id).firstOrNull;
    if (node != null) {
      _engine.removeNode(node, triggerEvent: true);
      notifyListeners();
    }
  }

  /// Remove all widgets
  void removeAll() {
    _engine.removeAll();
    notifyListeners();
  }

  /// Update a widget's position/size
  bool updateWidget(
    String id, {
    int? x,
    int? y,
    int? w,
    int? h,
    PixelPosition? rect,
    bool resizing = false,
  }) {
    final node = _engine.nodes.where((n) => n.id == id).firstOrNull;
    if (node == null) return false;

    final moved = _engine.moveNode(
      node,
      MoveOptions(x: x, y: y, w: w, h: h, rect: rect, resizing: resizing),
    );

    if (moved) {
      notifyListeners();
    }
    return moved;
  }

  /// Move a widget to a new position
  bool moveWidget(String id, int x, int y) {
    return updateWidget(id, x: x, y: y);
  }

  /// Resize a widget
  bool resizeWidget(String id, int w, int h) {
    return updateWidget(id, w: w, h: h);
  }

  /// Compact the grid with optional mode
  void compact([CompactMode mode = CompactMode.compact]) {
    _engine.compact(mode);
    // Engine's onChange callback handles notifyListeners
  }

  /// Enable/disable float mode
  void setFloat(bool value) {
    if (_engine.float == value) return;
    _options = _options.copyWith(float: value);
    _engine.float = value;
    notifyListeners();
  }

  /// Change column count with optional layout strategy
  void setColumn(int newColumn, {ColumnLayoutMode? layout}) {
    layout ??= _layoutMode;
    _layoutMode = layout; // Remember this as the preferred mode
    if (newColumn == _engine.column) return;
    _engine.columnChanged(_engine.column, newColumn, layout);
    _options = _options.copyWith(column: newColumn);
    // Engine's onChange callback handles notifyListeners
  }

  /// Re-apply layout at current column count using the specified mode
  /// This is useful for testing different layout strategies without changing columns
  void reLayout({ColumnLayoutMode? layout}) {
    layout ??= _layoutMode;
    _layoutMode = layout; // Remember this as the preferred mode
    
    // For compact/list modes, use the compact() method directly
    if (layout == ColumnLayoutMode.compact || layout == ColumnLayoutMode.list) {
      _engine.compact(
        layout == ColumnLayoutMode.list ? CompactMode.list : CompactMode.compact,
      );
    } else {
      // For other modes, we need to trigger columnChanged logic
      // Go to 1 column then back to force full re-layout
      final currentColumn = _engine.column;
      _engine.columnChanged(currentColumn, 1, layout);
      _engine.columnChanged(1, currentColumn, layout);
    }
    notifyListeners();
  }

  /// Start batch mode for multiple operations
  void batchUpdate() {
    _engine.batchUpdate();
  }

  /// End batch mode
  void commit({bool pack = true}) {
    _engine.batchUpdate(false, pack);
    notifyListeners();
  }

  /// Get node by ID
  AutoGridNode? getNode(String id) {
    return _engine.nodes.where((n) => n.id == id).firstOrNull;
  }

  /// Check if a widget can fit at the given position
  bool willItFit({
    required int w,
    required int h,
    int? x,
    int? y,
  }) {
    final testNode = AutoGridNode(
      id: '_test',
      x: x ?? 0,
      y: y ?? 0,
      w: w,
      h: h,
      autoPosition: x == null && y == null,
    );
    return _engine.willItFit(testNode);
  }

  /// Pending notification flag - used to debounce notifications during build
  bool _pendingNotification = false;

  void _onEngineChange(List<AutoGridNode> changedNodes) {
    // Check if scheduler binding is initialized (won't be in pure unit tests)
    final binding = SchedulerBinding.instance;
    final phase = binding.schedulerPhase;
    
    // During build phase, defer notification to after the frame
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      if (!_pendingNotification) {
        _pendingNotification = true;
        binding.addPostFrameCallback((_) {
          _pendingNotification = false;
          notifyListeners();
        });
      }
    } else {
      notifyListeners();
    }
  }

  // --- Serialization ---

  /// Save the current layout to a JSON-compatible list
  /// Each item contains: id, x, y, w, h, optional constraints, and subGridOpts for nested grids
  List<Map<String, dynamic>> save() {
    _engine.sortNodes();
    return _engine.nodes.map((n) => _nodeToSaveData(n)).toList();
  }

  /// Convert a node to save data (supports recursive subGridOpts)
  Map<String, dynamic> _nodeToSaveData(AutoGridNode node) {
    final data = AutoGridUtils.nodeToSaveData(node);
    
    // Add sizeToContent if set
    if (node.sizeToContent != null) {
      data['sizeToContent'] = node.sizeToContent;
    }
    
    // Add subGridOpts if present (recursive)
    if (node.subGridOpts != null) {
      data['subGridOpts'] = node.subGridOpts!.toJson();
    }
    
    return data;
  }

  /// Load a layout from a JSON-compatible list
  /// This replaces all current widgets with the saved layout
  /// Supports nested grids via subGridOpts
  void load(List<Map<String, dynamic>> layout) {
    _engine.removeAll(removeDOM: false, triggerEvent: false);
    
    for (final item in layout) {
      final node = _nodeFromSaveData(item);
      _engine.addNode(node);
    }
    
    notifyListeners();
  }

  /// Create a node from save data (supports recursive subGridOpts)
  AutoGridNode _nodeFromSaveData(Map<String, dynamic> item) {
    return AutoGridNode(
      id: item['id'] as String,
      x: item['x'] as int? ?? 0,
      y: item['y'] as int? ?? 0,
      w: item['w'] as int? ?? 1,
      h: item['h'] as int? ?? 1,
      minW: item['minW'] as int?,
      maxW: item['maxW'] as int?,
      minH: item['minH'] as int?,
      maxH: item['maxH'] as int?,
      locked: item['locked'] as bool? ?? false,
      noMove: item['noMove'] as bool? ?? false,
      noResize: item['noResize'] as bool? ?? false,
      autoPosition: item['autoPosition'] as bool? ?? false,
      content: item['content'] as String?,
      sizeToContent: item['sizeToContent'],
      subGridOpts: item['subGridOpts'] != null
          ? AutoGridSubGridOptions.fromJson(
              item['subGridOpts'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Convert layout to JSON string
  String toJson() {
    final layout = save();
    final buffer = StringBuffer('[');
    for (var i = 0; i < layout.length; i++) {
      if (i > 0) buffer.write(',');
      buffer.write(_mapToJson(layout[i]));
    }
    buffer.write(']');
    return buffer.toString();
  }

  /// Load layout from JSON string
  void fromJson(String json) {
    final layout = _parseJsonArray(json);
    load(layout);
  }

  String _mapToJson(Map<String, dynamic> map) {
    final buffer = StringBuffer('{');
    var first = true;
    for (final entry in map.entries) {
      if (!first) buffer.write(',');
      first = false;
      buffer.write('"${entry.key}":');
      buffer.write(_valueToJson(entry.value));
    }
    buffer.write('}');
    return buffer.toString();
  }

  String _valueToJson(dynamic value) {
    if (value == null) {
      return 'null';
    } else if (value is String) {
      return '"$value"';
    } else if (value is bool) {
      return value ? 'true' : 'false';
    } else if (value is num) {
      return value.toString();
    } else if (value is Map<String, dynamic>) {
      return _mapToJson(value);
    } else if (value is List) {
      final buffer = StringBuffer('[');
      for (var i = 0; i < value.length; i++) {
        if (i > 0) buffer.write(',');
        buffer.write(_valueToJson(value[i]));
      }
      buffer.write(']');
      return buffer.toString();
    } else {
      return value.toString();
    }
  }

  List<Map<String, dynamic>> _parseJsonArray(String json) {
    final result = <Map<String, dynamic>>[];
    final trimmed = json.trim();
    if (!trimmed.startsWith('[') || !trimmed.endsWith(']')) {
      throw FormatException('Invalid JSON array');
    }
    
    final content = trimmed.substring(1, trimmed.length - 1).trim();
    if (content.isEmpty) return result;
    
    var depth = 0;
    var start = 0;
    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      if (char == '{') depth++;
      if (char == '}') depth--;
      if (char == ',' && depth == 0) {
        result.add(_parseJsonObject(content.substring(start, i)));
        start = i + 1;
      }
    }
    result.add(_parseJsonObject(content.substring(start)));
    
    return result;
  }

  Map<String, dynamic> _parseJsonObject(String json) {
    final result = <String, dynamic>{};
    final trimmed = json.trim();
    if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) {
      throw FormatException('Invalid JSON object');
    }
    
    final content = trimmed.substring(1, trimmed.length - 1).trim();
    if (content.isEmpty) return result;
    
    final pairs = <String>[];
    var depth = 0;
    var start = 0;
    var inString = false;
    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      if (char == '"' && (i == 0 || content[i - 1] != r'\')) {
        inString = !inString;
      }
      if (!inString) {
        if (char == '{' || char == '[') depth++;
        if (char == '}' || char == ']') depth--;
        if (char == ',' && depth == 0) {
          pairs.add(content.substring(start, i).trim());
          start = i + 1;
        }
      }
    }
    pairs.add(content.substring(start).trim());
    
    for (final pair in pairs) {
      // Find the colon that separates key from value (not inside nested structures)
      var colonIndex = -1;
      var keyDepth = 0;
      var keyInString = false;
      for (var i = 0; i < pair.length; i++) {
        final char = pair[i];
        if (char == '"' && (i == 0 || pair[i - 1] != r'\')) {
          keyInString = !keyInString;
        }
        if (!keyInString) {
          if (char == '{' || char == '[') keyDepth++;
          if (char == '}' || char == ']') keyDepth--;
          if (char == ':' && keyDepth == 0) {
            colonIndex = i;
            break;
          }
        }
      }
      if (colonIndex == -1) continue;
      
      var key = pair.substring(0, colonIndex).trim();
      if (key.startsWith('"') && key.endsWith('"')) {
        key = key.substring(1, key.length - 1);
      }
      
      var valueStr = pair.substring(colonIndex + 1).trim();
      result[key] = _parseJsonValue(valueStr);
    }
    
    return result;
  }

  dynamic _parseJsonValue(String valueStr) {
    final trimmed = valueStr.trim();
    
    if (trimmed.startsWith('"') && trimmed.endsWith('"')) {
      return trimmed.substring(1, trimmed.length - 1);
    } else if (trimmed == 'true') {
      return true;
    } else if (trimmed == 'false') {
      return false;
    } else if (trimmed == 'null') {
      return null;
    } else if (trimmed.startsWith('{')) {
      return _parseJsonObject(trimmed);
    } else if (trimmed.startsWith('[')) {
      return _parseJsonArrayValues(trimmed);
    } else {
      return int.tryParse(trimmed) ?? double.tryParse(trimmed) ?? trimmed;
    }
  }

  List<dynamic> _parseJsonArrayValues(String json) {
    final result = <dynamic>[];
    final trimmed = json.trim();
    if (!trimmed.startsWith('[') || !trimmed.endsWith(']')) {
      throw FormatException('Invalid JSON array');
    }
    
    final content = trimmed.substring(1, trimmed.length - 1).trim();
    if (content.isEmpty) return result;
    
    var depth = 0;
    var start = 0;
    var inString = false;
    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      if (char == '"' && (i == 0 || content[i - 1] != r'\')) {
        inString = !inString;
      }
      if (!inString) {
        if (char == '{' || char == '[') depth++;
        if (char == '}' || char == ']') depth--;
        if (char == ',' && depth == 0) {
          result.add(_parseJsonValue(content.substring(start, i)));
          start = i + 1;
        }
      }
    }
    result.add(_parseJsonValue(content.substring(start)));
    
    return result;
  }

  @override
  void dispose() {
    _engine.onChange = null;
    _engine.onEvent = null;
    _eventController.close();
    super.dispose();
  }
}
