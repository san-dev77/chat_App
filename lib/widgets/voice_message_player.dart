import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../utils/constants.dart';

class VoiceMessagePlayer extends StatefulWidget {
  final String text;
  final int duration;
  final bool isMe;
  final bool isDark;

  const VoiceMessagePlayer({
    super.key,
    required this.text,
    required this.duration,
    required this.isMe,
    required this.isDark,
  });

  @override
  State<VoiceMessagePlayer> createState() => _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<VoiceMessagePlayer> {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isPlaying = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  Future<void> _initTts() async {
    await _flutterTts.setLanguage('fr-FR');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    _flutterTts.setCompletionHandler(() {
      if (mounted) {
        setState(() {
          _isPlaying = false;
        });
      }
    });

    setState(() {
      _isInitialized = true;
    });
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    if (!_isInitialized) return;

    if (_isPlaying) {
      await _flutterTts.stop();
      setState(() {
        _isPlaying = false;
      });
    } else {
      setState(() {
        _isPlaying = true;
      });
      await _flutterTts.speak(widget.text);
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(1, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: widget.isMe
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: widget.isDark
                    ? [
                        AppColors.slate600,
                        AppColors.slate700,
                      ]
                    : [
                        AppColors.slate900,
                        AppColors.slate800,
                      ],
              )
            : null,
        color: widget.isMe
            ? null
            : (widget.isDark ? AppColors.slate800 : Colors.white),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(widget.isMe ? 20 : 4),
          bottomRight: Radius.circular(widget.isMe ? 4 : 20),
        ),
        border: widget.isMe
            ? (widget.isDark
                ? Border.all(
                    color: AppColors.slate500.withOpacity(0.4), width: 1.5)
                : null)
            : Border.all(
                color: widget.isDark ? AppColors.slate700 : AppColors.slate200,
                width: 1.5),
        boxShadow: [
          BoxShadow(
            color: widget.isMe
                ? (widget.isDark
                    ? Colors.black.withOpacity(0.3)
                    : AppColors.slate900.withOpacity(0.2))
                : Colors.black.withOpacity(widget.isDark ? 0.15 : 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Bouton play/pause
          GestureDetector(
            onTap: _togglePlayPause,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _isPlaying
                      ? [Colors.green.shade400, Colors.green.shade600]
                      : widget.isMe
                          ? [
                              Colors.white.withOpacity(0.9),
                              Colors.white.withOpacity(0.7)
                            ]
                          : [AppColors.slate700, AppColors.slate600],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _isPlaying
                        ? Colors.green.withOpacity(0.3)
                        : Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: widget.isMe && !_isPlaying
                    ? AppColors.slate900
                    : Colors.white,
                size: 24,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Visualisation d'onde
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barre de progression animée
                Row(
                  children: List.generate(
                    20,
                    (index) {
                      final height =
                          _isPlaying ? (10 + (index % 3) * 5).toDouble() : 8.0;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 200 + index * 50),
                          height: height,
                          margin: const EdgeInsets.symmetric(horizontal: 1),
                          decoration: BoxDecoration(
                            color: (widget.isMe
                                    ? Colors.white
                                    : AppColors.slate600)
                                .withOpacity(_isPlaying ? 0.8 : 0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Durée
                Text(
                  _formatDuration(widget.duration),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: widget.isMe
                        ? Colors.white.withOpacity(0.9)
                        : ThemeColors.textSecondary(widget.isDark),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Icône vocal
          Icon(
            Icons.mic,
            color: widget.isMe
                ? Colors.white.withOpacity(0.7)
                : ThemeColors.textSecondary(widget.isDark),
            size: 20,
          ),
        ],
      ),
    );
  }
}
