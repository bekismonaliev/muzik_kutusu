import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import '../models.dart';
import '../theme.dart';

class VideoScreen extends StatefulWidget {
  final Track track;
  const VideoScreen({super.key, required this.track});
  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late final VideoPlayerController _c;
  bool _ready = false;
  bool _failed = false;
  bool _full = false;
  bool _showControls = true;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.file(File(widget.track.path));
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
    _c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _c.dispose();
    super.dispose();
  }

  Future<void> _setFull(bool v) async {
    setState(() {
      _full = v;
      _showControls = true;
    });
    if (v) {
      await SystemChrome.setPreferredOrientations(
          [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _setSpeed(double s) {
    setState(() => _speed = s);
    _c.setPlaybackSpeed(s);
  }

  Widget _speedMenu() => PopupMenuButton<double>(
        initialValue: _speed,
        tooltip: 'Oynatma hızı',
        onSelected: _setSpeed,
        itemBuilder: (_) => [
          for (final s in [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]) PopupMenuItem(value: s, child: Text('${s}x')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text('${_speed}x', style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );

  Widget _controls({required bool light}) {
    final color = light ? Colors.white : null;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          color: color,
          iconSize: 36,
          icon: const Icon(Icons.replay_10_rounded),
          onPressed: () => _c.seekTo(_c.value.position - const Duration(seconds: 10)),
        ),
        Container(
          decoration: const BoxDecoration(shape: BoxShape.circle, color: kPrimary),
          child: IconButton(
            color: Colors.white,
            iconSize: 42,
            icon: Icon(_c.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
            onPressed: () => _c.value.isPlaying ? _c.pause() : _c.play(),
          ),
        ),
        IconButton(
          color: color,
          iconSize: 36,
          icon: const Icon(Icons.forward_10_rounded),
          onPressed: () => _c.seekTo(_c.value.position + const Duration(seconds: 10)),
        ),
      ],
    );
  }

  Widget _fullscreenBody() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _showControls = !_showControls),
        child: Stack(
          children: [
            Center(child: AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c))),
            if (_showControls) ...[
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Row(
                  children: [
                    IconButton(
                      color: Colors.white,
                      icon: const Icon(Icons.fullscreen_exit_rounded),
                      onPressed: () => _setFull(false),
                    ),
                    Expanded(
                      child: Text(widget.track.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                    ),
                    Theme(data: ThemeData.dark(), child: _speedMenu()),
                  ],
                ),
              ),
              Positioned(left: 0, right: 0, bottom: 12, child: _controls(light: true)),
              Positioned(
                left: 24,
                right: 24,
                bottom: 0,
                child: VideoProgressIndicator(_c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: kAccent)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_ready && _full) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _setFull(false);
        },
        child: _fullscreenBody(),
      );
    }
    return GradientBg(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.track.title, style: const TextStyle(fontSize: 18), overflow: TextOverflow.ellipsis),
          actions: [
            if (_ready) _speedMenu(),
            if (_ready)
              IconButton(
                tooltip: 'Tam ekran',
                icon: const Icon(Icons.fullscreen_rounded),
                onPressed: () => _setFull(true),
              ),
          ],
        ),
        body: _failed
            ? const Center(child: Text('Video açılamadı'))
            : !_ready
                ? const Center(child: CircularProgressIndicator())
                : SafeArea(
                    child: Column(
                      children: [
                        const Spacer(),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c)),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: VideoProgressIndicator(_c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: kAccent)),
                        ),
                        const SizedBox(height: 8),
                        _controls(light: false),
                        const Spacer(),
                      ],
                    ),
                  ),
      ),
    );
  }
}
