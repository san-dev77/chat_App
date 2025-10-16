import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../models/user_model.dart';
import '../../../../utils/constants.dart';

class BlockUserDialog extends StatelessWidget {
  final UserModel userToBlock;
  final bool isDark;

  const BlockUserDialog({
    super.key,
    required this.userToBlock,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: isDark ? DarkColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.block, color: Colors.orange, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Bloquer ${userToBlock.fullName}',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(isDark),
                    fontSize: 18)),
          ),
        ],
      ),
      content: Text(
        'Cette personne ne pourra plus vous envoyer de messages ni voir vos statuts.',
        style: GoogleFonts.inter(
            color: ThemeColors.textSecondary(isDark), fontSize: 15),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text('Annuler',
              style: GoogleFonts.inter(
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text('Bloquer',
              style: GoogleFonts.inter(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
