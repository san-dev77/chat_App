import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audio_waveforms/audio_waveforms.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'dart:io';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';

class AudioRecorderWidget extends StatefulWidget {
  final Function(File audioFile, int duration) onRecordingComplete;
  final int maxDurationSeconds;

  const AudioRecorderWidget({
    super.key,
    required this.onRecordingComplete,
    this.maxDurationSeconds = 60,
  });

  @override
  State<AudioRecorderWidget> createState() => _AudioRecorderWidgetState();
}

class _AudioRecorderWidgetState extends State<AudioRecorderWidget>
    with SingleTickerProviderStateMixin {
  RecorderController? _recorderController;
  bool _isRecording = false;
  int _recordDuration = 0;
  Timer? _timer;
  String? _recordingPath;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _initRecorder();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorderController?.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initRecorder() async {
    final status = await Permission.microphone.request();
    if (status.isGranted) {
      _recorderController = RecorderController()
        ..androidEncoder = AndroidEncoder.aac
        ..androidOutputFormat = AndroidOutputFormat.mpeg4
        ..iosEncoder = IosEncoder.kAudioFormatMPEG4AAC
        ..sampleRate = 16000 // 16 kHz pour la voix
        ..bitRate = 32000; // 32 kbps pour compression
    }
  }

  Future<void> _startRecording() async {
    try {
      if (_recorderController == null) {
        await _initRecorder();
      }

      final hasPermission = await Permission.microphone.isGranted;
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        if (!status.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Permission micro refusée',
                  style: GoogleFonts.inter(color: Colors.white),
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      final directory = await getApplicationDocumentsDirectory();
      _recordingPath =
          '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorderController!.record(path: _recordingPath);

      setState(() {
        _isRecording = true;
        _recordDuration = 0;
      });

      // Timer pour la durée
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _recordDuration++;
        });

        // Arrêter automatiquement après la durée maximale
        if (_recordDuration >= widget.maxDurationSeconds) {
          _stopRecording();
        }
      });
    } catch (e) {
      print('Erreur démarrage enregistrement: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e',
                style: GoogleFonts.inter(color: Colors.white)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _recorderController!.stop();
      _timer?.cancel();

      setState(() {
        _isRecording = false;
      });

      if (path != null) {
        final audioFile = File(path);
        if (await audioFile.exists()) {
          widget.onRecordingComplete(audioFile, _recordDuration);
          if (mounted) {
            Navigator.of(context).pop();
          }
        }
      }
    } catch (e) {
      print('Erreur arrêt enregistrement: $e');
    }
  }

  Future<void> _cancelRecording() async {
    try {
      await _recorderController!.stop();
      _timer?.cancel();

      // Supprimer le fichier temporaire
      if (_recordingPath != null) {
        final file = File(_recordingPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }

      setState(() {
        _isRecording = false;
        _recordDuration = 0;
      });

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print('Erreur annulation: $e');
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(1, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final progress = _recordDuration / widget.maxDurationSeconds;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [DarkColors.surface, DarkColors.background]
              : [Colors.white, AppColors.slate50],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barre indicatrice
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color:
                    isDark ? Colors.white.withOpacity(0.3) : AppColors.slate300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            // Titre
            Text(
              _isRecording ? 'Enregistrement en cours...' : 'Message vocal',
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.slate900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Limite: ${widget.maxDurationSeconds}s • Compression AAC 32kbps',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: isDark ? Colors.white70 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 32),

            // Visualisation de l'amplitude avec AudioWaveforms
            if (_isRecording && _recorderController != null)
              Container(
                height: 100,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      BrandColors.blueElectric.withOpacity(0.1),
                      BrandColors.blueRoyal.withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: BrandColors.blueElectric.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: AudioWaveforms(
                  size: Size(MediaQuery.of(context).size.width - 140, 80),
                  recorderController: _recorderController!,
                  waveStyle: WaveStyle(
                    waveColor: BrandColors.blueElectric,
                    spacing: 6,
                    showDurationLabel: false,
                    showBottom: false,
                    extendWaveform: true,
                    showMiddleLine: false,
                    waveThickness: 3,
                    scaleFactor: 80,
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withOpacity(0.2)
                        : AppColors.slate300,
                    width: 3,
                  ),
                ),
                child: Icon(
                  Icons.mic_none_rounded,
                  size: 60,
                  color: isDark
                      ? Colors.white.withOpacity(0.3)
                      : AppColors.slate400,
                ),
              ),

            const SizedBox(height: 32),

            // Durée avec fond
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: progress > 0.8
                    ? Colors.red.withOpacity(0.15)
                    : (isDark
                        ? BrandColors.blueElectric.withOpacity(0.1)
                        : BrandColors.bluePrimary.withOpacity(0.08)),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: progress > 0.8
                      ? Colors.red.withOpacity(0.3)
                      : BrandColors.blueElectric.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: Text(
                _formatDuration(_recordDuration),
                style: GoogleFonts.inter(
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                  color: progress > 0.8
                      ? Colors.red
                      : (isDark ? Colors.white : BrandColors.bluePrimary),
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Barre de progression
            Container(
              height: 6,
              decoration: BoxDecoration(
                color:
                    isDark ? Colors.white.withOpacity(0.1) : AppColors.slate200,
                borderRadius: BorderRadius.circular(3),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: progress > 0.8
                          ? [Colors.red, Colors.redAccent]
                          : [BrandColors.blueElectric, BrandColors.blueRoyal],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Boutons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Bouton Annuler
                if (_isRecording)
                  OutlinedButton(
                    onPressed: _cancelRecording,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 16),
                      side: BorderSide(
                        color: isDark
                            ? Colors.white.withOpacity(0.3)
                            : AppColors.slate300,
                        width: 2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      'Annuler',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : AppColors.slate700,
                      ),
                    ),
                  ),

                // Bouton principal (Démarrer/Arrêter)
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _isRecording ? _pulseAnimation.value : 1.0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isRecording
                                      ? Colors.red
                                      : BrandColors.blueElectric)
                                  .withOpacity(0.5),
                              blurRadius: 30,
                              spreadRadius: _isRecording ? 8 : 5,
                            ),
                          ],
                        ),
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: _isRecording
                                ? LinearGradient(
                                    colors: [Colors.red, Colors.red.shade700],
                                  )
                                : const LinearGradient(
                                    colors: [
                                      BrandColors.blueElectric,
                                      BrandColors.blueRoyal,
                                    ],
                                  ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 3,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isRecording
                                  ? _stopRecording
                                  : _startRecording,
                              borderRadius: BorderRadius.circular(40),
                              child: Icon(
                                _isRecording
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded,
                                size: 42,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
