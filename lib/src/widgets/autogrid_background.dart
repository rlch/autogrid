import 'package:flutter/material.dart';

/// A widget that draws grid lines as a background for AutoGrid
class AutoGridBackground extends StatelessWidget {
  /// Number of columns
  final int column;

  /// Cell height in pixels (null = auto/square cells)
  final double? cellHeight;

  /// Margin around and between cells
  final double margin;

  /// Color of the grid lines
  final Color lineColor;

  /// Width of the grid lines
  final double lineWidth;

  /// Whether to show cell backgrounds
  final bool showCellBackground;

  /// Cell background color
  final Color cellColor;

  /// Whether to show only the outline
  final bool outlineOnly;

  /// Border radius for cell backgrounds
  final double cellBorderRadius;

  const AutoGridBackground({
    super.key,
    required this.column,
    this.cellHeight,
    this.margin = 10.0,
    this.lineColor = const Color(0x20000000),
    this.lineWidth = 1.0,
    this.showCellBackground = true,
    this.cellColor = const Color(0x08000000),
    this.outlineOnly = false,
    this.cellBorderRadius = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        
        // Cells scale to fill available width
        final cellWidth = availableWidth / column;
        final effectiveCellHeight = cellHeight ?? cellWidth;

        return CustomPaint(
          size: Size(availableWidth, constraints.maxHeight),
          painter: _GridBackgroundPainter(
            column: column,
            cellWidth: cellWidth,
            cellHeight: effectiveCellHeight,
            margin: margin,
            lineColor: lineColor,
            lineWidth: lineWidth,
            showCellBackground: showCellBackground,
            cellColor: cellColor,
            outlineOnly: outlineOnly,
            cellBorderRadius: cellBorderRadius,
          ),
        );
      },
    );
  }
}

class _GridBackgroundPainter extends CustomPainter {
  final int column;
  final double cellWidth;
  final double cellHeight;
  final double margin;
  final Color lineColor;
  final double lineWidth;
  final bool showCellBackground;
  final Color cellColor;
  final bool outlineOnly;
  final double cellBorderRadius;

  _GridBackgroundPainter({
    required this.column,
    required this.cellWidth,
    required this.cellHeight,
    required this.margin,
    required this.lineColor,
    required this.lineWidth,
    required this.showCellBackground,
    required this.cellColor,
    required this.outlineOnly,
    required this.cellBorderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Guard against zero dimensions to prevent Infinity/NaN errors
    if (size.width <= 0 || size.height <= 0 || cellWidth <= 0 || cellHeight <= 0) {
      return;
    }
    
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = cellColor
      ..style = PaintingStyle.fill;

    // Grid height is exactly rowCount * cellHeight, so divide and round
    final rowCount = (size.height / cellHeight).round();

    if (outlineOnly) {
      // Draw only the outer grid border
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          margin,
          margin,
          column * cellWidth - margin,
          rowCount * cellHeight - margin,
        ),
        Radius.circular(cellBorderRadius),
      );
      canvas.drawRRect(rect, linePaint);
    } else {
      // Draw individual cells
      for (var row = 0; row < rowCount; row++) {
        for (var col = 0; col < column; col++) {
          final left = col * cellWidth + margin;
          final top = row * cellHeight + margin;
          final w = cellWidth - margin * 2;
          final h = cellHeight - margin * 2;

          final rect = RRect.fromRectAndRadius(
            Rect.fromLTWH(left, top, w, h),
            Radius.circular(cellBorderRadius),
          );

          if (showCellBackground) {
            canvas.drawRRect(rect, fillPaint);
          }
          canvas.drawRRect(rect, linePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GridBackgroundPainter oldDelegate) {
    return column != oldDelegate.column ||
        cellWidth != oldDelegate.cellWidth ||
        cellHeight != oldDelegate.cellHeight ||
        margin != oldDelegate.margin ||
        lineColor != oldDelegate.lineColor ||
        lineWidth != oldDelegate.lineWidth ||
        showCellBackground != oldDelegate.showCellBackground ||
        cellColor != oldDelegate.cellColor ||
        outlineOnly != oldDelegate.outlineOnly ||
        cellBorderRadius != oldDelegate.cellBorderRadius;
  }
}

/// A dotted grid background pattern
class AutoGridDottedBackground extends StatelessWidget {
  /// Number of columns
  final int column;

  /// Cell height in pixels (null = auto/square cells)
  final double? cellHeight;

  /// Margin around and between cells
  final double margin;

  /// Color of the dots
  final Color dotColor;

  /// Size of the dots
  final double dotSize;

  const AutoGridDottedBackground({
    super.key,
    required this.column,
    this.cellHeight,
    this.margin = 10.0,
    this.dotColor = const Color(0x30000000),
    this.dotSize = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Match AutoGrid's cell calculation
        final cellWidth = width / column;
        final effectiveCellHeight = cellHeight ?? cellWidth;

        return CustomPaint(
          size: Size(width, constraints.maxHeight),
          painter: _DottedBackgroundPainter(
            column: column,
            cellWidth: cellWidth,
            cellHeight: effectiveCellHeight,
            margin: margin,
            dotColor: dotColor,
            dotSize: dotSize,
          ),
        );
      },
    );
  }
}

class _DottedBackgroundPainter extends CustomPainter {
  final int column;
  final double cellWidth;
  final double cellHeight;
  final double margin;
  final Color dotColor;
  final double dotSize;

  _DottedBackgroundPainter({
    required this.column,
    required this.cellWidth,
    required this.cellHeight,
    required this.margin,
    required this.dotColor,
    required this.dotSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Guard against zero dimensions to prevent Infinity/NaN errors
    if (size.width <= 0 || size.height <= 0 || cellWidth <= 0 || cellHeight <= 0) {
      return;
    }
    
    final paint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    // Grid height is exactly rowCount * cellHeight
    final rowCount = (size.height / cellHeight).round();

    // Draw dots at grid intersections
    for (var row = 0; row <= rowCount; row++) {
      for (var col = 0; col <= column; col++) {
        final x = col * cellWidth + margin;
        final y = row * cellHeight + margin;

        canvas.drawCircle(Offset(x, y), dotSize / 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DottedBackgroundPainter oldDelegate) {
    return column != oldDelegate.column ||
        cellWidth != oldDelegate.cellWidth ||
        cellHeight != oldDelegate.cellHeight ||
        margin != oldDelegate.margin ||
        dotColor != oldDelegate.dotColor ||
        dotSize != oldDelegate.dotSize;
  }
}
