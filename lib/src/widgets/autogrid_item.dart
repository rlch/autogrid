import 'package:flutter/material.dart';
import '../core/types.dart';

/// Represents a widget item in the AutoGrid
class AutoGridItem {
  /// Unique identifier for this item
  final String id;

  /// The node containing position and size information
  final AutoGridNode node;

  /// The widget to display
  final Widget child;

  /// Optional drag handle widget
  final Widget? dragHandle;

  /// Optional resize handle widget
  final Widget? resizeHandle;

  AutoGridItem({
    required this.id,
    required this.child,
    int x = 0,
    int y = 0,
    int w = 1,
    int h = 1,
    int? minW,
    int? maxW,
    int? minH,
    int? maxH,
    bool autoPosition = false,
    bool locked = false,
    bool noMove = false,
    bool noResize = false,
    this.dragHandle,
    this.resizeHandle,
  }) : node = AutoGridNode(
          id: id,
          x: x,
          y: y,
          w: w,
          h: h,
          minW: minW,
          maxW: maxW,
          minH: minH,
          maxH: maxH,
          autoPosition: autoPosition,
          locked: locked,
          noMove: noMove,
          noResize: noResize,
        );

  /// Create from an existing node
  AutoGridItem.fromNode({
    required this.node,
    required this.child,
    this.dragHandle,
    this.resizeHandle,
  }) : id = node.id;

  /// Create a copy with updated properties
  AutoGridItem copyWith({
    String? id,
    Widget? child,
    int? x,
    int? y,
    int? w,
    int? h,
    int? minW,
    int? maxW,
    int? minH,
    int? maxH,
    bool? autoPosition,
    bool? locked,
    bool? noMove,
    bool? noResize,
    Widget? dragHandle,
    Widget? resizeHandle,
  }) {
    return AutoGridItem(
      id: id ?? this.id,
      child: child ?? this.child,
      x: x ?? node.x,
      y: y ?? node.y,
      w: w ?? node.w,
      h: h ?? node.h,
      minW: minW ?? node.minW,
      maxW: maxW ?? node.maxW,
      minH: minH ?? node.minH,
      maxH: maxH ?? node.maxH,
      autoPosition: autoPosition ?? node.autoPosition,
      locked: locked ?? node.locked,
      noMove: noMove ?? node.noMove,
      noResize: noResize ?? node.noResize,
      dragHandle: dragHandle ?? this.dragHandle,
      resizeHandle: resizeHandle ?? this.resizeHandle,
    );
  }
}

/// A wrapper widget that provides visual feedback for grid items
class AutoGridItemContent extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final BoxBorder? border;
  final EdgeInsets? padding;

  const AutoGridItemContent({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderRadius,
    this.border,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? Theme.of(context).cardColor,
        borderRadius: borderRadius ?? BorderRadius.circular(8),
        border: border,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: padding ?? const EdgeInsets.all(8),
      child: child,
    );
  }
}
