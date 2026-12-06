import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'api.dart';
import 'config.dart';
import 'models.dart';

/// WebSocket per pasangan (`/v1/ws`). Menyambung ulang otomatis dengan jeda bertahap.
class RealtimeClient {
  RealtimeClient(this._api);

  final ApiClient _api;
  final StreamController<RealtimeEvent> _out = StreamController<RealtimeEvent>.broadcast();
  WebSocketChannel? _ch;
  StreamSubscription? _sub;
  Timer? _ping;
  Timer? _retry;
  bool _running = false;
  int _attempt = 0;

  Stream<RealtimeEvent> get events => _out.stream;

  void start() {
    if (_running) return;
    _running = true;
    _attempt = 0;
    _connect();
  }

  Future<void> _connect() async {
    if (!_running) return;
    final token = await _api.validAccessToken();
    if (!_running) return;
    if (token == null) {
      _scheduleRetry();
      return;
    }
    try {
      final ch = WebSocketChannel.connect(Uri.parse('${Config.wsBase}/v1/ws?token=${Uri.encodeQueryComponent(token)}'));
      _ch = ch;
      _sub = ch.stream.listen(
        (msg) {
          _attempt = 0;
          try {
            final ev = RealtimeEvent.fromJson(jsonDecode(msg as String));
            if (ev.type != 'pong' && !_out.isClosed) _out.add(ev);
          } catch (_) {}
        },
        onError: (_) => _dropAndRetry(),
        onDone: _dropAndRetry,
        cancelOnError: true,
      );
      _ping?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _ch?.sink.add(jsonEncode({'type': 'ping'}));
        } catch (_) {}
      });
    } catch (_) {
      _scheduleRetry();
    }
  }

  void _dropAndRetry() {
    _teardown();
    _scheduleRetry();
  }

  void _scheduleRetry() {
    if (!_running) return;
    _retry?.cancel();
    final secs = [2, 4, 8, 16, 30][_attempt.clamp(0, 4)];
    _attempt++;
    _retry = Timer(Duration(seconds: secs), _connect);
  }

  void _teardown() {
    _ping?.cancel();
    _sub?.cancel();
    try {
      _ch?.sink.close();
    } catch (_) {}
    _ch = null;
    _sub = null;
  }

  void stop() {
    _running = false;
    _retry?.cancel();
    _teardown();
  }
}
