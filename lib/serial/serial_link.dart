import 'dart:typed_data';

/// Abstraction over "a serial connection to one neighbor". Routing logic
/// (ChainNodeController) talks to this interface only, so the same
/// routing/packet code works unchanged across Android, Windows, and web —
/// only the implementation behind this interface differs per platform.
///
/// See: desktop_serial_link.dart (Windows/Linux/macOS),
///      android_usb_serial_link.dart (Android USB-OTG),
///      web_serial_link.dart (browser, via Web Serial API),
///      serial_link_factory.dart (picks the right one automatically).
abstract class SerialLink {
  Future<void> open();
  void send(Uint8List data);
  Stream<Uint8List> get incoming;
  void close();
}