import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:autogrid/autogrid.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('AutoGrid Events', () {
    group('Engine events', () {
      test('emits added event when node is added with triggerAddEvent', () async {
        final controller = AutoGridController();
        final events = <AutoGridEvent>[];
        final subscription = controller.events.listen(events.add);

        controller.addWidget(id: 'test-1', w: 2, h: 2);
        
        // Let streams propagate
        await Future.delayed(Duration.zero);
        
        expect(events, isNotEmpty);
        expect(events.whereType<AutoGridAddedEvent>().length, 1);
        final addedEvent = events.whereType<AutoGridAddedEvent>().first;
        expect(addedEvent.nodes.length, 1);
        expect(addedEvent.nodes.first.id, 'test-1');
        
        await subscription.cancel();
        controller.dispose();
      });

      test('emits removed event when node is removed', () async {
        final controller = AutoGridController(
          initialNodes: [
            AutoGridNode(id: 'test-1', x: 0, y: 0, w: 2, h: 2),
          ],
        );
        final events = <AutoGridEvent>[];
        final subscription = controller.events.listen(events.add);

        controller.removeWidget('test-1');
        
        await Future.delayed(Duration.zero);
        
        expect(events.whereType<AutoGridRemovedEvent>().length, 1);
        final removedEvent = events.whereType<AutoGridRemovedEvent>().first;
        expect(removedEvent.nodes.length, 1);
        expect(removedEvent.nodes.first.id, 'test-1');
        
        await subscription.cancel();
        controller.dispose();
      });

      test('emits change event when node position changes', () async {
        final controller = AutoGridController(
          initialNodes: [
            AutoGridNode(id: 'test-1', x: 0, y: 0, w: 2, h: 2),
          ],
        );
        final events = <AutoGridEvent>[];
        final subscription = controller.events.listen(events.add);

        controller.updateWidget('test-1', x: 5, y: 5);
        
        await Future.delayed(Duration.zero);
        
        expect(events.whereType<AutoGridChangeEvent>().length, greaterThanOrEqualTo(1));
        
        await subscription.cancel();
        controller.dispose();
      });
    });

    group('Typed event streams', () {
      test('onAdded stream filters to added events only', () async {
        final controller = AutoGridController();
        final addedEvents = <AutoGridAddedEvent>[];
        final subscription = controller.onAdded.listen(addedEvents.add);

        controller.addWidget(id: 'test-1', w: 2, h: 2);
        controller.updateWidget('test-1', x: 1, y: 1);
        controller.addWidget(id: 'test-2', w: 1, h: 1);
        
        await Future.delayed(Duration.zero);
        
        expect(addedEvents.length, 2);
        expect(addedEvents[0].nodes.first.id, 'test-1');
        expect(addedEvents[1].nodes.first.id, 'test-2');
        
        await subscription.cancel();
        controller.dispose();
      });

      test('onRemoved stream filters to removed events only', () async {
        final controller = AutoGridController(
          initialNodes: [
            AutoGridNode(id: 'test-1', x: 0, y: 0, w: 2, h: 2),
            AutoGridNode(id: 'test-2', x: 2, y: 0, w: 2, h: 2),
          ],
        );
        final removedEvents = <AutoGridRemovedEvent>[];
        final subscription = controller.onRemoved.listen(removedEvents.add);

        controller.removeWidget('test-1');
        controller.removeWidget('test-2');
        
        await Future.delayed(Duration.zero);
        
        expect(removedEvents.length, 2);
        
        await subscription.cancel();
        controller.dispose();
      });

      test('onChangeEvent stream filters to change events only', () async {
        final controller = AutoGridController(
          initialNodes: [
            AutoGridNode(id: 'test-1', x: 0, y: 0, w: 2, h: 2),
          ],
        );
        final changeEvents = <AutoGridChangeEvent>[];
        final subscription = controller.onChangeEvent.listen(changeEvents.add);

        controller.updateWidget('test-1', x: 5, y: 5);
        controller.updateWidget('test-1', w: 3, h: 3);
        
        await Future.delayed(Duration.zero);
        
        expect(changeEvents.length, greaterThanOrEqualTo(2));
        
        await subscription.cancel();
        controller.dispose();
      });
    });

    group('Event types', () {
      test('AutoGridAddedEvent has correct type', () {
        final event = AutoGridAddedEvent([AutoGridNode(id: 'test')]);
        expect(event.type, AutoGridEventType.added);
      });

      test('AutoGridRemovedEvent has correct type', () {
        final event = AutoGridRemovedEvent([AutoGridNode(id: 'test')]);
        expect(event.type, AutoGridEventType.removed);
      });

      test('AutoGridChangeEvent has correct type', () {
        final event = AutoGridChangeEvent([AutoGridNode(id: 'test')]);
        expect(event.type, AutoGridEventType.change);
      });

      test('AutoGridDragStartEvent has correct type', () {
        final event = AutoGridDragStartEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.dragStart);
      });

      test('AutoGridDragEvent has correct type', () {
        final event = AutoGridDragEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.drag);
      });

      test('AutoGridDragStopEvent has correct type', () {
        final event = AutoGridDragStopEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.dragStop);
      });

      test('AutoGridResizeStartEvent has correct type', () {
        final event = AutoGridResizeStartEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.resizeStart);
      });

      test('AutoGridResizeEvent has correct type', () {
        final event = AutoGridResizeEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.resize);
      });

      test('AutoGridResizeStopEvent has correct type', () {
        final event = AutoGridResizeStopEvent(AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.resizeStop);
      });

      test('AutoGridDroppedEvent has correct type', () {
        final event = AutoGridDroppedEvent(newNode: AutoGridNode(id: 'test'));
        expect(event.type, AutoGridEventType.dropped);
      });

      test('AutoGridDroppedEvent preserves previousNode', () {
        final prevNode = AutoGridNode(id: 'prev');
        final newNode = AutoGridNode(id: 'new');
        final event = AutoGridDroppedEvent(previousNode: prevNode, newNode: newNode);
        expect(event.previousNode?.id, 'prev');
        expect(event.newNode.id, 'new');
      });

      test('AutoGridDisableEvent has correct type', () {
        final event = AutoGridDisableEvent();
        expect(event.type, AutoGridEventType.disable);
      });

      test('AutoGridEnableEvent has correct type', () {
        final event = AutoGridEnableEvent();
        expect(event.type, AutoGridEventType.enable);
      });
    });

    group('Event toString', () {
      test('events have readable toString', () {
        expect(
          AutoGridAddedEvent([AutoGridNode(id: 'test')]).toString(),
          contains('AutoGridAddedEvent'),
        );
        expect(
          AutoGridRemovedEvent([AutoGridNode(id: 'test')]).toString(),
          contains('AutoGridRemovedEvent'),
        );
        expect(
          AutoGridChangeEvent([AutoGridNode(id: 'test')]).toString(),
          contains('AutoGridChangeEvent'),
        );
        expect(
          AutoGridDragStartEvent(AutoGridNode(id: 'test')).toString(),
          contains('AutoGridDragStartEvent'),
        );
        expect(
          AutoGridDroppedEvent(newNode: AutoGridNode(id: 'test')).toString(),
          contains('AutoGridDroppedEvent'),
        );
      });
    });

    group('Controller emitEvent', () {
      test('manually emitted events are received', () async {
        final controller = AutoGridController();
        final events = <AutoGridEvent>[];
        final subscription = controller.events.listen(events.add);

        final node = AutoGridNode(id: 'test');
        controller.emitEvent(AutoGridDragStartEvent(node));
        controller.emitEvent(AutoGridDragEvent(node));
        controller.emitEvent(AutoGridDragStopEvent(node));
        
        await Future.delayed(Duration.zero);
        
        expect(events.length, 3);
        expect(events[0], isA<AutoGridDragStartEvent>());
        expect(events[1], isA<AutoGridDragEvent>());
        expect(events[2], isA<AutoGridDragStopEvent>());
        
        await subscription.cancel();
        controller.dispose();
      });
    });

    group('Stream cleanup', () {
      test('streams are closed when controller is disposed', () async {
        final controller = AutoGridController();
        final completer = Completer<void>();
        
        controller.events.listen(
          (_) {},
          onDone: () => completer.complete(),
        );
        
        controller.dispose();
        
        await expectLater(completer.future, completes);
      });
    });
  });
}
