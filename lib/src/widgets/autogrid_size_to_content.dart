import 'package:flutter/material.dart';
import 'autogrid_controller.dart';

/// A wrapper widget that enables sizeToContent behavior for nested grids.
/// 
/// When the nested grid's content changes (items added/removed/moved), this widget
/// calculates the required height and calls [onHeightChanged] with the new height
/// in parent grid units.
/// 
/// Example:
/// ```dart
/// AutoGridSizeToContent(
///   parentController: _mainController,
///   parentItemId: 'nested-1',
///   subGridController: _subController,
///   subGridCellHeight: 50, // or null for square cells
///   headerHeight: 32, // optional header space
///   maxHeight: 6, // optional max height in parent grid units
///   child: AutoGrid(
///     controller: _subController,
///     // ...
///   ),
/// )
/// ```
class AutoGridSizeToContent extends StatefulWidget {
  /// The parent grid's controller
  final AutoGridController parentController;

  /// The ID of the parent item that contains this nested grid
  final String parentItemId;

  /// The nested grid's controller (to listen for row count changes)
  final AutoGridController subGridController;

  /// The cell height of the sub-grid in pixels (null = will be calculated from width)
  /// This is needed to convert sub-grid rows to pixel height
  final double? subGridCellHeight;

  /// Additional height for headers/chrome in pixels
  final double headerHeight;

  /// Maximum height in parent grid units (0 = unlimited)
  final int maxHeight;

  /// The nested grid widget
  final Widget child;

  const AutoGridSizeToContent({
    super.key,
    required this.parentController,
    required this.parentItemId,
    required this.subGridController,
    this.subGridCellHeight,
    this.headerHeight = 0,
    this.maxHeight = 0,
    required this.child,
  });

  @override
  State<AutoGridSizeToContent> createState() => _AutoGridSizeToContentState();
}

class _AutoGridSizeToContentState extends State<AutoGridSizeToContent> {
  int _lastSubGridRows = 0;

  @override
  void initState() {
    super.initState();
    widget.subGridController.addListener(_onSubGridChanged);
    // Initial calculation after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateParentHeight();
    });
  }

  @override
  void didUpdateWidget(AutoGridSizeToContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subGridController != widget.subGridController) {
      oldWidget.subGridController.removeListener(_onSubGridChanged);
      widget.subGridController.addListener(_onSubGridChanged);
      _updateParentHeight();
    }
  }

  @override
  void dispose() {
    widget.subGridController.removeListener(_onSubGridChanged);
    super.dispose();
  }

  void _onSubGridChanged() {
    _updateParentHeight();
  }

  void _updateParentHeight() {
    final subGridRows = widget.subGridController.rowCount;
    if (subGridRows == _lastSubGridRows) return;
    _lastSubGridRows = subGridRows;

    // We need to convert sub-grid height to parent grid units
    // This requires knowing the parent's cell height
    final parentNode = widget.parentController.getNode(widget.parentItemId);
    if (parentNode == null) return;

    // Calculate required height using LayoutBuilder context if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _calculateAndApplyHeight();
    });
  }

  void _calculateAndApplyHeight() {
    final parentNode = widget.parentController.getNode(widget.parentItemId);
    if (parentNode == null) return;

    final subGridRows = widget.subGridController.rowCount;
    final subGridMargin = widget.subGridController.options.margin;

    // Get render box to calculate actual cell dimensions
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final availableWidth = renderBox.size.width;
    
    // Calculate sub-grid cell height (square cells if null)
    final subGridCellHeight = widget.subGridCellHeight ?? 
        (availableWidth / widget.subGridController.options.column);

    // Total sub-grid content height in pixels
    final subGridContentHeight = subGridRows * subGridCellHeight + 
        subGridMargin * 2 + widget.headerHeight;

    // Now convert to parent grid units
    // We need to estimate parent cell height - use parent's options
    final parentOptions = widget.parentController.options;
    
    // For parent cell height, we need the parent grid's width context
    // Since we don't have direct access, we estimate based on typical layouts
    // The parent item width in cells * parent cell width = this widget's width
    // So parent cell width ≈ availableWidth / parentNode.w
    final estimatedParentCellWidth = availableWidth / parentNode.w;
    final parentCellHeight = parentOptions.cellHeight ?? estimatedParentCellWidth;
    final parentMargin = parentOptions.margin;

    // Height in parent grid units (ceiling to ensure content fits)
    // Account for margins: each parent cell contributes (cellHeight) to usable space
    // but the item itself has margin on top and bottom
    final usableHeightPerCell = parentCellHeight;
    var requiredParentH = ((subGridContentHeight + parentMargin * 2) / usableHeightPerCell).ceil();

    // Apply max height constraint
    if (widget.maxHeight > 0 && requiredParentH > widget.maxHeight) {
      requiredParentH = widget.maxHeight;
    }

    // Minimum 1 cell
    if (requiredParentH < 1) requiredParentH = 1;

    // Only update if changed
    if (parentNode.h != requiredParentH) {
      widget.parentController.updateWidget(
        widget.parentItemId,
        h: requiredParentH,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Trigger recalculation when layout changes
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _calculateAndApplyHeight();
        });
        return widget.child;
      },
    );
  }
}
