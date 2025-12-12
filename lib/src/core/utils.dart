// Utility functions for AutoGrid - pure Dart, no Flutter dependencies
// Ported from autogrid.js utils.ts v12.4.0

import 'types.dart';

/// Collection of utility methods used throughout AutoGrid
class AutoGridUtils {
  AutoGridUtils._();

  /// Check if two grid positions overlap/intersect
  static bool isIntercepted(GridPosition a, GridPosition b) {
    return !(a.y >= b.y + b.h ||
        a.y + a.h <= b.y ||
        a.x + a.w <= b.x ||
        a.x >= b.x + b.w);
  }

  /// Check if node area overlaps with position
  static bool isNodeIntercepted(AutoGridNode a, GridPosition b) {
    return !(a.y >= b.y + b.h ||
        a.y + a.h <= b.y ||
        a.x + a.w <= b.x ||
        a.x >= b.x + b.w);
  }

  /// Check if two positions are touching (edges or corners)
  /// Uses 0.5 expansion to detect touching edges
  static bool isTouching(GridPosition a, GridPosition b) {
    return isIntercepted(
      a,
      GridPosition(
        x: (b.x.toDouble() - 0.5).floor(),
        y: (b.y.toDouble() - 0.5).floor(),
        w: b.w + 1,
        h: b.h + 1,
      ),
    );
  }

  /// Check if two nodes are touching
  static bool isNodeTouching(AutoGridNode a, AutoGridNode b) {
    return isTouching(a.position, b.position);
  }

  /// Calculate the overlapping area between two positions
  static int areaIntercept(GridPosition a, GridPosition b) {
    final x0 = a.x > b.x ? a.x : b.x;
    final x1 = (a.x + a.w < b.x + b.w) ? a.x + a.w : b.x + b.w;
    if (x1 <= x0) return 0;

    final y0 = a.y > b.y ? a.y : b.y;
    final y1 = (a.y + a.h < b.y + b.h) ? a.y + a.h : b.y + b.h;
    if (y1 <= y0) return 0;

    return (x1 - x0) * (y1 - y0);
  }

  /// Calculate area intercept using pixel positions
  static double areaInterceptPixel(PixelPosition a, PixelPosition b) {
    final x0 = a.x > b.x ? a.x : b.x;
    final x1 = (a.x + a.w < b.x + b.w) ? a.x + a.w : b.x + b.w;
    if (x1 <= x0) return 0;

    final y0 = a.y > b.y ? a.y : b.y;
    final y1 = (a.y + a.h < b.y + b.h) ? a.y + a.h : b.y + b.h;
    if (y1 <= y0) return 0;

    return (x1 - x0) * (y1 - y0);
  }

  /// Calculate area of a position
  static int area(GridPosition a) => a.w * a.h;

  /// Calculate area of a pixel position
  static double areaPixel(PixelPosition a) => a.w * a.h;

  /// Sort nodes by position (y first, then x)
  static List<AutoGridNode> sort(List<AutoGridNode> nodes, {int dir = 1}) {
    final sorted = List<AutoGridNode>.from(nodes);
    sorted.sort((a, b) {
      final aY = a.y;
      final bY = b.y;
      final aX = a.x;
      final bX = b.x;
      final diffY = dir * ((aY) - (bY));
      if (diffY == 0) return dir * ((aX) - (bX));
      return diffY;
    });
    return sorted;
  }

  /// Sort nodes in place
  static void sortInPlace(List<AutoGridNode> nodes, {int dir = 1}) {
    nodes.sort((a, b) {
      final diffY = dir * (a.y - b.y);
      if (diffY == 0) return dir * (a.x - b.x);
      return diffY;
    });
  }

  /// Find a grid node by its user ID
  static AutoGridNode? find(List<AutoGridNode> nodes, String id) {
    if (id.isEmpty) return null;
    return nodes.where((n) => n.id == id).firstOrNull;
  }

  /// Check if two positions are the same
  static bool samePos(GridPosition? a, GridPosition? b) {
    if (a == null || b == null) return false;
    return a.x == b.x &&
        a.y == b.y &&
        (a.w) == (b.w) &&
        (a.h) == (b.h);
  }

  /// Check if node and position have same location
  static bool sameNodePos(AutoGridNode? a, GridPosition? b) {
    if (a == null || b == null) return false;
    return a.x == b.x &&
        a.y == b.y &&
        a.w == b.w &&
        a.h == b.h;
  }

  /// Copy position from source to node
  static void copyPosToNode(AutoGridNode target, GridPosition source) {
    target.x = source.x;
    target.y = source.y;
    target.w = source.w;
    target.h = source.h;
  }

