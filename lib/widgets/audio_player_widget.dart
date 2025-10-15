import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:async';
import '../utils/constants.dart';
import '../services/voice_conversation_service.dart';

class AudioPlayerWidget extends StatefulWidget {
  final String messageId;
  final String audioUrl;
  final int duration;
  final bool isMe;
  final bool isDark;
  final bool isListened;

  const AudioPlayerWidget({
    super.key,
    required this.messageId,
    required this.audioUrl,
    required this.duration,
    required this.isMe,
    required this.isDark,
    this.isListened = false,
  });

  @override
  State<AudioPlayerWidget> createState() => _AudioPlayerWidgetState();
}

class _AudioPlayerWidgetState extends State<AudioPlayerWidget> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final _voiceService = VoiceConversationService();
  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _stateSubscription;
  bool _hasMarkedAsListened = false;

  @override
  void initState() {
    super.initState();
    _totalDuration = Duration(seconds: widget.duration);
    _initPlayer();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _stateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _initPlayer() {
    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _currentPosition = position;
        });

        // Marquer comme écouté après 1 seconde de lecture
        if (!_hasMarkedAsListened &&
            !widget.isListened &&
            position.inSeconds >= 1) {
          _hasMarkedAsListened = true;
          _voiceService.markAsListened(widget.messageId);
        }
      }
    });

    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {
          _totalDuration = duration;
        });
      }
    });

    _stateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
        });

        // Réinitialiser quand terminé
        if (state == PlayerState.completed) {
          setState(() {
            _currentPosition = Duration.zero;
            _isPlaying = false;
          });
        }
      }
    });
  }

  Future<void> _togglePlayPause() async {
    try {
      if (_isPlaying) {
        await _audioPlayer.pause();
      } else {
        if (_currentPosition.inSeconds >= _totalDuration.inSeconds) {
          await _audioPlayer.seek(Duration.zero);
        }
        await _audioPlayer.play(UrlSource(widget.audioUrl));
      }
    } catch (e) {
      print('Erreur lecture audio: $e');
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalDuration.inSeconds > 0
        ? _currentPosition.inSeconds / _totalDuration.inSeconds
        : 0.0;

    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: widget.isMe
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  BrandColors.bluePrimary,
                  BrandColors.blueRoyal,
                ],
              )
            : null,
        color: widget.isMe
            ? null
            : (widget.isListened
                ? (widget.isDark
                    ? DarkColors.surfaceLight.withOpacity(0.7)
                    : AppColors.slate100)
                : (widget.isDark ? DarkColors.surfaceLight : Colors.white)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(widget.isMe ? 22 : 6),
          bottomRight: Radius.circular(widget.isMe ? 6 : 22),
        ),
        border: !widget.isMe
            ? Border.all(
                color: widget.isListened
                    ? (widget.isDark
                        ? Colors.white.withOpacity(0.05)
                        : AppColors.slate200)
                    : (widget.isDark
                        ? BrandColors.blueElectric.withOpacity(0.3)
                        : BrandColors.blueElectric.withOpacity(0.2)),
                width: widget.isListened ? 1 : 2,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: widget.isMe
                ? BrandColors.bluePrimary.withOpacity(0.4)
                : (widget.isListened
                    ? (widget.isDark
                        ? Colors.black.withOpacity(0.2)
                        : AppColors.slate900.withOpacity(0.06))
                    : (widget.isDark
                        ? BrandColors.blueElectric.withOpacity(0.2)
                        : BrandColors.blueElectric.withOpacity(0.15))),
            blurRadius: widget.isMe ? 12 : (widget.isListened ? 6 : 10),
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Bouton Play/Pause avec animation
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: GestureDetector(
              onTap: _togglePlayPause,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: _isPlaying
                      ? (widget.isMe
                          ? LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.3),
                                Colors.white.withOpacity(0.2),
                              ],
                            )
                          : const LinearGradient(
                              colors: [
                                BrandColors.blueElectric,
                                BrandColors.blueRoyal,
                              ],
                            ))
                      : null,
                  color: !_isPlaying
                      ? (widget.isMe
                          ? Colors.white.withOpacity(0.2)
                          : BrandColors.blueElectric.withOpacity(0.15))
                      : null,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.isMe
                        ? Colors.white.withOpacity(0.5)
                        : BrandColors.blueElectric.withOpacity(0.5),
                    width: 2,
                  ),
                  boxShadow: _isPlaying
                      ? [
                          BoxShadow(
                            color: (widget.isMe
                                    ? Colors.white
                                    : BrandColors.blueElectric)
                                .withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Icon(
                  _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: _isPlaying
                      ? Colors.white
                      : (widget.isMe ? Colors.white : BrandColors.blueElectric),
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Barre de progression et durée
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Barre de progression animée (style WhatsApp)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: _isPlaying ? 6 : 5,
                  decoration: BoxDecoration(
                    color: widget.isMe
                        ? Colors.white.withOpacity(0.25)
                        : (widget.isDark
                            ? Colors.white.withOpacity(0.12)
                            : AppColors.slate200),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Stack(
                    children: [
                      // Fond toujours visible (comme WhatsApp)
                      Container(
                        decoration: BoxDecoration(
                          color: widget.isMe
                              ? Colors.white.withOpacity(0.15)
                              : (widget.isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : AppColors.slate100),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      // Progression animée par-dessus
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 100),
                          decoration: BoxDecoration(
                            gradient: widget.isMe
                                ? LinearGradient(
                                    colors: [
                                      Colors.white,
                                      Colors.white.withOpacity(0.9),
                                    ],
                                  )
                                : const LinearGradient(
                                    colors: [
                                      BrandColors.blueElectric,
                                      BrandColors.blueRoyal,
                                    ],
                                  ),
                            borderRadius: BorderRadius.circular(3),
                            boxShadow: _isPlaying
                                ? [
                                    BoxShadow(
                                      color: (widget.isMe
                                              ? Colors.white
                                              : BrandColors.blueElectric)
                                          .withOpacity(0.6),
                                      blurRadius: 6,
                                    ),
                                  ]
                                : [],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Temps avec icône
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.graphic_eq_rounded,
                          size: 14,
                          color: widget.isMe
                              ? Colors.white.withOpacity(0.7)
                              : BrandColors.blueElectric.withOpacity(0.7),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatDuration(_currentPosition),
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: widget.isMe
                                ? Colors.white
                                : (widget.isDark
                                    ? Colors.white
                                    : AppColors.slate800),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      _formatDuration(_totalDuration),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: widget.isMe
                            ? Colors.white.withOpacity(0.8)
                            : (widget.isDark
                                ? Colors.white70
                                : AppColors.slate600),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
