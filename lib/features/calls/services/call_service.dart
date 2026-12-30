import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hashchat_supabase/core/services/notification_service.dart';
import 'package:hashchat_supabase/features/auth/models/auth_models.dart';
import 'package:hashchat_supabase/features/auth/services/auth_service.dart';
import 'package:hashchat_supabase/features/calls/models/call_models.dart';
import 'package:hashchat_supabase/features/chat/services/chat_service.dart';

enum CallPhase {
  idle,
  outgoingRinging,
  incomingRinging,
  connecting,
  connected,
}

/// P2P Audio & Video Calling UI controller using WebRTC.
class CallService extends ChangeNotifier {
  CallService({
    required this.authService,
    required this.chatService,
    required this.notificationService,
  }) {
    chatService.onCallSignal = handleSignal;
  }

  static const _kHistoryKey = 'hc_call_history_v2';
  static const Map<String, dynamic> _iceConfig = {
    'sdpSemantics': 'unified-plan',
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
      {'urls': 'stun:stun.cloudflare.com:3478'},
      {
        'urls': [
          'turn:openrelay.metered.ca:80',
          'turn:openrelay.metered.ca:443',
          'turn:openrelay.metered.ca:443?transport=tcp',
        ],
        'username': 'openrelay',
        'credential': 'openrelay',
      },
    ],
  };

  final AuthService authService;
  final ChatService chatService;
  final NotificationService notificationService;

  void Function(PeerUser caller, bool isVideo, String callId)?
      onIncomingCallUi;

  CallPhase _phase = CallPhase.idle;
  PeerUser? _activePeer;
  String? _activeCallId;
  String? _activeConvId;
  bool _isVideo = false;
  bool _isOutgoing = false;
  bool _micMuted = false;
  bool _speakerOn = false;
  bool _cameraEnabled = true;
  int _durationSeconds = 0;
  String? _lastError;

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  final RTCVideoRenderer localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();
  bool _renderersReady = false;

  Map<String, dynamic>? _pendingOffer;
  final List<Map<String, dynamic>> _localIceCandidates = [];
  final Map<String, List<Map<String, dynamic>>> _queuedIceByCall = {};
  final Set<String> _processedSigIds = {};
  Timer? _durationTimer;
  Timer? _ringTimeoutTimer;
  Timer? _callSignalPollTimer;
  List<CallRecord> _history = [];

  void _startFastCallSignalPoll() {
    _callSignalPollTimer?.cancel();
    _callSignalPollTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      if (_phase == CallPhase.idle) {
        _stopFastCallSignalPoll();
        return;
      }
      chatService.pollCallSignalsOnce();
    });
  }

  void _stopFastCallSignalPoll() {
    _callSignalPollTimer?.cancel();
    _callSignalPollTimer = null;
  }

  CallPhase get phase => _phase;
  PeerUser? get activePeer => _activePeer;
  String? get activeCallId => _activeCallId;
  bool get isVideo => _isVideo;
  bool get isOutgoing => _isOutgoing;
  bool get micMuted => _micMuted;
  bool get speakerOn => _speakerOn;
  bool get cameraEnabled => _cameraEnabled;
  int get durationSeconds => _durationSeconds;
  String? get lastError => _lastError;
  List<CallRecord> get history => _history;

  Future<void> initialize() async {
    await loadHistory();
  }

  Future<void> _ensureRenderers() async {
    if (_renderersReady) return;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _renderersReady = true;
  }

  Future<void> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getStringList(_kHistoryKey) ?? const [];
      _history = raw
          .map((e) => CallRecord.fromJson(
              Map<String, dynamic>.from(jsonDecode(e) as Map)))
          .toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveRecord(CallRecord record) async {
    _history = [record, ..._history.where((r) => r.id != record.id)]
        .take(80)
        .toList();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _kHistoryKey,
        _history.map((e) => jsonEncode(e.toJson())).toList(),
      );
    } catch (_) {}
  }

  Future<bool> startCall({
    required PeerUser peer,
    required String? conversationId,
    required bool isVideo,
  }) async {
    if (_phase != CallPhase.idle) return false;
    final me = authService.currentUser;
    if (me == null) return false;

    final permsOk = kIsWeb ? true : await _requestMediaPermissions(isVideo: isVideo);
    if (!permsOk) {
      _lastError = 'Microphone/Camera permission denied';
      notifyListeners();
      return false;
    }

    _lastError = null;
    _localIceCandidates.clear();
    _activeCallId =
        '${DateTime.now().millisecondsSinceEpoch}_${peer.id.substring(0, peer.id.length < 6 ? peer.id.length : 6)}';
    _activePeer = peer;
    _activeConvId = conversationId;
    _isVideo = isVideo;
    _isOutgoing = true;
    _micMuted = false;
    _speakerOn = isVideo;
    _cameraEnabled = isVideo;
    _durationSeconds = 0;
    _phase = CallPhase.outgoingRinging;
    notifyListeners();

    try {
      await _setupPeerConnection(isVideo: isVideo, peerId: peer.id);
      final offer = await _pc!.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': isVideo,
      });
      await _pc!.setLocalDescription(offer);
      await Future<void>.delayed(const Duration(milliseconds: 500));

      await chatService.sendCallSignal(peer.id, {
        'type': 'offer',
        'call_id': _activeCallId,
        'conversation_id': conversationId,
        'is_video': isVideo,
        'sdp': offer.sdp,
        'sdp_type': offer.type,
        'candidates': List<Map<String, dynamic>>.from(_localIceCandidates),
        'caller': {
          'id': me.id,
          'handle': me.handle,
          'display_name': me.displayName,
          'about': me.about,
          'avatar_color': me.avatarColor,
        },
      });

      _ringTimeoutTimer?.cancel();
      _ringTimeoutTimer = Timer(const Duration(seconds: 40), () {
        if (_phase == CallPhase.outgoingRinging) {
          endCall(status: CallStatus.missed);
        }
      });
      _startFastCallSignalPoll();
      return true;
    } catch (e) {
      _lastError = e.toString();
      await _cleanupCall(CallStatus.ended);
      return false;
    }
  }

  Future<void> acceptIncomingCall() async {
    final offerMap = _pendingOffer;
    final peer = _activePeer;
    final callId = _activeCallId;
    if (offerMap == null ||
        peer == null ||
        callId == null ||
        _phase != CallPhase.incomingRinging) {
      return;
    }

    final permsOk =
        kIsWeb ? true : await _requestMediaPermissions(isVideo: _isVideo);
    if (!permsOk) {
      await rejectIncomingCall();
      return;
    }

    await notificationService.cancelNotificationForCall(callId);
    _localIceCandidates.clear();

    final bundledCands = offerMap['candidates'];
    if (bundledCands is List) {
      final queue = _queuedIceByCall.putIfAbsent(callId, () => []);
      for (final c in bundledCands) {
        if (c is Map) queue.add(Map<String, dynamic>.from(c));
      }
    }

    _phase = CallPhase.connecting;
    notifyListeners();
    _startFastCallSignalPoll();

    try {
      await _setupPeerConnection(isVideo: _isVideo, peerId: peer.id);
      await _pc!.setRemoteDescription(
        RTCSessionDescription(
          offerMap['sdp']?.toString(),
          offerMap['sdp_type']?.toString() ?? 'offer',
        ),
      );
      await _flushQueuedIce(callId);

      final answer = await _pc!.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': _isVideo,
      });
      await _pc!.setLocalDescription(answer);
      await Future<void>.delayed(const Duration(milliseconds: 400));

      await chatService.sendCallSignal(peer.id, {
        'type': 'answer',
        'call_id': callId,
        'conversation_id': _activeConvId,
        'sdp': answer.sdp,
        'sdp_type': answer.type,
        'candidates': List<Map<String, dynamic>>.from(_localIceCandidates),
      });

      _markConnected();
    } catch (e) {
      _lastError = e.toString();
      await _cleanupCall(CallStatus.ended);
    }
  }

  Future<void> rejectIncomingCall() async {
    final peer = _activePeer;
    final callId = _activeCallId;
    if (callId != null) {
      await notificationService.cancelNotificationForCall(callId);
    }
    if (peer != null && callId != null) {
      await chatService.sendCallSignal(peer.id, {
        'type': 'reject',
        'call_id': callId,
        'conversation_id': _activeConvId,
      });
    }
    await _cleanupCall(CallStatus.declined);
  }

  Future<void> endCall({CallStatus status = CallStatus.ended}) async {
    final peer = _activePeer;
    final callId = _activeCallId;
    if (peer != null && callId != null) {
      await chatService.sendCallSignal(peer.id, {
        'type': 'hangup',
        'call_id': callId,
        'conversation_id': _activeConvId,
      });
    }
    await _cleanupCall(
      _durationSeconds > 0 ? CallStatus.ended : status,
    );
  }

  Future<void> handleSignal(Map<String, dynamic> raw) async {
    final payload = ChatService.unwrapBroadcastPayload(raw);
    final sigId = payload['sig_id']?.toString() ?? '';
    if (sigId.isNotEmpty && !_processedSigIds.add(sigId)) return;

    final senderId = payload['sender_id']?.toString();
    if (senderId != null && senderId == authService.currentUser?.id) return;

    final type = payload['type']?.toString() ?? '';
    final callId = payload['call_id']?.toString() ?? '';
    if (type.isEmpty || callId.isEmpty) return;

    if (type == 'ice' || type == 'ice_batch') {
      final list = type == 'ice_batch'
          ? (payload['candidates'] is List ? payload['candidates'] as List : const [])
          : (payload['candidate'] is Map ? [payload['candidate']] : const []);
      for (final rawCand in list) {
        if (rawCand is Map) {
          final candMap = Map<String, dynamic>.from(rawCand);
          if (callId == _activeCallId &&
              _pc != null &&
              await _pc!.getRemoteDescription() != null) {
            await _addRemoteCandidate(candMap);
          } else {
            _queuedIceByCall.putIfAbsent(callId, () => []).add(candMap);
          }
        }
      }
      return;
    }

    if (type == 'offer') {
      final callerRaw = payload['caller'];
      if (callerRaw is! Map) return;
      final caller = PeerUser.fromJson(Map<String, dynamic>.from(callerRaw));
      if (chatService.settingsService?.isBlocked(caller.id) == true) {
        return;
      }

      if (_phase != CallPhase.idle) {
        if (_activeCallId == callId) return;
        await chatService.sendCallSignal(caller.id, {
          'type': 'busy',
          'call_id': callId,
          'conversation_id': payload['conversation_id']?.toString(),
        });
        return;
      }

      _activeCallId = callId;
      _activePeer = caller;
      _activeConvId = payload['conversation_id']?.toString();
      _isVideo = payload['is_video'] == true;
      _isOutgoing = false;
      _micMuted = false;
      _speakerOn = _isVideo;
      _cameraEnabled = _isVideo;
      _durationSeconds = 0;
      _pendingOffer = payload;
      _phase = CallPhase.incomingRinging;
      notifyListeners();
      _startFastCallSignalPoll();

      unawaited(
        notificationService.showIncomingCallNotification(
          callId: callId,
          callerName: caller.displayName,
          isVideo: _isVideo,
        ),
      );
      onIncomingCallUi?.call(caller, _isVideo, callId);
      return;
    }

    if (callId != _activeCallId) return;

    switch (type) {
      case 'answer':
        if (_pc != null) {
          await _pc!.setRemoteDescription(
            RTCSessionDescription(
              payload['sdp']?.toString(),
              payload['sdp_type']?.toString() ?? 'answer',
            ),
          );
          final bundled = payload['candidates'];
          if (bundled is List) {
            for (final c in bundled) {
              if (c is Map) {
                _queuedIceByCall
                    .putIfAbsent(callId, () => [])
                    .add(Map<String, dynamic>.from(c));
              }
            }
          }
          await _flushQueuedIce(callId);
          _markConnected();
          if (_activePeer != null && _localIceCandidates.isNotEmpty) {
            unawaited(
              chatService.sendCallSignal(_activePeer!.id, {
                'type': 'ice_batch',
                'call_id': callId,
                'conversation_id': _activeConvId,
                'candidates': List<Map<String, dynamic>>.from(_localIceCandidates),
              }),
            );
          }
        }
      case 'reject':
      case 'busy':
        await _cleanupCall(CallStatus.declined);
      case 'hangup':
        await _cleanupCall(
          _durationSeconds > 0 ? CallStatus.ended : CallStatus.missed,
        );
    }
  }

  Future<void> _addRemoteCandidate(Map<String, dynamic> candMap) async {
    final candStr = candMap['candidate']?.toString();
    if (candStr == null || candStr.isEmpty || _pc == null) return;
    final idx = (candMap['sdpMLineIndex'] as num?)?.toInt() ??
        int.tryParse(candMap['sdpMLineIndex']?.toString() ?? '') ??
        0;
    try {
      await _pc!.addCandidate(
        RTCIceCandidate(candStr, candMap['sdpMid']?.toString(), idx),
      );
    } catch (_) {}
  }

  Future<void> _setupPeerConnection({
    required bool isVideo,
    required String peerId,
  }) async {
    await _ensureRenderers();
    try {
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': isVideo ? {'facingMode': 'user'} : false,
      });
    } catch (_) {
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': isVideo,
      });
    }
    localRenderer.srcObject = _localStream;

    try {
      await Helper.setSpeakerphoneOn(_speakerOn);
    } catch (_) {}

    _pc = await createPeerConnection(_iceConfig);
    for (final track in _localStream!.getTracks()) {
      await _pc!.addTrack(track, _localStream!);
    }

    _pc!.onTrack = (event) {
      if (event.track.kind == 'audio') {
        event.track.enabled = true;
      }
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
        notifyListeners();
      }
    };

    _pc!.onAddStream = (stream) {
      remoteRenderer.srcObject = stream;
      notifyListeners();
    };

    _pc!.onIceCandidate = (candidate) {
      if (candidate.candidate != null && _activeCallId != null) {
        final candMap = <String, dynamic>{
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        };
        _localIceCandidates.add(candMap);
        unawaited(
          chatService.sendCallSignal(peerId, {
            'type': 'ice',
            'call_id': _activeCallId,
            'candidate': candMap,
          }),
        );
      }
    };

    _pc!.onConnectionState = (state) {
      if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
        _markConnected();
      } else if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
        unawaited(endCall());
      }
    };
  }

  Future<void> _flushQueuedIce(String callId) async {
    final queue = _queuedIceByCall.remove(callId);
    if (_pc == null || queue == null) return;
    for (final cand in queue) {
      await _addRemoteCandidate(cand);
    }
  }

  void _markConnected() {
    if (_phase == CallPhase.connected) return;
    _ringTimeoutTimer?.cancel();
    _phase = CallPhase.connected;
    _localStream?.getAudioTracks().forEach((t) => t.enabled = !_micMuted);
    if (_isVideo) {
      _localStream?.getVideoTracks().forEach((t) => t.enabled = _cameraEnabled);
    }
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _durationSeconds++;
      notifyListeners();
    });
    notifyListeners();
  }

  void toggleMic() {
    _micMuted = !_micMuted;
    _localStream?.getAudioTracks().forEach((t) => t.enabled = !_micMuted);
    notifyListeners();
  }

  Future<void> toggleSpeaker() async {
    _speakerOn = !_speakerOn;
    try {
      await Helper.setSpeakerphoneOn(_speakerOn);
    } catch (_) {}
    notifyListeners();
  }

  void toggleCamera() {
    if (!_isVideo) return;
    _cameraEnabled = !_cameraEnabled;
    _localStream?.getVideoTracks().forEach((t) => t.enabled = _cameraEnabled);
    notifyListeners();
  }

  Future<void> switchCamera() async {
    if (!_isVideo || _localStream == null) return;
    final videoTracks = _localStream!.getVideoTracks();
    if (videoTracks.isNotEmpty) {
      try {
        await Helper.switchCamera(videoTracks.first);
      } catch (_) {}
    }
  }

  Future<bool> _requestMediaPermissions({required bool isVideo}) async {
    try {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) return false;
      if (isVideo) {
        final cam = await Permission.camera.request();
        if (!cam.isGranted) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _cleanupCall(CallStatus finalStatus) async {
    _stopFastCallSignalPoll();
    _ringTimeoutTimer?.cancel();
    _durationTimer?.cancel();
    final cleanupCallId = _activeCallId;
    if (cleanupCallId != null) {
      _queuedIceByCall.remove(cleanupCallId);
      unawaited(notificationService.cancelNotificationForCall(cleanupCallId));
    }

    if (_activePeer != null && cleanupCallId != null) {
      await _saveRecord(
        CallRecord(
          id: cleanupCallId,
          conversationId: _activeConvId,
          peerId: _activePeer!.id,
          peerName: _activePeer!.displayName,
          peerHandle: _activePeer!.handle,
          peerAvatarColor: _activePeer!.avatarColor,
          isVideo: _isVideo,
          isOutgoing: _isOutgoing,
          status: finalStatus,
          startedAt: DateTime.now()
              .subtract(Duration(seconds: _durationSeconds)),
          durationSeconds: _durationSeconds,
        ),
      );
    }

    try {
      _localStream?.getTracks().forEach((t) => t.stop());
      await _localStream?.dispose();
    } catch (_) {}
    try {
      await _pc?.close();
      await _pc?.dispose();
    } catch (_) {}

    if (_renderersReady) {
      localRenderer.srcObject = null;
      remoteRenderer.srcObject = null;
    }

    _localStream = null;
    _pc = null;
    _pendingOffer = null;
    _localIceCandidates.clear();
    _activePeer = null;
    _activeCallId = null;
    _activeConvId = null;
    _durationSeconds = 0;
    _phase = CallPhase.idle;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopFastCallSignalPoll();
    _ringTimeoutTimer?.cancel();
    _durationTimer?.cancel();
    if (_renderersReady) {
      localRenderer.dispose();
      remoteRenderer.dispose();
    }
    super.dispose();
  }
}
