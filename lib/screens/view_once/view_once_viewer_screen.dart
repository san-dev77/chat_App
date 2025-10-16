import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/view_once_message_model.dart';
import '../../services/view_once_service.dart';

class ViewOnceViewerScreen extends StatefulWidget {
  final ViewOnceMessageModel message;
  final String conversationId;
  final bool isVoiceConversation;

  const ViewOnceViewerScreen({
    super.key,
    required this.message,
    required this.conversationId,
    required this.isVoiceConversation,
  });

  @override
  State<ViewOnceViewerScreen> createState() => _ViewOnceViewerScreenState();
}

class _ViewOnceViewerScreenState extends State<ViewOnceViewerScreen> {
  final _viewOnceService = ViewOnceService();
  bool _imageLoaded = false;
  bool _hasMarkedAsViewed = false;

  @override
  void initState() {
    super.initState();
    _markAsViewedAfterDelay();
  }

  Future<void> _markAsViewedAfterDelay() async {
    // Attendre que l'image soit chargée
    await Future.delayed(const Duration(milliseconds: 1500));

    if (!mounted || _hasMarkedAsViewed) return;

    // Marquer comme vu et supprimer IMMÉDIATEMENT
    _hasMarkedAsViewed = true;

    print('🔥 Suppression de l\'image vue unique en cours...');
    await _viewOnceService.markAsViewedAndDelete(
      conversationId: widget.conversationId,
      viewOnceMessageId: widget.message.id,
      isVoiceConversation: widget.isVoiceConversation,
    );
    print('✅ Image vue unique supprimée !');
  }

  Future<void> _handleExit() async {
    // Si on quitte avant que le délai soit écoulé, marquer quand même
    if (!_hasMarkedAsViewed) {
      print('⚠️ Fermeture anticipée - suppression forcée...');
      await _viewOnceService.markAsViewedAndDelete(
        conversationId: widget.conversationId,
        viewOnceMessageId: widget.message.id,
        isVoiceConversation: widget.isVoiceConversation,
      );
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          await _handleExit();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: _handleExit,
          ),
          title: Row(
            children: [
              Icon(
                Icons.remove_red_eye_outlined,
                color: Colors.white.withOpacity(0.9),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Vue unique',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ],
          ),
        ),
        body: Stack(
          children: [
            // Image principale
            Center(
              child: InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: widget.message.imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (context, url) => const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                    ),
                  ),
                  errorWidget: (context, url, error) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Colors.white.withOpacity(0.7),
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Image non disponible',
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  imageBuilder: (context, imageProvider) {
                    // Marquer l'image comme chargée
                    if (!_imageLoaded) {
                      Future.microtask(() {
                        if (mounted) {
                          setState(() {
                            _imageLoaded = true;
                          });
                        }
                      });
                    }
                    return Image(
                      image: imageProvider,
                      fit: BoxFit.contain,
                    );
                  },
                ),
              ),
            ),

            // Avertissement en haut
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.white.withOpacity(0.9),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cette photo sera supprimée quand vous la quitterez',
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Bouton de fermeture en bas
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: ElevatedButton(
                    onPressed: _handleExit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.2),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.close_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Fermer',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Pas besoin de marquer ici - déjà géré par _handleExit
    super.dispose();
  }
}
