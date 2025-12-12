# Integration to Widget Test Workflow

A two-phase testing approach for debugging complex UI interactions like drag-and-drop.

## Overview

1. **Integration test first** - Reproduce the bug visually on a real device
2. **Widget test second** - Create matching test for fast iteration during debugging
3. **Fix with widget test** - Iterate quickly without rebuilding the app
4. **Confirm with integration test** - Verify the fix works in the real environment

## Why This Works

| Phase | Speed | Fidelity | Use For |
|-------|-------|----------|---------|
| Integration test | Slow (~15s build) | High (real rendering) | Reproducing bugs, final verification |
| Widget test | Fast (~1s) | Medium (simulated) | Debugging, iteration |

## Step 1: Create Integration Test

Location: `example/integration_test/`

```dart
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('describe the bug scenario', (tester) async {
    // Setup matching the real example
    // Perform the drag/interaction
    // Assert the expected behavior
  });
}
```

Run with:
```bash
cd example && flutter test integration_test/your_test.dart -d macos
```

## Step 2: Create Matching Widget Test

Location: `test/`

**Critical**: The widget test setup must match the integration test exactly:
- Same controller options (`inheritParentColumns`, `margin`, etc.)
- Same widget structure (`SingleChildScrollView`, `ClipRRect` wrappers)
- Same `dragPause` durations for nested grids
- Same node positions and sizes

```dart
void main() {
  testWidgets('same description', (tester) async {
    // Identical setup to integration test
    // Same drag coordinates
    // Same assertions
  });
}
```

Run with:
```bash
flutter test test/your_test.dart
```

## Step 3: Debug with Widget Test

The widget test runs in ~1 second vs ~15+ seconds for integration tests.

Add `debugPrint` statements to trace execution:
```dart
debugPrint('Initial nodes: ${controller.nodes.map((n) => n.id).toList()}');
debugPrint('Drag from: $startPoint to $endPoint');
debugPrint('Final nodes: ${controller.nodes.map((n) => n.id).toList()}');
```

## Step 4: Verify with Integration Test

Once the widget test passes, run the integration test to confirm the fix works with real rendering:

```bash
cd example && flutter test integration_test/your_test.dart -d macos
```

## Example: Nested Grid Bug

**Bug**: Dragging at boundary between widget and empty cells inside nested grid creates duplicate widgets.

**Integration test output** (reproduces bug):
```
Initial sub2 nodes: 2 ([s2-0@(0,0), s2-1@(1,0)])
Final sub2 nodes: 3 ([nested-2@(0,0), s2-0@(0,4), s2-1@(1,4)])
```

The main grid's `nested-2` item was incorrectly added to the nested grid's controller.

## Key Points for Nested Grid Tests

When testing nested grids, the widget test must include:

```dart
// Sub-controller with inheritParentColumns
final subController = AutoGridController(
  options: const AutoGridOptions(
    margin: 4,
    inheritParentColumns: true,  // Critical!
  ),
);

// Nested grid with all options
AutoGrid(
  id: 'sub',
  controller: subController,
  options: const AutoGridOptions(
    margin: 4,
    inheritParentColumns: true,
    dragPause: Duration(seconds: 3),  // Matches NestedGridExample
  ),
  acceptExternalDrag: true,   // Required for inter-grid drag
  acceptWidgets: true,        // Required for inter-grid drag
  // ...
)

// Wrap in SingleChildScrollView and ClipRRect like the real example
Container(
  child: ClipRRect(
    child: SingleChildScrollView(
      child: AutoGrid(/* ... */),
    ),
  ),
)
```

## Coordinate Systems

When debugging drag issues, remember:

- `DragTarget.onMove` → `details.offset` = feedback widget top-left position
- `Draggable.onDragUpdate` → `details.globalPosition` = actual pointer position
- `pointerOffset = details.offset + grabOffset` converts feedback position to pointer position
