import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/constants.dart';

class LinkableText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool isDark;
  final bool isMe;

  const LinkableText({
    super.key,
    required this.text,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    required this.isDark,
    this.isMe = false,
  });

  static final RegExp _urlRegex = RegExp(
    r'https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)',
    caseSensitive: false,
  );

  static bool containsUrl(String text) {
    return _urlRegex.hasMatch(text);
  }

  static bool isOnlyUrl(String text) {
    final trimmed = text.trim();
    final match = _urlRegex.firstMatch(trimmed);
    return match != null && match.group(0) == trimmed;
  }

  static String? extractUrl(String text) {
    final match = _urlRegex.firstMatch(text);
    return match?.group(0);
  }

  Future<void> _launchUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      print('Erreur ouverture lien: $e');
    }
  }

  List<InlineSpan> _buildTextSpans() {
    final List<InlineSpan> spans = [];
    final matches = _urlRegex.allMatches(text);

    if (matches.isEmpty) {
      spans.add(TextSpan(text: text, style: style));
      return spans;
    }

    int currentIndex = 0;

    for (final match in matches) {
      // Texte avant le lien
      if (match.start > currentIndex) {
        spans.add(TextSpan(
          text: text.substring(currentIndex, match.start),
          style: style,
        ));
      }

      // Le lien
      final url = match.group(0)!;
      spans.add(TextSpan(
        text: url,
        style: style?.copyWith(
          color:
              isMe ? Colors.white.withOpacity(0.95) : BrandColors.blueElectric,
          decoration: TextDecoration.underline,
          decorationColor:
              isMe ? Colors.white.withOpacity(0.7) : BrandColors.blueElectric,
          fontWeight: FontWeight.w600,
        ),
        recognizer: TapGestureRecognizer()..onTap = () => _launchUrl(url),
      ));

      currentIndex = match.end;
    }

    // Texte après le dernier lien
    if (currentIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(currentIndex),
        style: style,
      ));
    }

    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(children: _buildTextSpans()),
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }
}

class LinkPreviewCard extends StatelessWidget {
  final String url;
  final bool isDark;
  final bool isMe;

  const LinkPreviewCard({
    super.key,
    required this.url,
    required this.isDark,
    required this.isMe,
  });

  String _getDomain(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceAll('www.', '');
    } catch (e) {
      return url;
    }
  }

  IconData _getIconForUrl(String url) {
    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('youtube.com') || lowerUrl.contains('youtu.be')) {
      return Icons.play_circle_outline;
    } else if (lowerUrl.contains('github.com')) {
      return Icons.code;
    } else if (lowerUrl.contains('twitter.com') || lowerUrl.contains('x.com')) {
      return Icons.tag;
    } else if (lowerUrl.contains('instagram.com')) {
      return Icons.photo_camera_outlined;
    } else if (lowerUrl.contains('facebook.com')) {
      return Icons.facebook;
    } else if (lowerUrl.contains('linkedin.com')) {
      return Icons.business_center;
    } else if (lowerUrl.endsWith('.pdf')) {
      return Icons.picture_as_pdf;
    } else if (lowerUrl.contains('drive.google.com') ||
        lowerUrl.contains('dropbox.com') ||
        lowerUrl.contains('onedrive.')) {
      return Icons.cloud_outlined;
    }
    return Icons.link;
  }

  Future<void> _launchUrl() async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      print('Erreur ouverture lien: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _launchUrl,
      child: Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.white.withOpacity(0.15)
              : (isDark ? DarkColors.surface : AppColors.slate100),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isMe
                ? Colors.white.withOpacity(0.2)
                : (isDark ? Colors.white.withOpacity(0.1) : AppColors.slate300),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Icône du lien
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: isMe
                    ? LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.2),
                          Colors.white.withOpacity(0.1),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          BrandColors.blueElectric.withOpacity(0.15),
                          BrandColors.blueRoyal.withOpacity(0.15),
                        ],
                      ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                _getIconForUrl(url),
                color: isMe ? Colors.white : BrandColors.blueElectric,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            // Infos du lien
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getDomain(url),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isMe
                          ? Colors.white
                          : (isDark ? Colors.white : AppColors.slate900),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.open_in_new,
                        size: 12,
                        color: isMe
                            ? Colors.white70
                            : (isDark ? Colors.white54 : AppColors.slate500),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Ouvrir le lien',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: isMe
                                ? Colors.white70
                                : (isDark
                                    ? Colors.white54
                                    : AppColors.slate500),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Flèche
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: isMe
                  ? Colors.white54
                  : (isDark ? Colors.white38 : AppColors.slate400),
            ),
          ],
        ),
      ),
    );
  }
}
