import 'dart:typed_data';

/// Wire format:
/// [START][SRC][DST][TYPE][LEN][PAYLOAD...][CHECKSUM]
///
/// START    = fixed marker byte so the receiver can find the beginning
///            of a frame inside a continuous byte stream
/// SRC/DST  = node IDs (0-255). Use whatever numbering scheme you like;
///            this guide uses 1,2,3,4 for nodes 1-4.
/// TYPE     = message kind, e.g. data vs. ack/response. Add more as needed.
/// LEN      = number of payload bytes that follow
/// CHECKSUM = XOR of every byte from SRC through the end of PAYLOAD
class Packet {
  static const int startByte = 0xAA;

  static const int typeData = 0;
  static const int typeAck = 1;

  final int src;
  final int dst;
  final int type;
  final List<int> payload;

  Packet({
    required this.src,
    required this.dst,
    required this.payload,
    this.type = typeData,
  });

  String get payloadAsText => String.fromCharCodes(payload);

  Uint8List encode() {
    final body = <int>[src, dst, type, payload.length, ...payload];
    final checksum = body.fold<int>(0, (acc, b) => acc ^ b);
    return Uint8List.fromList([startByte, ...body, checksum]);
  }

  /// `body` is everything between the start byte and the checksum byte
  /// (already validated by SerialFrameParser before this is called).
  static Packet? tryDecode(List<int> body) {
    if (body.length < 4) return null;
    final src = body[0];
    final dst = body[1];
    final type = body[2];
    final len = body[3];
    if (body.length != 4 + len) return null;
    return Packet(
      src: src,
      dst: dst,
      type: type,
      payload: body.sublist(4, 4 + len),
    );
  }

  @override
  String toString() =>
      'Packet(src: $src, dst: $dst, type: $type, payload: "$payloadAsText")';
}