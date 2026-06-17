import 'dart:async';
import 'dart:typed_data';

import '../models/packet.dart';

enum _ParseState { waitStart, header, payload, checksum }

/// Serial gives you a raw, possibly-fragmented byte stream (one onData
/// callback might contain half a packet, or three packets glued together).
/// This class buffers incoming bytes and emits a clean [Packet] every time
/// a complete, checksum-valid frame has arrived.
class SerialFrameParser {
  final _buffer = <int>[];
  _ParseState _state = _ParseState.waitStart;
  int _expectedLen = 0;

  final _packetController = StreamController<Packet>.broadcast();
  Stream<Packet> get packets => _packetController.stream;

  void addBytes(Uint8List data) {
    for (final byte in data) {
      _processByte(byte);
    }
  }

  void _processByte(int byte) {
    switch (_state) {
      case _ParseState.waitStart:
        if (byte == Packet.startByte) {
          _buffer.clear();
          _state = _ParseState.header;
        }
        break;

      case _ParseState.header:
        _buffer.add(byte);
        // header = SRC, DST, TYPE, LEN -> 4 bytes
        if (_buffer.length == 4) {
          _expectedLen = _buffer[3];
          _state =
              _expectedLen > 0 ? _ParseState.payload : _ParseState.checksum;
        }
        break;

      case _ParseState.payload:
        _buffer.add(byte);
        if (_buffer.length == 4 + _expectedLen) {
          _state = _ParseState.checksum;
        }
        break;

      case _ParseState.checksum:
        final expectedChecksum = _buffer.fold<int>(0, (acc, b) => acc ^ b);
        if (expectedChecksum == byte) {
          final packet = Packet.tryDecode(_buffer);
          if (packet != null) _packetController.add(packet);
        }
        // checksum mismatch -> silently drop the frame and resync
        _state = _ParseState.waitStart;
        _buffer.clear();
        break;
    }
  }

  void dispose() => _packetController.close();
}