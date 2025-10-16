import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../utils/constants.dart';

class DeleteGroupDialog extends StatelessWidget {
  final int itemCount;
  final bool isDark;
  final VoidCallback onConfirm;

  const DeleteGroupDialog({
    super.key,
    required this.itemCount,
    required this.isDark,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: isDark ? DarkColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.delete_outline, color: Colors.orange, size: 28),
          const SizedBox(width: 12),
          Text('Supprimer',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  color: ThemeColors.textPrimary(isDark),
                  fontSize: 18)),
        ],
      ),
      content: Text(
        'Voulez-vous vraiment supprimer/quitter $itemCount groupe${itemCount > 1 ? 's' : ''} ?',
        style: GoogleFonts.inter(
            color: ThemeColors.textSecondary(isDark), fontSize: 15),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler',
              style: GoogleFonts.inter(
                  color: ThemeColors.textSecondary(isDark),
                  fontWeight: FontWeight.w600)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: Text('Supprimer',
              style: GoogleFonts.inter(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
