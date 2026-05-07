library;

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:path_provider/path_provider.dart';
import '../constants/app_config.dart';

typedef ChatResponseCallback = void Function({
  required String chatId,
  required String chatbotId,
  required String reply,
});

class WebSocketService {
  io.Socket? _socket;
  bool _isConnected = false;
  String? _currentChatId;
  ChatResponseCallback? _onChatResponse;
  File? _logFile;

  bool get isConnected => _isConnected;

  void setChatResponseCallback(ChatResponseCallback? callback) {
    _onChatResponse = callback;
  }

  Future<File> _getLogFile() async {
    if (_logFile != null) return _logFile!;
    final dir = await getApplicationDocumentsDirectory();
    _logFile = File('${dir.path}/websocket_log.txt');
    return _logFile!;
  }

  Future<void> _writeLog(String message) async {
    try {
      final file = await _getLogFile();
      final timestamp = DateTime.now().toIso8601String();
      await file.writeAsString('[$timestamp] $message\n', mode: FileMode.append);
    } catch (e) {
      debugPrint('Failed to write log: $e');
    }
  }

  Future<String> getLogs() async {
    try {
      final file = await _getLogFile();
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (e) {
      return 'Error reading logs: $e';
    }
    return 'No logs found';
  }

  Future<void> clearLogs() async {
    try {
      final file = await _getLogFile();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Failed to clear logs: $e');
    }
  }

  Future<void> connect(String chatId) async {
    if (_socket != null && _isConnected && _currentChatId == chatId) return;

    disconnect();

    _currentChatId = chatId;

    final botCreatorUrl = AppConfig.botCreatorUrl;
    final baseUrl = botCreatorUrl.replaceAll(RegExp(r'/$'), '');
    final wsUrl = baseUrl.replaceAll(RegExp(r'^https?'), 'wss');

    _socket = io.io(
      '$wsUrl/ws',
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setQuery({'userId': chatId})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('WebSocket connected: ${_socket?.id}');
      _writeLog('WebSocket connected: ${_socket?.id}');
      _isConnected = true;
      _socket!.emit('subscribe', {'userId': chatId});
      _writeLog('Subscribed with userId: $chatId');
    });

    _socket!.onDisconnect((reason) {
      debugPrint('WebSocket disconnected: $reason');
      _writeLog('WebSocket disconnected: $reason');
      _isConnected = false;
    });

    _socket!.onConnectError((err) {
      debugPrint('WebSocket connection error: $err');
      _writeLog('WebSocket connection error: $err');
    });

    _socket!.on('chat:response', (data) {
      debugPrint('Received WebSocket message: $data');
      _writeLog('Received chat:response: $data');

      if (data is Map && _onChatResponse != null) {
        final chatId = data['chatId'] as String? ?? '';
        final chatbotId = data['chatbotId'] as String? ?? '';
        final reply = data['reply'] as String? ?? '';
        if (reply.isNotEmpty) {
          _onChatResponse!(
            chatId: chatId,
            chatbotId: chatbotId,
            reply: reply,
          );
        }
      }
    });
  }

  void disconnect() {
    _writeLog('WebSocket disconnecting...');
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
    _currentChatId = null;
    _writeLog('WebSocket disconnected');
  }
}

final webSocketServiceProvider = Provider<WebSocketService>((ref) {
  final service = WebSocketService();
  ref.onDispose(() => service.disconnect());
  return service;
});
