import 'dart:async';
import 'dart:typed_data';

import 'serial_link.dart';

/// Simulates a physical serial cable between two neighbors, entirely in
/// memory. Bytes written on one end show up on the `incoming` stream of
/// the other end, exactly like a real wire would — but with zero actual
/// hardware involved. Use [InMemoryLinkPair] to create a connected pair.
class InMemorySerialLink implements SerialLink {
  final StreamController<Uint8List> _outgoing;
  final Stream<Uint8List> _incomingStream;

  /// Optional artificial delay before bytes "arrive" on the other end —
  /// purely cosmetic, so a demo UI can visibly show each hop happening
  /// one at a time instead of everything resolving instantly. Set to
  /// Duration.zero (or just don't use it) once you move to real hardware,
  /// since a real serial link already has its own natural latency.
  final Duration simulatedDelay;

  InMemorySerialLink._({
    required StreamController<Uint8List> outgoing,
    required Stream<Uint8List> incomingStream,
    this.simulatedDelay = const Duration(milliseconds: 400),
  })  : _outgoing = outgoing,
        _incomingStream = incomingStream;

  @override
  Future<void> open() async {
    // Nothing to actually open — this is a fake link.
  }

  @override
  void send(Uint8List data) {
    if (simulatedDelay == Duration.zero) {
      _outgoing.add(data);
    } else {
      Future.delayed(simulatedDelay, () => _outgoing.add(data));
    }
  }

  @override
  Stream<Uint8List> get incoming => _incomingStream;

  @override
  void close() => _outgoing.close();
}

/// Creates two [InMemorySerialLink]s that are wired to each other —
/// whatever endA.send() writes shows up on endB.incoming, and vice versa.
class InMemoryLinkPair {
  final InMemorySerialLink endA;
  final InMemorySerialLink endB;

  InMemoryLinkPair._(this.endA, this.endB);

  factory InMemoryLinkPair({Duration simulatedDelay = const Duration(milliseconds: 400)}) {
    final aToB = StreamController<Uint8List>.broadcast();
    final bToA = StreamController<Uint8List>.broadcast();
    final endA = InMemorySerialLink._(
      outgoing: aToB,
      incomingStream: bToA.stream,
      simulatedDelay: simulatedDelay,
    );
    final endB = InMemorySerialLink._(
      outgoing: bToA,
      incomingStream: aToB.stream,
      simulatedDelay: simulatedDelay,
    );
    return InMemoryLinkPair._(endA, endB);
  }
}
