import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import 'dart:async';

class VoiceMessageRecorder extends StatefulWidget {
  final Function(String text, int duration) onVoiceMessageRecorded;

  const VoiceMessageRecorder({
    super.key,
    required this.onVoiceMessageRecorded,
  });

  @override
  State<VoiceMessageRecorder> createState() => _VoiceMessageRecorderState();
}

class _VoiceMessageRecorderState extends State<VoiceMessageRecorder> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _transcribedText = '';
  Timer? _timer;
  int _recordingDuration = 0;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) {
      await _speech.initialize(
        onError: (error) => print('Erreur speech: $error'),
        onStatus: (status) => print('Status: $status'),
      );
    }
  }

  void _startRecording() async {
    if (!_speech.isAvailable) {
      await _initSpeech();
    }

    if (_speech.isAvailable && !_isListening) {
      setState(() {
        _isListening = true;
        _transcribedText = '';
        _recordingDuration = 0;
      });

      // Démarrer le timer
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _recordingDuration++;
        });
      });

      await _speech.listen(
        onResult: (result) {
          setState(() {
            _transcribedText = result.recognizedWords;
          });
        },
        localeId: 'fr_FR',
      );
    }
  }

  void _stopRecording() async {
    if (_isListening) {
      await _speech.stop();
      _timer?.cancel();

      setState(() {
        _isListening = false;
      });

      if (_transcribedText.isNotEmpty) {
        widget.onVoiceMessageRecorded(_transcribedText, _recordingDuration);
        Navigator.pop(context);
      }
    }
  }

  void _cancelRecording() async {
    if (_isListening) {
      await _speech.stop();
      _timer?.cancel();
      setState(() {
        _isListening = false;
        _transcribedText = '';
        _recordingDuration = 0;
      });
    }
    Navigator.pop(context);
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? DarkColors.surface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: ThemeColors.border(isDark),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Titre
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BrandColors.blueRoyal, BrandColors.blueElectric],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Message vocal',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: ThemeColors.textPrimary(isDark),
                      ),
                    ),
                    Text(
                      _isListening
                          ? 'Parlez maintenant...'
                          : 'Appuyez pour enregistrer',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: ThemeColors.textSecondary(isDark),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Zone d'enregistrement
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isListening
                    ? [
                        Colors.red.shade50,
                        Colors.red.shade100,
                      ]
                    : isDark
                        ? [
                            DarkColors.surfaceLight.withOpacity(0.5),
                            DarkColors.background.withOpacity(0.5),
                          ]
                        : [
                            AppColors.slate50,
                            AppColors.slate100.withOpacity(0.5),
                          ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isListening
                    ? Colors.red.shade300
                    : ThemeColors.border(isDark),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                // Indicateur visuel
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: _isListening ? 100 : 80,
                  height: _isListening ? 100 : 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isListening
                          ? [Colors.red.shade400, Colors.red.shade600]
                          : [BrandColors.blueElectric, BrandColors.blueRoyal],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      if (_isListening)
                        BoxShadow(
                          color: Colors.red.withOpacity(0.4),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: Colors.white,
                    size: _isListening ? 48 : 40,
                  ),
                ),
                const SizedBox(height: 20),

                // Timer
                Text(
                  _formatDuration(_recordingDuration),
                  style: GoogleFonts.inter(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: _isListening
                        ? Colors.red.shade700
                        : ThemeColors.textPrimary(isDark),
                  ),
                ),

                const SizedBox(height: 20),

                // Texte transcrit
                if (_transcribedText.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? DarkColors.surface.withOpacity(0.5)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ThemeColors.border(isDark),
                      ),
                    ),
                    child: Text(
                      _transcribedText,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: ThemeColors.textPrimary(isDark),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Boutons
          Row(
            children: [
              // Annuler
              Expanded(
                child: OutlinedButton(
                  onPressed: _cancelRecording,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: ThemeColors.border(isDark)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Annuler',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: ThemeColors.textSecondary(isDark),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Enregistrer/Envoyer
              Expanded(
                flex: 2,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isListening
                          ? [Colors.red.shade600, Colors.red.shade700]
                          : [BrandColors.bluePrimary, BrandColors.blueRoyal],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: (_isListening
                                ? Colors.red
                                : BrandColors.bluePrimary)
                            .withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _isListening ? _stopRecording : _startRecording,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: Icon(
                      _isListening ? Icons.stop : Icons.mic,
                      color: Colors.white,
                    ),
                    label: Text(
                      _isListening ? 'Arrêter' : 'Enregistrer',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
