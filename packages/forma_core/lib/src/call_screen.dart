import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';

import 'api_client.dart';
import 'theme.dart';

/// مكالمة صوت وفيديو بين المدرب والمتدرب عبر LiveKit.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.api, required this.traineeId, required this.peerName});
  final FormaApi? api;
  final String traineeId;
  final String peerName;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  Room? _room;
  String? _error;
  bool _mic = true, _cam = true;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    final api = widget.api;
    if (api == null || !api.isLoggedIn) {
      setState(() => _error = 'المكالمات تحتاج ربط السيرفر وLiveKit. التطبيق الحين في الوضع التجريبي.');
      return;
    }
    try {
      final t = await api.callToken(widget.traineeId);
      final room = Room();
      room.addListener(_onChange);
      await room.connect(t.url, t.token);
      await room.localParticipant?.setMicrophoneEnabled(true);
      await room.localParticipant?.setCameraEnabled(true);
      setState(() => _room = room);
    } catch (e) {
      setState(() => _error = 'تعذّر بدء المكالمة: $e');
    }
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    final r = _room;
    if (r != null) {
      r.removeListener(_onChange);
      r.disconnect();
      r.dispose();
    }
    super.dispose();
  }

  VideoTrack? _remoteVideo() {
    final r = _room;
    if (r == null) return null;
    for (final p in r.remoteParticipants.values) {
      for (final pub in p.videoTrackPublications) {
        final t = pub.track;
        if (t != null) return t;
      }
    }
    return null;
  }

  VideoTrack? _localVideo() {
    final pubs = _room?.localParticipant?.videoTrackPublications ?? const [];
    for (final pub in pubs) {
      final t = pub.track;
      if (t != null) return t;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final remote = _remoteVideo();
    final local = _localVideo();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text('مكالمة مع ${widget.peerName}')),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: FormaColors.textSecondary)),
              ),
            )
          : Stack(children: [
              Positioned.fill(
                child: remote != null
                    ? VideoTrackRenderer(remote)
                    : const Center(
                        child: Text('بانتظار الطرف الثاني...', style: TextStyle(color: FormaColors.textSecondary))),
              ),
              if (local != null)
                Positioned(
                  top: 16,
                  left: 16,
                  width: 110,
                  height: 160,
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: VideoTrackRenderer(local)),
                ),
              Positioned(
                bottom: 32,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _RoundBtn(
                    icon: _mic ? Icons.mic : Icons.mic_off,
                    onTap: () async {
                      _mic = !_mic;
                      await _room?.localParticipant?.setMicrophoneEnabled(_mic);
                      setState(() {});
                    },
                  ),
                  _RoundBtn(icon: Icons.call_end, color: FormaColors.danger, onTap: () => Navigator.pop(context)),
                  _RoundBtn(
                    icon: _cam ? Icons.videocam : Icons.videocam_off,
                    onTap: () async {
                      _cam = !_cam;
                      await _room?.localParticipant?.setCameraEnabled(_cam);
                      setState(() {});
                    },
                  ),
                ]),
              ),
            ]),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap, this.color = FormaColors.cardRaised});
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => RawMaterialButton(
        onPressed: onTap,
        fillColor: color,
        shape: const CircleBorder(),
        padding: const EdgeInsets.all(18),
        child: Icon(icon, color: Colors.white),
      );
}
