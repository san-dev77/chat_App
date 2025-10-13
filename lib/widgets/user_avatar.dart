import 'package:flutter/material.dart';
import '../models/user_model.dart';

class UserAvatar extends StatelessWidget {
  final UserModel user;
  final double size;
  final bool showOnlineIndicator;
  final Color? borderColor;

  const UserAvatar({
    super.key,
    required this.user,
    this.size = 60,
    this.showOnlineIndicator = false,
    this.borderColor,
  });

  Color _hexToColor(String hex) {
    hex = hex.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size / 2),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 3)
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size / 2),
            child: user.photoUrl != null && user.photoUrl!.isNotEmpty
                ? SizedBox(
                    width: size,
                    height: size,
                    child: Image.network(
                      user.photoUrl!,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) {
                        // Si erreur, afficher emoji avec gradient
                        return Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _hexToColor(user.bannerColor),
                                _hexToColor(user.bannerColor).withOpacity(0.8),
                              ],
                            ),
                          ),
                          child: Center(
                            child: Text(
                              user.emojiAvatar,
                              style: TextStyle(fontSize: size * 0.5),
                            ),
                          ),
                        );
                      },
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          width: size,
                          height: size,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _hexToColor(user.bannerColor),
                                _hexToColor(user.bannerColor).withOpacity(0.8),
                              ],
                            ),
                          ),
                          child: Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _hexToColor(user.bannerColor),
                          _hexToColor(user.bannerColor).withOpacity(0.8),
                        ],
                      ),
                    ),
                    child: Center(
                      child: Text(
                        user.emojiAvatar,
                        style: TextStyle(fontSize: size * 0.5),
                      ),
                    ),
                  ),
          ),
        ),
        if (showOnlineIndicator && user.isOnline)
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: size * 0.25,
              height: size * 0.25,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: size * 0.04),
              ),
            ),
          ),
      ],
    );
  }
}
