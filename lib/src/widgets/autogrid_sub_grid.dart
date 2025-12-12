import 'package:flutter/material.dart';
import '../core/types.dart';
import 'autogrid.dart';
import 'autogrid_controller.dart';
import 'autogrid_item.dart';
import 'autogrid_background.dart';

/// A nested grid that can be placed inside a AutoGrid item
/// Supports its own drag/drop, including accepting external drags
class AutoGridSubGrid extends StatefulWidget {
  /// Controller for this sub-grid (required for nested functionality)
  final AutoGridController controller;

  /// Builder for creating child widgets from nodes
  final Widget Function(AutoGridNode node) childBuilder;

  /// Sub-grid options
  final AutoGridOptions options;

  /// Callback when an item is moved
  final void Function(AutoGridNode node)? onItemMoved;

  /// Callback when an item is resized
  final void Function(AutoGridNode node)? onItemResized;

  /// Callback when items change
  final void Function(List<AutoGridNode> nodes)? onChanged;

  /// Callback when an external item is dropped
  final Widget? Function(AutoGridDragData data, AutoGridNode node)? onExternalDrop;

  /// Whether items can be dragged
  final bool draggable;

  /// Whether items can be resized
  final bool resizable;

  /// Whether to accept external drags
  final bool acceptExternalDrag;

  /// Whether to show grid background
  final bool showBackground;

  /// Background line color
  final Color? backgroundLineColor;

  /// Background cell color
  final Color? backgroundCellColor;

  /// Placeholder widget
  final Widget? placeholder;

  const AutoGridSubGrid({
    super.key,
    required this.controller,
    required this.childBuilder,
    this.options = const AutoGridOptions(column: 4, margin: 5),
    this.onItemMoved,
    this.onItemResized,
    this.onChanged,
    this.onExternalDrop,
    this.draggable = true,
    this.resizable = true,
    this.acceptExternalDrag = true,
    this.showBackground = true,
    this.backgroundLineColor,
    this.backgroundCellColor,
    this.placeholder,
  });

  @override
  State<AutoGridSubGrid> createState() => _AutoGridSubGridState();
}

class _AutoGridSubGridState extends State<AutoGridSubGrid> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(AutoGridSubGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    // Defer setState to avoid calling during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AutoGrid(
      controller: widget.controller,
      options: widget.options,
      draggable: widget.draggable,
      resizable: widget.resizable,
      acceptExternalDrag: widget.acceptExternalDrag,
      placeholder: widget.placeholder,
      background: widget.showBackground
          ? AutoGridBackground(
              column: widget.options.column,
              cellHeight: widget.options.cellHeight,
              margin: widget.options.margin,
              lineColor: widget.backgroundLineColor ?? Colors.grey.shade300,
              cellColor: widget.backgroundCellColor ?? Colors.grey.shade100,
              cellBorderRadius: 2,
            )
          : null,
      onItemMoved: widget.onItemMoved,
      onItemResized: widget.onItemResized,
      onChanged: widget.onChanged,
      onExternalDrop: widget.onExternalDrop,
      children: widget.controller.nodes.map((node) {
        return AutoGridItem.fromNode(
          node: node,
          child: widget.childBuilder(node),
        );
      }).toList(),
    );
  }
}

/// A responsive grid that automatically adjusts columns based on width
/// Cells have a fixed size and the grid is centered with extra space as padding
class AutoGridResponsive extends StatefulWidget {
  /// The items to display
  final List<AutoGridItem> children;

  /// Controller for programmatic control (required for responsive behavior)
  final AutoGridController controller;

  /// Fixed cell width - cells maintain this size, columns adjust based on available width
  final double cellWidth;

  /// Maximum columns (default: 12)
  final int maxColumn;

  /// Base options (column will be set automatically based on width)
  final AutoGridOptions options;

  /// Layout mode when columns change
  final ColumnLayoutMode layoutMode;

  /// Other AutoGrid properties
  final void Function(AutoGridNode node)? onItemMoved;
  final void Function(AutoGridNode node)? onItemResized;
  final void Function(List<AutoGridNode> nodes)? onChanged;
  final Widget? Function(AutoGridDragData data, AutoGridNode node)? onExternalDrop;
  final bool draggable;
  final bool resizable;
  final bool acceptExternalDrag;
  final Widget? placeholder;

  /// Whether to show the default grid background
  final bool showBackground;

  /// Background line color (when showBackground is true)
  final Color? backgroundLineColor;

  /// Background cell color (when showBackground is true)
  final Color? backgroundCellColor;

  const AutoGridResponsive({
    super.key,
    required this.children,
    required this.controller,
    this.cellWidth = 100.0,
    this.maxColumn = 12,
    this.options = const AutoGridOptions(),
    this.layoutMode = ColumnLayoutMode.moveScale,
    this.onItemMoved,
    this.onItemResized,
    this.onChanged,
    this.onExternalDrop,
    this.draggable = true,
    this.resizable = true,
    this.acceptExternalDrag = true,
    this.placeholder,
    this.showBackground = true,
    this.backgroundLineColor,
    this.backgroundCellColor,
  });

  @override
  State<AutoGridResponsive> createState() => _AutoGridResponsiveState();
}

class _AutoGridResponsiveState extends State<AutoGridResponsive> {
  int _currentColumn = 0;

  @override
  void initState() {
    super.initState();
    _currentColumn = widget.controller.column;
  }

  int _calculateColumns(double availableWidth) {
    // Calculate how many columns fit at the fixed cell width
    var columns = (availableWidth / widget.cellWidth).floor();
    // Clamp to valid range
    return columns.clamp(1, widget.maxColumn);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final newColumn = _calculateColumns(availableWidth);
        
        // Update controller column if changed (after build)
        if (newColumn != _currentColumn) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && widget.controller.column != newColumn) {
              widget.controller.setColumn(newColumn, layout: widget.layoutMode);
              setState(() {
                _currentColumn = newColumn;
              });
            }
          });
        }
        
        // Fixed grid width based on columns * cellWidth
        final gridWidth = newColumn * widget.cellWidth;
        
        // Build background with correct column count
        final background = widget.showBackground
            ? AutoGridBackground(
                column: newColumn,
                margin: widget.options.margin,
                lineColor: widget.backgroundLineColor ?? Colors.grey.shade300,
                cellColor: widget.backgroundCellColor ?? Colors.grey.shade50,
              )
            : null;
        
        // Center a fixed-width grid
        return Center(
          child: SizedBox(
            width: gridWidth,
            child: AutoGrid(
              children: widget.children,
              controller: widget.controller,
              options: widget.options.copyWith(column: newColumn),
              onItemMoved: widget.onItemMoved,
              onItemResized: widget.onItemResized,
              onChanged: widget.onChanged,
              onExternalDrop: widget.onExternalDrop,
              draggable: widget.draggable,
              resizable: widget.resizable,
              acceptExternalDrag: widget.acceptExternalDrag,
              placeholder: widget.placeholder,
              background: background,
            ),
          ),
        );
      },
    );
  }
}
