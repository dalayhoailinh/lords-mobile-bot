import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../../../core/wire/frames.dart';

// Tests pass one that dials loopback
typedef Connect = Future<GameConnection> Function(
  String host,
  String ip,
  int port,
);

class GameConnection {
  static const connectTimeout = Duration(seconds: 10);

  final Socket _socket;
  final _reader = FrameReader();
  final _frames = StreamController<Frame>();
  late final StreamSubscription<Uint8List> _subscription;
  var _closed = false;

  GameConnection(this._socket) {
    _subscription = _socket.listen(
      (data) => _reader.feed(data).forEach(_frames.add),
      onError: _frames.addError,
      onDone: _frames.close,
      cancelOnError: true,
    );
    // Write errors surface here; reads report the same socket
    unawaited(_socket.done.then<void>((_) {}, onError: (Object _) {}));
  }

  // Resolve the host name first, else the raw IP
  static Future<GameConnection> open(String host, String ip, int port) async {
    InternetAddress address;
    try {
      final found = await InternetAddress.lookup(host);
      address = found.isNotEmpty ? found.first : InternetAddress(ip);
    } on SocketException {
      address = InternetAddress(ip);
    }
    final socket = await Socket.connect(address, port, timeout: connectTimeout);
    socket.setOption(SocketOption.tcpNoDelay, true);
    return GameConnection(socket);
  }

  // Single subscription, ends when the server closes
  Stream<Frame> get frames => _frames.stream;

  void send(Uint8List frame) {
    if (!_closed) _socket.add(frame);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _subscription.cancel();
    _socket.destroy();
    // No await: a stream nobody listens to never completes
    unawaited(_frames.close());
  }
}
