import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import '../core/types.dart';

/// Parent data for grid stack layout
class AutoGridParentData extends ContainerBoxParentData<RenderBox> {
  int x = 0;
  int y = 0;
  int w = 1;
  int h = 1;
  bool isPlaceholder = false;

  void setFromNode(AutoGridNode node) {
    x = node.x;
    y = node.y;
    w = node.w;
    h = node.h;
  }
}

/// Widget that provides grid stack parent data to its child
class AutoGridLayoutData extends ParentDataWidget<AutoGridParentData> {
  final int x;
  final int y;
  final int w;
  final int h;
  final bool isPlaceholder;

  const AutoGridLayoutData({
    super.key,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.isPlaceholder = false,
    required super.child,
  });

  @override
  void applyParentData(RenderObject renderObject) {
    final parentData = renderObject.parentData as AutoGridParentData;
    var needsLayout = false;

    if (parentData.x != x) {
      parentData.x = x;
      needsLayout = true;
    }
    if (parentData.y != y) {
      parentData.y = y;
      needsLayout = true;
    }
    if (parentData.w != w) {
      parentData.w = w;
      needsLayout = true;
    }
    if (parentData.h != h) {
      parentData.h = h;
      needsLayout = true;
    }
    if (parentData.isPlaceholder != isPlaceholder) {
      parentData.isPlaceholder = isPlaceholder;
      needsLayout = true;
    }

    if (needsLayout) {
      final targetParent = renderObject.parent;
      if (targetParent is RenderObject) {
        targetParent.markNeedsLayout();
      }
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => AutoGridRenderWidget;
}

/// Render object for grid stack layout
class RenderAutoGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, AutoGridParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, AutoGridParentData> {
  int _column;
  double _cellHeight;
  double _margin;

  RenderAutoGrid({
    required int column,
    required double cellHeight,
    required double margin,
  })  : _column = column,
        _cellHeight = cellHeight,
        _margin = margin;

  int get column => _column;
  set column(int value) {
    if (_column == value) return;
    _column = value;
    markNeedsLayout();
  }

  double get cellHeight => _cellHeight;
  set cellHeight(double value) {
    if (_cellHeight == value) return;
    _cellHeight = value;
    markNeedsLayout();
  }

  double get margin => _margin;
  set margin(double value) {
    if (_margin == value) return;
    _margin = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! AutoGridParentData) {
      child.parentData = AutoGridParentData();
    }
  }

  double get _cellWidth => (constraints.maxWidth - margin * 2) / column;

  @override
  void performLayout() {
    final cellWidth = _cellWidth;

    var maxY = 0;

    // Layout each child
    var child = firstChild;
    while (child != null) {
      final parentData = child.parentData! as AutoGridParentData;

      final childWidth = parentData.w * cellWidth - margin;
      final childHeight = parentData.h * cellHeight - margin;

      child.layout(
        BoxConstraints(
          minWidth: childWidth,
          maxWidth: childWidth,
          minHeight: childHeight,
          maxHeight: childHeight,
        ),
        parentUsesSize: true,
      );

      parentData.offset = Offset(
        parentData.x * cellWidth + margin,
        parentData.y * cellHeight + margin,
      );

      final bottom = parentData.y + parentData.h;
      if (bottom > maxY) maxY = bottom;

      child = parentData.nextSibling;
    }

    // Set our size
    size = Size(
      constraints.maxWidth,
      maxY * cellHeight + margin * 2,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }
}

/// Multi-child render object widget for grid stack
class AutoGridRenderWidget extends MultiChildRenderObjectWidget {
  final int column;
  final double cellHeight;
  final double margin;

  const AutoGridRenderWidget({
    super.key,
    required this.column,
    required this.cellHeight,
    required this.margin,
    required super.children,
  });

  @override
  RenderAutoGrid createRenderObject(BuildContext context) {
    return RenderAutoGrid(
      column: column,
      cellHeight: cellHeight,
      margin: margin,
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderAutoGrid renderObject) {
    renderObject
      ..column = column
      ..cellHeight = cellHeight
      ..margin = margin;
  }
}
