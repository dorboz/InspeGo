import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:http/http.dart' as http;
import 'dart:convert';

class SocketService {
  final String baseUrl;
  io.Socket? _socket;

  String currentRoomId = '';
  String currentDisplayName = '';

  String get id => _socket?.id ?? '';
  bool get isConnected => _socket?.connected ?? false;

  SocketService({required this.baseUrl});

  void Function()? onApproved;
  void Function(List users)? onExistingUsers;
  void Function(String, String)? onUserConnected;
  void Function(String)? onUserDisconnected;
  void Function(List)? onChatHistory;
  void Function(Map)? onChat;
  void Function(String, Map)? onOffer;
  void Function(String, Map)? onAnswer;
  void Function(String, Map)? onIce;
  void Function(String, String)? onPendingRequest;

  void connectAndJoin(
    String roomId,
    String name, {
    void Function()? onApproved,
    void Function(List users)? onExistingUsers,
    void Function(String, String)? onUserConnected,
    void Function(String)? onUserDisconnected,
    void Function(List)? onChatHistory,
    void Function(Map)? onChat,
    void Function(String, Map)? onOffer,
    void Function(String, Map)? onAnswer,
    void Function(String, Map)? onIce,
    void Function(String, String)? onPendingRequest,
  }) {
    currentRoomId = roomId;
    currentDisplayName = name;

    this.onApproved = onApproved;
    this.onExistingUsers = onExistingUsers;
    this.onUserConnected = onUserConnected;
    this.onUserDisconnected = onUserDisconnected;
    this.onChatHistory = onChatHistory;
    this.onChat = onChat;
    this.onOffer = onOffer;
    this.onAnswer = onAnswer;
    this.onIce = onIce;
    this.onPendingRequest = onPendingRequest;

    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(1000)
          .disableAutoConnect()
          .build(),
    );

    _socket!
      ..onConnect((_) {
        debugPrint('[Socket] ✔ connected → join-room');
        emitJoinRoom(roomId, name);
      })
      ..onReconnect((_) {
        debugPrint('[Socket] ✔ reconnected → rejoin room');
        emitJoinRoom(currentRoomId, currentDisplayName);
      })
      ..onDisconnect((_) {
        debugPrint('[Socket] ✘ disconnected');
      })
      ..onError((error) {
        debugPrint('[Socket] Error: $error');
      })
      ..on('approved', (_) => this.onApproved?.call())
      ..on(
        'pending-request',
        (d) => this.onPendingRequest?.call(d['id'], d['name']),
      )
      ..on(
        'existing-users',
        (u) => this.onExistingUsers?.call(List<Map>.from(u)),
      )
      ..on(
        'user-connected',
        (d) => this.onUserConnected?.call(d['id'], d['name']),
      )
      ..on('user-disconnected', (id) => this.onUserDisconnected?.call(id))
      ..on('chat-history', (h) => this.onChatHistory?.call(List<Map>.from(h)))
      ..on('chat', (p) => this.onChat?.call(Map<String, dynamic>.from(p)))
      ..on(
        'offer',
        (d) =>
            this.onOffer?.call(d['from'], Map<String, dynamic>.from(d['sdp'])),
      )
      ..on(
        'answer',
        (d) =>
            this.onAnswer?.call(d['from'], Map<String, dynamic>.from(d['sdp'])),
      )
      ..on(
        'ice',
        (d) => this.onIce?.call(d['from'], Map<String, dynamic>.from(d['ice'])),
      );

    _socket!.connect();
  }

  void emitJoinRoom(String roomId, String name) =>
      _socket?.emit('join-room', {'roomId': roomId, 'name': name});

  void enterRoom(String roomId, String name) =>
      _socket?.emit('enter-room', {'roomId': roomId, 'name': name});

  void approveUser(String roomId, String id, bool allow) => _socket?.emit(
        'approve-user',
        {'roomId': roomId, 'id': id, 'allow': allow},
      );

  void emitOffer(String to, Map sdp) =>
      _socket?.emit('offer', {'to': to, 'sdp': sdp});

  void emitAnswer(String to, Map sdp) =>
      _socket?.emit('answer', {'to': to, 'sdp': sdp});

  void emitIce(String to, Map ice) =>
      _socket?.emit('ice', {'to': to, 'ice': ice});

  void sendMessage(String roomId, String name, String msg) {
    if (!_socket!.connected) {
      debugPrint('[Socket] Not connected, attempting to reconnect');
      _socket!.connect();
      Future.delayed(const Duration(seconds: 1), () {
        if (_socket!.connected) {
          _socket!.emit('chat', {'roomId': roomId, 'name': name, 'msg': msg});
        } else {
          debugPrint('[Socket] Failed to reconnect for message sending');
          Get.snackbar('Error', 'Failed to send message: Not connected');
        }
      });
    } else {
      _socket!.emit('chat', {'roomId': roomId, 'name': name, 'msg': msg});
    }
  }

  void sendMessageHttp(String roomId, String name, String msg) async {
    if (msg.trim().isNotEmpty) {
      try {
        final response = await http.post(
          Uri.parse('$baseUrl/rooms/$roomId/chat'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'name': name, 'msg': msg.trim()}),
        );
        if (response.statusCode == 200) {
          debugPrint('[SocketService] Sent message via HTTP: $name: $msg');
        } else {
          debugPrint(
            '[SocketService] Failed to send message via HTTP: ${response.body}',
          );
          Get.snackbar('Error', 'Failed to send message: ${response.body}');
        }
      } catch (e) {
        debugPrint('[SocketService] HTTP error: $e');
        Get.snackbar('Error', 'Failed to send message: $e');
      }
    }
  }

  void leaveRoom() {
    try {
      if (_socket != null && _socket!.connected) {
        _socket!.emit('leave-room', {
          'roomId': currentRoomId,
          'name': currentDisplayName,
        });
        _socket!.disconnect();
      }
      _socket?.dispose();
      _socket = null;
      currentRoomId = '';
      currentDisplayName = '';
      debugPrint('[Socket] ✔ left room & disposed');
    } catch (e) {
      debugPrint('[Socket] leaveRoom error: $e');
    }
  }

  void dispose() {
    try {
      debugPrint('[Socket] dispose()');
      _socket?.dispose();
      _socket = null;
    } catch (e) {
      debugPrint('[Socket] dispose error: $e');
    }
  }
}