  /// Copy position from one position to another, returning new position
  static GridPosition copyPos(GridPosition source) {
    return GridPosition(x: source.x, y: source.y, w: source.w, h: source.h);
  }

  /// Clamp a position to grid boundaries
  static GridPosition clampToGrid({
    required GridPosition pos,
    required int column,
    int? maxRow,
  }) {
    var x = pos.x;
    var y = pos.y;
    var w = pos.w;
    var h = pos.h;

    // Clamp width
    if (w > column) w = column;
    if (w < 1) w = 1;

    // Clamp x position
    if (x < 0) x = 0;
    if (x + w > column) x = column - w;

    // Clamp y position
    if (y < 0) y = 0;

    // Clamp height
    if (h < 1) h = 1;
    if (maxRow != null && maxRow > 0 && y + h > maxRow) {
      h = maxRow - y;
      if (h < 1) {
        h = 1;
        y = maxRow - 1;
      }
    }

    return GridPosition(x: x, y: y, w: w, h: h);
  }

  /// Apply min/max constraints to a position
  static GridPosition applyConstraints({
    required GridPosition pos,
    int? minW,
    int? maxW,
    int? minH,
    int? maxH,
  }) {
    var w = pos.w;
    var h = pos.h;

    if (minW != null && w < minW) w = minW;
    if (maxW != null && w > maxW) w = maxW;
    if (minH != null && h < minH) h = minH;
    if (maxH != null && h > maxH) h = maxH;

    return pos.copyWith(w: w, h: h);
  }

  /// Check if a position is empty (no collision with any node)
  static bool isAreaEmpty(
    GridPosition pos,
    List<AutoGridNode> nodes, {
    AutoGridNode? skip,
  }) {
    for (final node in nodes) {
      if (skip != null && node.internalId == skip.internalId) continue;
      if (isNodeIntercepted(node, pos)) {
        return false;
      }
    }
    return true;
  }

  /// Find the first node that collides with the given position
  static AutoGridNode? findCollision(
    GridPosition pos,
    List<AutoGridNode> nodes, {
    AutoGridNode? skip,
    AutoGridNode? skip2,
  }) {
    for (final node in nodes) {
      if (skip != null && node.internalId == skip.internalId) continue;
      if (skip2 != null && node.internalId == skip2.internalId) continue;
      if (isNodeIntercepted(node, pos)) {
        return node;
      }
    }
    return null;
  }

  /// Find all nodes that collide with the given position
  static List<AutoGridNode> findAllCollisions(
    GridPosition pos,
    List<AutoGridNode> nodes, {
    AutoGridNode? skip,
    AutoGridNode? skip2,
  }) {
    final collisions = <AutoGridNode>[];
    for (final node in nodes) {
      if (skip != null && node.internalId == skip.internalId) continue;
      if (skip2 != null && node.internalId == skip2.internalId) continue;
      if (isNodeIntercepted(node, pos)) {
        collisions.add(node);
      }
    }
    return collisions;
  }

  /// Find an empty position for auto-positioning a node
  static GridPosition? findEmptyPosition({
    required int w,
    required int h,
    required int column,
    required List<AutoGridNode> nodes,
    int? maxRow,
    AutoGridNode? afterNode,
  }) {
    final start = afterNode != null 
        ? afterNode.y * column + (afterNode.x + afterNode.w) 
        : 0;
    
    for (var i = start; ; i++) {
      final x = i % column;
      final y = i ~/ column;
      
      // Skip if width doesn't fit
      if (x + w > column) continue;
      
      // Check maxRow constraint
      if (maxRow != null && maxRow > 0 && y + h > maxRow) {
        return null;
      }

      final pos = GridPosition(x: x, y: y, w: w, h: h);
      if (isAreaEmpty(pos, nodes)) {
        return pos;
      }
    }
  }

  /// Calculate the row count of the grid based on node positions
  static int getRowCount(List<AutoGridNode> nodes) {
    var maxRow = 0;
    for (final node in nodes) {
      final bottom = node.y + node.h;
      if (bottom > maxRow) maxRow = bottom;
    }
    return maxRow;
  }

  /// Convert various value types to boolean
  static bool toBool(dynamic v) {
    if (v is bool) return v;
    if (v is String) {
      final lower = v.toLowerCase();
      return !(lower.isEmpty || lower == 'no' || lower == 'false' || lower == '0');
    }
    if (v is num) return v != 0;
    return v != null;
  }

