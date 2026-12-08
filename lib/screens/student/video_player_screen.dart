// lib/screens/student/video_player_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../config/app_config.dart';

class VideoPlayerScreen extends StatefulWidget {
  final CourseContent video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  // ── Controllers ──────────────────────────────────────────────────────────
  VideoPlayerController? _videoController;
  YoutubePlayerController? _youtubeController;
  Timer? _progressTimer;
  Timer? _uiTimer;

  // ── State ─────────────────────────────────────────────────────────────────
  bool _isYoutube   = false;
  bool _completed   = false;
  bool _initError   = false;
  bool _showControls = true;
  String _errorMsg  = '';

  // Max position the student has ACTUALLY watched (no skipping beyond this)
  int _maxWatchedSecs = 0;
  int _currentSecs    = 0;
  int _durationSecs   = 0;

  // For YouTube we poll position
  int _ytPosition  = 0;
  int _ytDuration  = 0;

  @override
  void initState() {
    super.initState();
    _maxWatchedSecs = widget.video.watchedSecs; // resume from saved position
    _initPlayer();
  }

  // ── Init ──────────────────────────────────────────────────────────────────
  void _initPlayer() async {
    final url = widget.video.url ?? '';
    if (url.isEmpty) {
      setState(() { _initError = true; _errorMsg = 'No video URL found for this content.'; });
      return;
    }

    final videoId = YoutubePlayerController.convertUrlToId(url);

    if (videoId != null) {
      _isYoutube = true;
      _youtubeController = YoutubePlayerController.fromVideoId(
        videoId: videoId,
        params: const YoutubePlayerParams(
          showControls: false,        // hide native controls — we draw our own
          showFullscreenButton: false,
        ),
      );
      // Restore resume position
      final resumeSecs = widget.video.watchedSecs;
      if (resumeSecs > 5) {
        Future.delayed(const Duration(seconds: 2), () {
          _youtubeController?.seekTo(seconds: resumeSecs.toDouble());
        });
      }
      setState(() {});
      _startYoutubeTracking();
    } else {
      try {
        _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
        await _videoController!.initialize();
      } catch (e) {
        if (mounted) setState(() { _initError = true; _errorMsg = 'Could not load video.\nError: $e'; });
        return;
      }

      _durationSecs = _videoController!.value.duration.inSeconds;

      // Restore resume position
      final resumeSecs = widget.video.watchedSecs;
      if (resumeSecs > 0 && resumeSecs < _durationSecs) {
        await _videoController!.seekTo(Duration(seconds: resumeSecs));
        _currentSecs = resumeSecs;
      }

      _videoController!.addListener(_videoListener);
      await _videoController!.play();
      setState(() {});
      _startVideoTracking();
      _startUiTimer();
    }
  }

  // ── Video listener — blocks forward seeking ────────────────────────────
  void _videoListener() {
    if (_videoController == null) return;
    final pos = _videoController!.value.position.inSeconds;

    // Block forward seek: if student tries to jump ahead of max watched
    if (pos > _maxWatchedSecs + 2) {
      _videoController!.seekTo(Duration(seconds: _maxWatchedSecs));
      _showSeekBlockedSnack();
      return;
    }

    setState(() {
      _currentSecs  = pos;
      _durationSecs = _videoController!.value.duration.inSeconds;
    });

    // Advance max watched only while playing forward
    if (_videoController!.value.isPlaying && pos > _maxWatchedSecs) {
      _maxWatchedSecs = pos;
    }
  }

