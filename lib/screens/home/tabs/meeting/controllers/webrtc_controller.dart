
import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:get/get.dart';
import 'dart:collection';
import '../service/socket_service.dart';
import 'package:flutter/services.dart';
import 'package:collection/collection.dart';
import 'package:permission_handler/permission_handler.dart';

class Participant {
  final String id;
  final String displayName;
  rtc.MediaStream? stream;

  Participant({required this.id, required this.displayName, this.stream});
}

class _Peer {
  final rtc.RTCPeerConnection pc;
  final bool initiator;

  _Peer({required this.pc, required this.initiator});
}

class WebRTCController extends GetxController {
  final String baseUrl, roomId, displayName;

  WebRTCController({
    required this.baseUrl,
    required this.roomId,
    required this.displayName,
  });

  final participants = <Participant>[].obs;
  final micOn = true.obs;
  final camState = 0.obs; // 0: off, 1: front, 2: back
  final isSharingScreen = false.obs;

  rtc.MediaStream? _local;
  final _peers = HashMap<String, _Peer>();
  late SocketService _sock;
  String selfId = '';
  bool _cameraEnabledBeforeShare = false;
  final _cameraToggleDebouncer = Debouncer(milliseconds: 900);
  final _screenShareDebouncer = Debouncer(milliseconds: 900);

  static const platform = MethodChannel('screen_service_channel');

  @override
  void onInit() async {
    super.onInit();
    await _checkPermissionsAndInitializeStream();
  }

  Future<bool> _checkPermissions() async {
    final cameraStatus = await Permission.camera.request();
    final micStatus = await Permission.microphone.request();
    if (!cameraStatus.isGranted || !micStatus.isGranted) {
      if (cameraStatus.isPermanentlyDenied || micStatus.isPermanentlyDenied) {
        Get.snackbar(
          'Permissions Denied',
          'Camera and microphone permissions are required. Please enable them in settings.',
          snackPosition: SnackPosition.BOTTOM,
        );
        await openAppSettings();
      }
      return false;
    }
    return true;
  }