  /// Convert a string value to a number
  static int? toNumber(String? value) {
    if (value == null || value.isEmpty) return null;
    return int.tryParse(value);
  }

  /// Convert a string value to a double
  static double? toDouble(String? value) {
    if (value == null || value.isEmpty) return null;
    return double.tryParse(value);
  }

  /// Parse a height value with units into numeric value and unit string
  static HeightData parseHeight(dynamic val) {
    double h;
    String unit = 'px';
    
    if (val is String) {
      if (val == 'auto' || val.isEmpty) {
        h = 0;
      } else {
        final match = RegExp(r'^(-?[0-9]*\.?[0-9]+)(px|em|rem|vh|vw|%|cm|mm)?$').firstMatch(val);
        if (match == null) {
          throw ArgumentError('Invalid height val = $val');
        }
        unit = match.group(2) ?? 'px';
        h = double.parse(match.group(1)!);
      }
    } else if (val is num) {
      h = val.toDouble();
    } else {
      h = 0;
    }
    
    return HeightData(h: h, unit: unit);
  }

  /// Copy unset fields from source to target (defaults merge)
  static Map<String, dynamic> defaults(
    Map<String, dynamic> target,
    Map<String, dynamic> source,
  ) {
    for (final key in source.keys) {
      if (target[key] == null) {
        target[key] = source[key];
      } else if (source[key] is Map && target[key] is Map) {
        defaults(target[key] as Map<String, dynamic>, source[key] as Map<String, dynamic>);
      }
    }
    return target;
  }

  /// Compare two objects for shallow equality
  static bool same(dynamic a, dynamic b) {
    if (a is! Map) return a == b;
    if (b is! Map) return false;
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (a[key] != b[key]) return false;
    }
    return true;
  }

  /// Sanitize min/max values by removing falsy values
  static void sanitizeMinMax(AutoGridNode node) {
    if (node.minW == 0) node.minW = null;
    if (node.minH == 0) node.minH = null;
    if (node.maxW == 0) node.maxW = null;
    if (node.maxH == 0) node.maxH = null;
  }

  /// Remove internal fields from node for saving
  static Map<String, dynamic> nodeToSaveData(AutoGridNode node) {
    final data = <String, dynamic>{
      'id': node.id,
      'x': node.x,
      'y': node.y,
    };
    
    // Only include non-default values
    if (node.w != 1) data['w'] = node.w;
    if (node.h != 1) data['h'] = node.h;
    if (node.minW != null) data['minW'] = node.minW;
    if (node.maxW != null) data['maxW'] = node.maxW;
    if (node.minH != null) data['minH'] = node.minH;
    if (node.maxH != null) data['maxH'] = node.maxH;
    if (node.locked) data['locked'] = true;
    if (node.noMove) data['noMove'] = true;
    if (node.noResize) data['noResize'] = true;
    if (node.autoPosition) data['autoPosition'] = true;
    if (node.content != null) data['content'] = node.content;
    
    return data;
  }

  /// Single level clone of a map
  static Map<String, dynamic> clone(Map<String, dynamic> obj) {
    return Map<String, dynamic>.from(obj);
  }

  /// Deep clone a map, handling nested objects and arrays
  static Map<String, dynamic> cloneDeep(Map<String, dynamic> obj) {
    final result = <String, dynamic>{};
    for (final key in obj.keys) {
      final value = obj[key];
      // Skip keys starting with __ (circular references)
      if (key.startsWith('__')) {
        result[key] = value;
      } else if (value is Map<String, dynamic>) {
        result[key] = cloneDeep(value);
      } else if (value is List) {
        result[key] = cloneDeepList(value);
      } else {
        result[key] = value;
      }
    }
    return result;
  }

  /// Deep clone a list
  static List cloneDeepList(List list) {
    return list.map((item) {
      if (item is Map<String, dynamic>) {
        return cloneDeep(item);
      } else if (item is List) {
        return cloneDeepList(item);
      } else {
        return item;
      }
    }).toList();
  }

  /// Swap two values in an object (map)
  static void swap(Map? o, String a, String b) {
    if (o == null) return;
    final tmp = o[a];
    o[a] = o[b];
    o[b] = tmp;
  }

  /// Check if node can be rotated
  static bool canBeRotated(AutoGridNode? n) {
    if (n == null) return false;
    if (n.w == n.h) return false;
    if (n.locked) return false;
    if (n.noResize) return false;
    if (n.minW != null && n.minW == n.maxW) return false;
    if (n.minH != null && n.minH == n.maxH) return false;
    return true;
  }
}
