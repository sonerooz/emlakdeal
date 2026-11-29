import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

/// Sunucuya WebSocket bağlantısı; JSON mesaj gönderir, gelenleri akıtır.
/// web_socket_channel: Android/iOS'ta dart:io, web sürümünde tarayıcı WebSocket'i.
class Istemci {
  Istemci(this.adres);
  final String adres; // ws://192.168.1.21:8765
  WebSocketChannel? _ws;
  final _gelen = StreamController<Map<String, dynamic>>.broadcast();
  final _kopma = StreamController<void>.broadcast();
  Stream<Map<String, dynamic>> get mesajlar => _gelen.stream;
  Stream<void> get koptu => _kopma.stream;
  bool get bagli => _ws != null && _ws!.closeCode == null;

  Future<void> baglan() async {
    final ws = WebSocketChannel.connect(Uri.parse(adres));
    await ws.ready.timeout(const Duration(seconds: 8));
    _ws = ws;
    ws.stream.listen((v) {
      try {
        _gelen.add(jsonDecode(v as String) as Map<String, dynamic>);
      } catch (_) {}
    }, onDone: () {
      _ws = null;
      _kopma.add(null);
    }, onError: (_) {
      _ws = null;
      _kopma.add(null);
    });
  }

  void gonder(Map<String, dynamic> m) {
    final ws = _ws;
    if (ws == null) return;
    ws.sink.add(jsonEncode(m));
  }

  /// Belirli bir tipteki ilk mesajı bekler.
  Future<Map<String, dynamic>> bekle(String tip, {Duration sure = const Duration(seconds: 10)}) =>
      mesajlar.firstWhere((m) => m['t'] == tip).timeout(sure);

  Future<void> kapat() async {
    await _ws?.sink.close();
    _ws = null;
  }
}