  Future<void> _initializeLocalStream() async {
    try {
      final stream = await rtc.navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 1280, 'min': 640},
          'height': {'ideal': 720, 'min': 480},
          'frameRate': {'ideal': 30, 'min': 15},
        },
      });
      print(
        '[WebRTC] getUserMedia success: Tracks=${stream.getTracks().length}, VideoTracks=${stream.getVideoTracks().length}',
      );
      _local = stream;
      participants.clear();
      participants.add(
        Participant(id: 'self', displayName: displayName, stream: _local),
      );
      if (_local!.getVideoTracks().isNotEmpty) {
        camState.value = 1;
      } else {
        camState.value = 0;
      }
    } catch (e) {
      print('[WebRTC] getUserMedia error: $e');
      try {
        final stream = await rtc.navigator.mediaDevices.getUserMedia({
          'audio': true,
        });
        print(
          '[WebRTC] Fallback audio-only: Tracks=${stream.getTracks().length}',
        );
        _local = stream;
        participants.clear();
        participants.add(
          Participant(id: 'self', displayName: displayName, stream: _local),
        );
        camState.value = 0;
      } catch (fallbackE) {
        print('[WebRTC] Even audio failed: $fallbackE');
        Get.snackbar('Error', 'Failed to initialize media stream: $fallbackE');
      }
    }
    participants.refresh();
  }

  Future<void> _checkPermissionsAndInitializeStream() async {
    final hasPermissions = await _checkPermissions();
    if (hasPermissions) {
      await _initializeLocalStream();
    } else {
      print('[WebRTC] Permissions not granted, skipping stream initialization');
      Get.snackbar('Error', 'Camera and microphone permissions are required');
    }
  }

  void attachSocket(SocketService sock) {
    _sock = sock;
    selfId = sock.id;

    sock.onOffer = _handleOffer;
    sock.onAnswer = _handleAnswer;
    sock.onIce = _handleIce;
  }

  Future<void> addPeer(String id, String name) async {
    if (_peers.containsKey(id)) return;

    final initiator = selfId.compareTo(id) < 0;
    final pc = await _createPC(id, initiator);

    _peers[id] = _Peer(pc: pc, initiator: initiator);
    participants.add(Participant(id: id, displayName: name));

    if (_local != null && _local!.getTracks().isNotEmpty) {
      for (final track in _local!.getTracks()) {
        try {
          await pc.addTrack(track, _local!);
          print(
            '[WebRTC] Added track: ${track.kind} (id: ${track.id}) to peer $id',
          );
        } catch (e) {
          print('[WebRTC] Failed to add track to peer $id: $e');
        }
      }
    }

    if (isSharingScreen.value) {
      await _renegotiateForPeer(pc);
    }
    participants.refresh();
  }

  Future<void> _renegotiateForPeer(rtc.RTCPeerConnection pc) async {
    try {
      final offer = await pc.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });
      await pc.setLocalDescription(offer);
      final desc = await pc.getLocalDescription();
      if (desc != null) {
        final peerId = _peers.keys.firstWhere(
          (k) => _peers[k]?.pc == pc,
          orElse: () => '',
        );
        final peer = _peers[peerId];
        if (peer != null && peer.initiator) {
          _sock.emitOffer(peerId, desc.toMap());
          print('[WebRTC] Offer sent for renegotiation to peer $peerId');
        }
      }
      print('[WebRTC] Renegotiation completed for peer');
    } catch (e) {
      print('[WebRTC] Renegotiation error: $e');
      // Attempt to restart ICE if renegotiation fails
      final peerId = _peers.keys.firstWhere(
        (k) => _peers[k]?.pc == pc,
        orElse: () => '',
      );
      if (peerId.isNotEmpty) {
        _peers[peerId]?.pc.restartIce();
        print(
          '[WebRTC] Restarted ICE for peer $peerId due to renegotiation failure',
        );
      }
    }
  }

  void removePeer(String id) {
    _peers[id]?.pc.close();
    _peers.remove(id);
    participants.removeWhere((p) => p.id == id);
    participants.refresh();
  }

  void toggleMic() {
    micOn.toggle();
    _local?.getAudioTracks().forEach((t) => t.enabled = micOn.value);
    participants.refresh();
  }

  Future<void> setFrontCamera() async {
    _cameraToggleDebouncer.run(() async {
      if (isSharingScreen.value) {
        print('[WebRTC] Camera toggle ignored during screen share');
        return;
      }

      final hasPermissions = await _checkPermissions();
      if (!hasPermissions) {
        Get.snackbar('Error', 'Camera permission required to toggle camera');
        return;
      }

      if (camState.value == 1) {
        print('[WebRTC] Front camera already active');
        return;
      }

      // camera off
      final oldVideoTrack = _local?.getVideoTracks().firstOrNull;
      if (oldVideoTrack != null) {
        oldVideoTrack.enabled = false; // ✅ au lieu de stop
        // matna7ihch mel stream
        for (var peer in _peers.values) {
          final sender = (await peer.pc.getSenders()).firstWhereOrNull(
            (s) => s.track?.kind == 'video',
          );
          if (sender != null) await sender.replaceTrack(null);
        }
      }

      camState.value = 0;
      await _recreateAndAddCameraTrack(false);
      camState.value = 1;

      participants.firstWhere((p) => p.id == 'self').stream = _local;
      participants.refresh();
      print('[WebRTC] Front camera set successfully');
    });
  }

  Future<void> cycleCamera() async {
    _cameraToggleDebouncer.run(() async {
      if (isSharingScreen.value) {
        print('[WebRTC] Camera toggle ignored during screen share');
        return;
      }

      final hasPermissions = await _checkPermissions();
      if (!hasPermissions) {
        Get.snackbar('Error', 'Camera permission required to toggle camera');
        return;
      }

      final newState = (camState.value + 1) % 3;
      camState.value = newState;

      final oldVideoTrack = _local?.getVideoTracks().firstOrNull;
      if (oldVideoTrack != null) {
        oldVideoTrack.stop();
        oldVideoTrack.enabled = false;
        _local?.removeTrack(oldVideoTrack);
      }

      if (newState == 0) {
        for (var peer in _peers.values) {
          final senders = await peer.pc.getSenders();
          final videoSender = senders.firstWhereOrNull(
            (s) => s.track?.kind == 'video',
          );
          if (videoSender != null) {
            await videoSender.replaceTrack(null);
          }
        }
      } else {
        await _recreateAndAddCameraTrack(newState == 2);
      }
      participants.firstWhere((p) => p.id == 'self').stream = _local;
      participants.refresh();
    });
  }

  Future<void> toggleScreenShare() async {
    _screenShareDebouncer.run(() async {
      try {
        // Check permissions before proceeding
        final hasPermissions = await _checkPermissions();
        if (!hasPermissions) {
          Get.snackbar(
            'Error',
            'Camera permission required for video operations',
          );
          return;
        }

        if (isSharingScreen.value) {
          // Stop screen sharing
          final currentVideoTrack = _local?.getVideoTracks().firstOrNull;
          if (currentVideoTrack != null) {
            currentVideoTrack.enabled = false;
            currentVideoTrack.stop();
            _local?.removeTrack(currentVideoTrack);
            print('[WebRTC] Stopped and removed screen-sharing video track');
          }

          // Stop foreground service
          await platform.invokeMethod('stopForegroundService').catchError((e) {
            print('[WebRTC] Error stopping foreground service: $e');
          });

          isSharingScreen.value = false;

          // Ensure local stream is valid
          if (_local == null) {
            await _initializeLocalStream();
          }

          // Restore camera if it was enabled before
          if (_cameraEnabledBeforeShare) {
            print('[WebRTC] Restoring camera after screen share');
            await _recreateAndAddCameraTrack(false); // Use front camera
            camState.value = 1; // Set to front camera
          } else {
            camState.value = 0; // Camera off
          }

          // Update local participant stream
          final selfParticipant = participants.firstWhereOrNull(
            (p) => p.id == 'self',
          );
          if (selfParticipant != null) {
            selfParticipant.stream = _local;
          } else {
            participants.add(
              Participant(id: 'self', displayName: displayName, stream: _local),
            );
          }
          participants.refresh();
          print(
            '[WebRTC] Updated local participant stream after stopping screen share',
          );

          // Renegotiate with all peers
          for (var peer in _peers.values) {
            final senders = await peer.pc.getSenders();
            final videoSender = senders.firstWhereOrNull(
              (s) => s.track?.kind == 'video',
            );
            final newVideoTrack = _local?.getVideoTracks().firstOrNull;
            if (videoSender != null) {
              await videoSender.replaceTrack(newVideoTrack);
              print(
                '[WebRTC] Replaced video track for peer ${peer.pc.hashCode}',
              );
            } else if (newVideoTrack != null) {
              await peer.pc.addTrack(newVideoTrack, _local!);
              print(
                '[WebRTC] Added new video track for peer ${peer.pc.hashCode}',
              );
            }
            await _renegotiateForPeer(peer.pc);
          }

          print(
            '[WebRTC] Screen share stopped and camera restored successfully',
          );
        } else {
          // Store camera state before starting screen share
          _cameraEnabledBeforeShare = camState.value != 0;

          // Stop camera if active
          final oldVideoTrack = _local?.getVideoTracks().firstOrNull;
          if (oldVideoTrack != null) {
            oldVideoTrack.enabled = false;
            oldVideoTrack.stop();
            _local?.removeTrack(oldVideoTrack);
            print(
              '[WebRTC] Stopped and removed camera video track before screen share',
            );
          }

          // Start foreground service for screen sharing
          await platform
              .invokeMethod('startForegroundService', {
                'notificationTitle': 'Screen Sharing Active',
                'notificationText': 'Tap to stop sharing',
              })
              .catchError((e) {
                print('[WebRTC] Error starting foreground service: $e');
                throw e;
              });

          // Get screen sharing stream
          final screenStream = await rtc.navigator.mediaDevices.getDisplayMedia(
            {'video': true},
          );

          final newVideoTrack = screenStream.getVideoTracks().first;

          // Ensure local stream exists
          if (_local == null) {
            _local = await rtc.navigator.mediaDevices.getUserMedia({
              'audio': true,
            });
            print(
              '[WebRTC] Created new local stream with audio for screen share',
            );
          }

          // Add screen sharing track
          _local?.addTrack(newVideoTrack);
          print('[WebRTC] Added screen-sharing track to local stream');

          // Update senders for all peers
          for (var peer in _peers.values) {
            final senders = await peer.pc.getSenders();
            final videoSender = senders.firstWhereOrNull(
              (s) => s.track?.kind == 'video',
            );
            if (videoSender != null) {
              await videoSender.replaceTrack(newVideoTrack);
              print(
                '[WebRTC] Replaced video track with screen share for peer ${peer.pc.hashCode}',
              );
            } else {
              await peer.pc.addTrack(newVideoTrack, _local!);
              print(
                '[WebRTC] Added screen-sharing track for peer ${peer.pc.hashCode}',
              );
            }
            await _renegotiateForPeer(peer.pc);
          }

          // Update local participant stream
          final selfParticipant = participants.firstWhereOrNull(
            (p) => p.id == 'self',
          );
          if (selfParticipant != null) {
            selfParticipant.stream = _local;
          } else {
            participants.add(
              Participant(id: 'self', displayName: displayName, stream: _local),
            );
          }
          participants.refresh();
          print('[WebRTC] Updated local participant stream for screen share');

          // Handle track end (e.g., user stops sharing)
          newVideoTrack.onEnded = () {
            if (isSharingScreen.value) {
              print(
                '[WebRTC] Screen share track ended, toggling screen share off',
              );
              toggleScreenShare();
            }
          };

          isSharingScreen.value = true;
          camState.value = 0; // Camera off during screen share
          print('[WebRTC] Screen share started successfully');
        }
      } catch (e) {
        print('[WebRTC] Error toggling screen share: $e');
        isSharingScreen.value = false;
        camState.value = _cameraEnabledBeforeShare ? 1 : 0;
        await platform.invokeMethod('stopForegroundService').catchError((_) {});
        Get.snackbar('Error', 'Failed to toggle screen sharing: $e');
        // Attempt to restore camera on error
        if (_cameraEnabledBeforeShare) {
          try {
            await _recreateAndAddCameraTrack(false);
            final selfParticipant = participants.firstWhereOrNull(
              (p) => p.id == 'self',
            );
            if (selfParticipant != null) {
              selfParticipant.stream = _local;
            }
            participants.refresh();
            print('[WebRTC] Restored camera after screen share error');
          } catch (restoreError) {
            print(
              '[WebRTC] Error restoring camera after screen share failure: $restoreError',
            );
            Get.snackbar('Error', 'Failed to restore camera: $restoreError');
          }
        }
      }
    });
  }

  Future<void> _recreateAndAddCameraTrack(bool useBackCamera) async {
    try {
      // Clean up existing video track
      final oldVideoTrack = _local?.getVideoTracks().firstOrNull;
      if (oldVideoTrack != null) {
        oldVideoTrack.enabled = false;
        oldVideoTrack.stop();
        _local?.removeTrack(oldVideoTrack);
        print('[WebRTC] Removed old video track');
      }

      // Ensure camera permission
      final hasPermissions = await _checkPermissions();
      if (!hasPermissions) {
        Get.snackbar('Error', 'Camera permission required to switch camera');
        camState.value = 0;
        return;
      }

      // Create new camera stream
      final facingMode = useBackCamera ? 'environment' : 'user';
      final cameraStream = await rtc.navigator.mediaDevices.getUserMedia({
        'video': {
          'facingMode': facingMode,
          'width': {'ideal': 1280, 'min': 640},
          'height': {'ideal': 720, 'min': 480},
          'frameRate': {'ideal': 30, 'min': 15},
        },
        'audio': _local?.getAudioTracks().isNotEmpty ?? false,
      });

      final newVideoTrack = cameraStream.getVideoTracks().first;

      // Ensure local stream exists
      if (_local == null) {
        _local = await rtc.navigator.mediaDevices.getUserMedia({'audio': true});
        print('[WebRTC] Created new local stream with audio');
      }

      // Add new video track
      _local?.addTrack(newVideoTrack);
      print('[WebRTC] Added new camera track with facing: $facingMode');

      // Update senders for all peers
      for (var peer in _peers.values) {
        final senders = await peer.pc.getSenders();
        final videoSender = senders.firstWhereOrNull(
          (s) => s.track?.kind == 'video',
        );
        if (videoSender != null) {
          await videoSender.replaceTrack(newVideoTrack);
          print('[WebRTC] Replaced video track for peer ${peer.pc.hashCode}');
        } else {
          await peer.pc.addTrack(newVideoTrack, _local!);
          print('[WebRTC] Added new video track for peer ${peer.pc.hashCode}');
        }
        await _renegotiateForPeer(peer.pc);
      }

      // Clean up camera stream tracks not in use
      cameraStream.getTracks().forEach((t) {
        if (!(_local?.getVideoTracks().contains(t) ?? false)) {
          t.stop();
        }
      });
      cameraStream.dispose();

      // Update local participant
      final selfParticipant = participants.firstWhereOrNull(
        (p) => p.id == 'self',
      );
      if (selfParticipant != null) {
        selfParticipant.stream = _local;
      } else {
        participants.add(
          Participant(id: 'self', displayName: displayName, stream: _local),
        );
      }
      participants.refresh();

      print(
        '[WebRTC] Camera track recreated successfully with facing: $facingMode',
      );
    } catch (e) {
      print('[WebRTC] Error recreating camera track: $e');
      if (useBackCamera) {
        print('[WebRTC] Back camera failed, falling back to front');
        camState.value = 1;
        await _recreateAndAddCameraTrack(false);
      } else {
        camState.value = 0;
        Get.snackbar('Error', 'Failed to switch camera: $e');
      }
      final selfParticipant = participants.firstWhereOrNull(
        (p) => p.id == 'self',
      );
      if (selfParticipant != null) {
        selfParticipant.stream = _local;
      }
      participants.refresh();
    }
  }

  void leave() async {
    if (isSharingScreen.value) {
      await toggleScreenShare();
      await Future.delayed(const Duration(milliseconds: 900));
    }
    _local?.getTracks().forEach((t) {
      t.stop();
      t.enabled = false;
    });
    _local?.dispose();
    _local = null;
    for (var peer in _peers.values) {
      peer.pc.close();
    }
    _peers.clear();
    participants.clear();
    await platform.invokeMethod('stopForegroundService').catchError((_) {});
    print('[WebRTC] Cleaned up and left room');
  }

  void reset() async {
    leave();
    await _checkPermissionsAndInitializeStream();
    print('[WebRTC] Controller reset for rejoining');
  }

  @override
  void onClose() {
    // Do not call leave() to allow rejoining
    super.onClose();
  }

  Future<rtc.RTCPeerConnection> _createPC(
    String remoteId,
    bool initiator,
  ) async {
    final pc = await rtc.createPeerConnection({
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
        {'urls': 'stun:stun2.l.google.com:19302'},
      ],
      'sdpSemantics': 'unified-plan',
    });

    if (_local != null && _local!.getTracks().isNotEmpty) {
      for (final track in _local!.getTracks()) {
        try {
          await pc.addTrack(track, _local!);
          print(
            '[WebRTC] Added track: ${track.kind} (id: ${track.id}) to peer $remoteId',
          );
        } catch (addE) {
          print('[WebRTC] Failed to add track ${track.kind}: $addE');
        }
      }
    } else {
      print('[WebRTC] No local tracks to add for peer $remoteId');
    }

    pc.onTrack = (evt) {
      if (evt.streams.isNotEmpty) {
        final p = participants.firstWhereOrNull((e) => e.id == remoteId);
        if (p != null) {
          p.stream = evt.streams[0];
        } else {
          participants.add(
            Participant(id: remoteId, displayName: '', stream: evt.streams[0]),
          );
        }
        participants.refresh();
        print(
          '[WebRTC] Remote stream set for peer $remoteId, Tracks=${evt.streams[0].getTracks().length}',
        );
      } else {
        print('[WebRTC] No streams received for peer $remoteId');
      }
    };

    pc.onIceCandidate = (c) {
      if (c != null) {
        _sock.emitIce(remoteId, c.toMap());
        print('[WebRTC] ICE candidate sent for peer $remoteId');
      }
    };

    pc.onConnectionState = (s) {
      print('[WebRTC] Connection state for peer $remoteId: $s');
      if (s == rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        pc.restartIce();
        print('[WebRTC] Restarting ICE for peer $remoteId');
      }
    };

    pc.onSignalingState = (s) {
      print('[WebRTC] Signaling state for peer $remoteId: $s');
    };

    if (initiator) {
      final offer = await pc.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });
      await pc.setLocalDescription(offer);
      final desc = await pc.getLocalDescription();
      if (desc != null) {
        _sock.emitOffer(remoteId, desc.toMap());
        print('[WebRTC] Offer sent to peer $remoteId');
      }
    }

    return pc;
  }

  Future<void> _handleOffer(String from, Map sdp) async {
    try {
      var peer = _peers[from];
      if (peer == null) {
        final pc = await _createPC(from, false);
        peer = _Peer(pc: pc, initiator: false);
        _peers[from] = peer;
        participants.add(Participant(id: from, displayName: ''));
      }

      final pc = peer.pc;

      await pc.setRemoteDescription(
        rtc.RTCSessionDescription(
          sdp['sdp'].toString(),
          sdp['type'].toString().toLowerCase(),
        ),
      );

      final answer = await pc.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });

      await pc.setLocalDescription(answer);
      final desc = await pc.getLocalDescription();
      if (desc != null) {
        _sock.emitAnswer(from, desc.toMap());
        print('[WebRTC] Answer sent to peer $from');
      }
    } catch (e) {
      print('[WebRTC] Offer handling error: $e');
    }
  }

  Future<void> _handleAnswer(String from, Map sdp) async {
    try {
      final pc = _peers[from]?.pc;
      if (pc == null) return;

      await pc.setRemoteDescription(
        rtc.RTCSessionDescription(
          sdp['sdp'].toString(),
          sdp['type'].toString().toLowerCase(),
        ),
      );
      print('[WebRTC] Answer received and set for peer $from');
    } catch (e) {
      print('[WebRTC] Answer handling error: $e');
    }
  }

  Future<void> _handleIce(String from, Map ice) async {
    try {
      final pc = _peers[from]?.pc;
      if (pc == null) return;

      final candidate = rtc.RTCIceCandidate(
        ice['candidate'].toString(),
        ice['sdpMid'].toString(),
        ice['sdpMLineIndex'] is String
            ? int.parse(ice['sdpMLineIndex'])
            : ice['sdpMLineIndex'],
      );

      await pc.addCandidate(candidate);
      print('[WebRTC] ICE candidate added for peer $from');
    } catch (e) {
      print('[WebRTC] ICE handling error: $e');
    }
  }
}

class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void cancel() {
    _timer?.cancel();
  }
}
