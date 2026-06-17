import '../models/packet.dart';
import '../serial/serial_frame_parser.dart';
import '../serial/serial_link.dart';

/// Implements the relay logic for one node in a linear chain:
///
///   Node1 <--> Node2 <--> Node3 <--> Node4
///
/// - `upstream`   = the link toward lower-ID neighbors (null for Node 1)
/// - `downstream` = the link toward higher-ID neighbors (null for Node 4)
///
/// Rule: if an arriving packet's destination matches this node's ID,
/// handle it. Otherwise, keep forwarding it in the direction it was
/// already travelling. This single rule covers both:
///   - a request travelling 1 -> 2 -> 3 -> 4 (arrives via upstream each
///     hop, keeps going out downstream)
///   - the response travelling 4 -> 3 -> 2 -> 1 (arrives via downstream
///     each hop, keeps going out upstream)
class ChainNodeController {
  final int myId;
  final SerialLink? upstream;
  final SerialLink? downstream;

  final _upstreamParser = SerialFrameParser();
  final _downstreamParser = SerialFrameParser();

  /// Called whenever a packet's destination ID matches [myId].
  final void Function(Packet packet) onMessageForMe;

  /// Optional: called whenever this node forwards a packet that wasn't
  /// addressed to it. Handy for demo/debug UIs that want to visualize
  /// each hop; leave null in production if you don't need it.
  final void Function(Packet packet)? onForward;

  ChainNodeController({
    required this.myId,
    required this.onMessageForMe,
    this.upstream,
    this.downstream,
    this.onForward,
  }) {
    upstream?.incoming.listen(_upstreamParser.addBytes);
    downstream?.incoming.listen(_downstreamParser.addBytes);

    _upstreamParser.packets.listen((p) => _handle(p, fromUpstream: true));
    _downstreamParser.packets.listen((p) => _handle(p, fromUpstream: false));
  }

  Future<void> start() async {
    await upstream?.open();
    await downstream?.open();
  }

  void _handle(Packet packet, {required bool fromUpstream}) {
    if (packet.dst == myId) {
      onMessageForMe(packet);
      return;
    }
    // Not for this node: keep relaying in the same direction.
    onForward?.call(packet);
    if (fromUpstream) {
      downstream?.send(packet.encode());
    } else {
      upstream?.send(packet.encode());
    }
  }

  /// Send a new message that originates at this node, addressed to
  /// [dst]. Works whether dst is a direct neighbor or several hops away.
  void sendTo(int dst, String text, {int type = Packet.typeData}) {
    final packet = Packet(
      src: myId,
      dst: dst,
      type: type,
      payload: text.codeUnits,
    );
    if (dst > myId) {
      downstream?.send(packet.encode());
    } else {
      upstream?.send(packet.encode());
    }
  }

  void dispose() {
    _upstreamParser.dispose();
    _downstreamParser.dispose();
    upstream?.close();
    downstream?.close();
  }
}