  void _showSeekBlockedSnack() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('⛔ You cannot skip ahead. Watch the full video.'),
      backgroundColor: Colors.red,
      duration: Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ── Auto-hide controls UI timer ────────────────────────────────────────
  void _startUiTimer() {
    _uiTimer?.cancel();
    _uiTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showControls = false);
    });
  }

  void _onTapVideo() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _startUiTimer();
  }

  // ── Progress tracking (network video) ─────────────────────────────────
  void _startVideoTracking() {
    _progressTimer = Timer.periodic(const Duration(seconds: 8), (timer) async {
      if (_videoController == null) return;
      try {
        final pos = _videoController!.value.position.inSeconds;
        final dur = _videoController!.value.duration.inSeconds;
        await ApiService.updateVideoProgress(widget.video.id, watchedSecs: _maxWatchedSecs);
        if (!_completed && dur > 0 && pos >= dur - 2) {
          await _markCompleted(dur);
        }
      } catch (_) {}
    });
  }

  // ── Progress tracking (YouTube) ────────────────────────────────────────
  void _startYoutubeTracking() {
    _progressTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (_youtubeController == null) return;
      try {
        final pos = (await _youtubeController!.currentTime).toInt();
        final dur = (await _youtubeController!.duration).toInt();

        // Block YouTube forward seek
        if (pos > _maxWatchedSecs + 3) {
          _youtubeController!.seekTo(seconds: _maxWatchedSecs.toDouble());
          _showSeekBlockedSnack();
        } else {
          if (pos > _maxWatchedSecs) _maxWatchedSecs = pos;
        }

        if (mounted) setState(() { _ytPosition = pos; _ytDuration = dur; });

        await ApiService.updateVideoProgress(widget.video.id, watchedSecs: _maxWatchedSecs);

        if (!_completed && dur > 0 && pos >= dur - 3) {
          await _markCompleted(dur);
        }
      } catch (_) {}
    });
  }

  Future<void> _markCompleted(int durationSecs) async {
    _completed = true;
    await ApiService.updateVideoProgress(
        widget.video.id, watchedSecs: durationSecs, isCompleted: true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('🎉 Video completed! Great job!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  // ── Seek bar drag — only allow seeking up to _maxWatchedSecs ──────────
  void _onSeekDrag(double value) {
    final target = (value * _durationSecs).toInt();
    if (target > _maxWatchedSecs) {
      _showSeekBlockedSnack();
      return;
    }
    _videoController?.seekTo(Duration(seconds: target));
    setState(() => _currentSecs = target);
  }

  String _fmt(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _uiTimer?.cancel();
    _videoController?.removeListener(_videoListener);
    _videoController?.dispose();
    _youtubeController?.close();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  // ── BUILD ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final teacherName = widget.video.teacherName;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.video.title, style: const TextStyle(fontSize: 15)),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: _initError
                ? _buildError()
                : _isYoutube
                    ? _buildYoutube()
                    : _buildNetworkPlayer(),
          ),
          // ── Completed banner ──────────────────────────────────────────
          if (_completed)
            Container(
              width: double.infinity,
              color: Colors.green.shade700,
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Video Completed ✅',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ]),
            ),
          // ── Teacher info ──────────────────────────────────────────────
          if (teacherName != null && teacherName.isNotEmpty)
            Container(
              color: const Color(0xFF1A1A2E),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const Icon(Icons.person_outline, color: Color(0xFF6C63FF), size: 18),
                const SizedBox(width: 8),
                const Text('Published by: ', style: TextStyle(color: Colors.white54, fontSize: 13)),
                Text(teacherName,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
        ]),
      ),
    );
  }

  // ── Network video player with custom locked controls ──────────────────
  Widget _buildNetworkPlayer() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    final isPlaying = _videoController!.value.isPlaying;
    final progress  = _durationSecs > 0 ? _currentSecs / _durationSecs : 0.0;
    final maxProgress = _durationSecs > 0 ? _maxWatchedSecs / _durationSecs : 0.0;

    return GestureDetector(
      onTap: _onTapVideo,
      child: Stack(fit: StackFit.expand, children: [
        // Video
        Center(
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
        ),
        // Controls overlay
        AnimatedOpacity(
          opacity: _showControls ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 300),
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x88000000), Colors.transparent, Color(0xCC000000)],
                stops: [0.0, 0.4, 1.0],
              ),
            ),
            child: Column(children: [
              // Lock notice at top
              const Padding(
                padding: EdgeInsets.all(12),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.lock, color: Colors.orangeAccent, size: 14),
                  SizedBox(width: 6),
                  Text('Watch full video to unlock next',
                      style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
                ]),
              ),
              const Spacer(),
              // Play/Pause center button
              Center(
                child: GestureDetector(
                  onTap: () {
                    isPlaying ? _videoController!.pause() : _videoController!.play();
                    _startUiTimer();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white, size: 36),
                  ),
                ),
              ),
              const Spacer(),
              // Seek bar + time
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: Column(children: [
                  // Time labels
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(_fmt(_currentSecs),
                        style: const TextStyle(color: Colors.white, fontSize: 12)),
                    Text(_fmt(_durationSecs),
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                  const SizedBox(height: 4),
                  // Custom seek bar — grey full, blue = watched, thumb locked to maxWatched
                  SizedBox(
                    height: 20,
                    child: Stack(alignment: Alignment.centerLeft, children: [
                      // Full track
                      Container(height: 4, decoration: BoxDecoration(
                          color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                      // Max watched (how far student can seek)
                      FractionallySizedBox(
                        widthFactor: maxProgress.clamp(0.0, 1.0),
                        child: Container(height: 4, decoration: BoxDecoration(
                            color: Colors.white38, borderRadius: BorderRadius.circular(2))),
                      ),
                      // Actual current position
                      FractionallySizedBox(
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(height: 4, decoration: BoxDecoration(
                            color: const Color(AppColors.accent),
                            borderRadius: BorderRadius.circular(2))),
                      ),
                      // Draggable slider (clamped to maxWatched)
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 0,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                          activeTrackColor: Colors.transparent,
                          inactiveTrackColor: Colors.transparent,
                          thumbColor: Colors.white,
                          overlayColor: Colors.white24,
                        ),
                        child: Slider(
                          value: progress.clamp(0.0, 1.0),
                          onChanged: _onSeekDrag,
                        ),
                      ),
                    ]),
                  ),
                  // Warning label
                  const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.info_outline, color: Colors.white38, size: 11),
                    SizedBox(width: 4),
                    Text('Forward skip is disabled',
                        style: TextStyle(color: Colors.white38, fontSize: 10)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  // ── YouTube player with overlay to block seeking ──────────────────────
  Widget _buildYoutube() {
    if (_youtubeController == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    final ytProgress    = _ytDuration > 0 ? _ytPosition / _ytDuration : 0.0;
    final ytMaxProgress = _ytDuration > 0 ? _maxWatchedSecs / _ytDuration : 0.0;

    return Stack(fit: StackFit.expand, children: [
      YoutubePlayer(controller: _youtubeController!),
      // Transparent overlay to intercept touch and block native seek
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {}, // absorbs tap so native seek bar can't be touched
          child: Column(children: [
            // Lock notice
            Container(
              color: Colors.black54,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.lock, color: Colors.orangeAccent, size: 14),
                SizedBox(width: 6),
                Text('Watch full video to unlock next',
                    style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
              ]),
            ),
            const Spacer(),
            // Custom progress bar at bottom
            Container(
              color: Colors.black54,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(_fmt(_ytPosition),
                      style: const TextStyle(color: Colors.white, fontSize: 12)),
                  Text(_fmt(_ytDuration),
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
                const SizedBox(height: 4),
                SizedBox(
                  height: 8,
                  child: Stack(alignment: Alignment.centerLeft, children: [
                    Container(height: 4, decoration: BoxDecoration(
                        color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    FractionallySizedBox(
                      widthFactor: ytMaxProgress.clamp(0.0, 1.0),
                      child: Container(height: 4, decoration: BoxDecoration(
                          color: Colors.white38, borderRadius: BorderRadius.circular(2))),
                    ),
                    FractionallySizedBox(
                      widthFactor: ytProgress.clamp(0.0, 1.0),
                      child: Container(height: 4, decoration: BoxDecoration(
                          color: const Color(AppColors.accent),
                          borderRadius: BorderRadius.circular(2))),
                    ),
                  ]),
                ),
                const SizedBox(height: 4),
                const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.info_outline, color: Colors.white38, size: 11),
                  SizedBox(width: 4),
                  Text('Forward skip is disabled',
                      style: TextStyle(color: Colors.white38, fontSize: 10)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _buildError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline, color: Colors.redAccent, size: 52),
        const SizedBox(height: 16),
        const Text('Video Failed to Load',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(_errorMsg,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          onPressed: () {
            setState(() { _initError = false; _errorMsg = ''; });
            _initPlayer();
          },
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ]),
    ),
  );
}
