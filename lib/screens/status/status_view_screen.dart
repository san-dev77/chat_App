import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/status_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/status_service.dart';
import '../../widgets/user_avatar.dart';
import '../../utils/constants.dart';
import '../profile/user_profile_view.dart';

class StatusViewScreen extends StatefulWidget {
  final List<StatusModel> statuses;
  final int initialIndex;
  final UserModel user;

  const StatusViewScreen({
    super.key,
    required this.statuses,
    required this.initialIndex,
    required this.user,
  });

  @override
  State<StatusViewScreen> createState() => _StatusViewScreenState();
}

class _StatusViewScreenState extends State<StatusViewScreen>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _progressController;
  int _currentIndex = 0;
  bool _isClosing = false;
  final _statusService = StatusService();
  final _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _markAsViewed();
    _startProgress();
  }

  void _markAsViewed() {
    if (_isClosing) return;

    final currentUserId = context.read<AuthProvider>().currentUser?.uid;
    if (currentUserId != null && _currentIndex < widget.statuses.length) {
      _statusService.markStatusAsViewed(
        widget.statuses[_currentIndex].id,
        currentUserId,
      );
    }
  }

  void _startProgress() {
    if (_isClosing) return;

    _progressController.reset();
    _progressController.forward();
    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextStatus();
      }
    });
  }

  void _nextStatus() {
    if (_isClosing) return;

    if (_currentIndex < widget.statuses.length - 1) {
      setState(() => _currentIndex++);
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _markAsViewed();
      _startProgress();
    } else {
      _isClosing = true;
      Navigator.pop(context);
    }
  }

  void _previousStatus() {
    if (_isClosing) return;

    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _markAsViewed();
      _startProgress();
    }
  }

  void _pauseProgress() {
    _progressController.stop();
  }

  void _resumeProgress() {
    _progressController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressController.dispose();
    super.dispose();
  }

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  bool _isLightColor(Color color) {
    return color.computeLuminance() > 0.5;
  }

  double _getFontSize(String text) {
    final textLength = text.length;
    if (textLength <= 30) return 36;
    if (textLength <= 60) return 32;
    if (textLength <= 100) return 28;
    if (textLength <= 150) return 24;
    if (textLength <= 200) return 20;
    return 18;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.statuses.isEmpty || _currentIndex >= widget.statuses.length) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: const Center(
          child: Text(
            'Aucun statut disponible',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (details) {
          _pauseProgress();
        },
        onTapUp: (details) {
          _resumeProgress();
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width / 2) {
            _previousStatus();
          } else {
            _nextStatus();
          }
        },
        onLongPressStart: (_) => _pauseProgress(),
        onLongPressEnd: (_) => _resumeProgress(),
        child: Stack(
          children: [
            // Statuts
            PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.statuses.length,
              onPageChanged: (index) {
                setState(() => _currentIndex = index);
                _markAsViewed();
              },
              itemBuilder: (context, index) {
                final status = widget.statuses[index];

                if (status.isImageStatus) {
                  // Statut image
                  return Container(
                    color: Colors.black,
                    child: SafeArea(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            status.imageUrl!,
                            fit: BoxFit.contain,
                          ),
                          // Caption si présent
                          if (status.text.isNotEmpty)
                            Positioned(
                              bottom: 80,
                              left: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(24),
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
                                child: Text(
                                  status.text,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.5),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                } else {
                  // Statut texte
                  final bgColor = _hexToColor(status.backgroundColor);
                  final textColor =
                      _isLightColor(bgColor) ? Colors.black : Colors.white;

                  return Container(
                    color: bgColor,
                    child: SafeArea(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            status.text,
                            style: GoogleFonts.poppins(
                              color: textColor,
                              fontSize: _getFontSize(status.text),
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  );
                }
              },
            ),

            // Header avec progression
            SafeArea(
              child: Column(
                children: [
                  // Barres de progression
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      children: List.generate(
                        widget.statuses.length,
                        (index) => Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                            child: index == _currentIndex
                                ? AnimatedBuilder(
                                    animation: _progressController,
                                    builder: (context, child) {
                                      return FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: _progressController.value,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : index < _currentIndex
                                    ? Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      )
                                    : const SizedBox(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Info utilisateur
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => UserProfileView(
                                  userId: widget.user.uid,
                                ),
                              ),
                            );
                          },
                          child: UserAvatar(
                            user: widget.user,
                            size: 40,
                            showOnlineIndicator: false,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => UserProfileView(
                                    userId: widget.user.uid,
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.user.fullName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black.withOpacity(0.5),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                                if (_currentIndex < widget.statuses.length)
                                  Text(
                                    _getTimeAgo(widget
                                        .statuses[_currentIndex].createdAt),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withOpacity(0.5),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.3),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Stats et interactions en bas
            if (_currentIndex < widget.statuses.length)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: widget.user.uid ==
                              context.read<AuthProvider>().currentUser?.uid
                          ? MainAxisAlignment.spaceBetween
                          : MainAxisAlignment.center,
                      children: [
                        // Vues (seulement pour mes statuts)
                        if (widget.user.uid ==
                            context.read<AuthProvider>().currentUser?.uid)
                          Row(
                            children: [
                              const Icon(
                                Icons.visibility,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${widget.statuses[_currentIndex].viewCount}',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),

                        // Bouton like
                        StreamBuilder<DocumentSnapshot>(
                          stream: _firestore
                              .collection('statuses')
                              .doc(widget.statuses[_currentIndex].id)
                              .snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) {
                              return const SizedBox();
                            }

                            final status =
                                StatusModel.fromFirestore(snapshot.data!);
                            final currentUserId =
                                context.read<AuthProvider>().currentUser?.uid;
                            final isLiked = currentUserId != null &&
                                status.hasBeenLikedBy(currentUserId);

                            return GestureDetector(
                              onTap: () {
                                if (currentUserId != null) {
                                  _statusService.toggleLike(
                                      status.id, currentUserId);
                                }
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLiked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: isLiked
                                        ? BrandColors.blueElectric
                                        : Colors.white,
                                    size: 26,
                                  ),
                                  if (status.likeCount > 0) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '${status.likeCount}',
                                      style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'À l\'instant';
    } else if (difference.inMinutes < 60) {
      return 'Il y a ${difference.inMinutes}min';
    } else if (difference.inHours < 24) {
      return 'Il y a ${difference.inHours}h';
    } else {
      return DateFormat('dd/MM à HH:mm').format(dateTime);
    }
  }
}
