import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'full_screen_image_viewer.dart';

class GroupIcon extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final bool showBorder;
  final bool enableTap;
  final String? groupName;

  const GroupIcon({
    super.key,
    this.imageUrl,
    this.size = 56,
    this.showBorder = true,
    this.enableTap = true,
    this.groupName,
  });

  void _showFullScreenImage(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => FullScreenImageViewer(
            imageUrl: imageUrl,
            heroTag: 'group_icon_$imageUrl',
            title: groupName ?? 'Icône du groupe',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enableTap ? () => _showFullScreenImage(context) : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: imageUrl == null ? BrandColors.mainGradient : null,
          shape: BoxShape.circle,
          border: showBorder
              ? Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: size > 60 ? 3 : 2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: BrandColors.blueElectric.withOpacity(0.3),
              blurRadius: size > 60 ? 20 : 8,
              spreadRadius: size > 60 ? 5 : 0,
              offset: Offset(0, size > 60 ? 8 : 2),
            ),
          ],
        ),
        child: imageUrl != null
            ? ClipOval(
                child: Image.network(
                  imageUrl!,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      decoration: BoxDecoration(
                        gradient: BrandColors.mainGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.group,
                        color: Colors.white,
                        size: size * 0.5,
                      ),
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      decoration: BoxDecoration(
                        gradient: BrandColors.mainGradient,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.white),
                          strokeWidth: 2,
                        ),
                      ),
                    );
                  },
                ),
              )
            : Icon(
                Icons.group,
                color: Colors.white,
                size: size * 0.5,
              ),
      ),
    );
  }
}
