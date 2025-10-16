import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../utils/constants.dart';

class DeleteConversationDialog extends StatefulWidget {
  final String selectionType;
  final int itemCount;
  final bool isDark;
  final Function(bool deleteForEveryone) onConfirm;

  const DeleteConversationDialog({
    super.key,
    required this.selectionType,
    required this.itemCount,
    required this.isDark,
    required this.onConfirm,
  });

  @override
  State<DeleteConversationDialog> createState() =>
      _DeleteConversationDialogState();
}

class _DeleteConversationDialogState extends State<DeleteConversationDialog> {
  bool deleteForEveryone = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: widget.isDark ? DarkColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(Icons.delete_outline, color: Colors.orange, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Supprimer',
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    color: ThemeColors.textPrimary(widget.isDark),
                    fontSize: 18)),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.selectionType == 'conversation'
                ? 'Supprimer ${widget.itemCount} conversation${widget.itemCount > 1 ? 's' : ''} ?'
                : 'Supprimer ${widget.itemCount} conversation${widget.itemCount > 1 ? 's' : ''} vocale${widget.itemCount > 1 ? 's' : ''} ?',
            style: GoogleFonts.inter(
                color: ThemeColors.textPrimary(widget.isDark),
                fontSize: 15,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),
          _buildOption(
            title: 'Supprimer pour moi',
            subtitle: 'La conversation reste visible pour l\'autre',
            isSelected: !deleteForEveryone,
            onTap: () => setState(() => deleteForEveryone = false),
          ),
          const SizedBox(height: 12),
          _buildOption(
            title: 'Supprimer pour tout le monde',
            subtitle: 'Tout sera définitivement supprimé',
            isSelected: deleteForEveryone,
            onTap: () => setState(() => deleteForEveryone = true),
            isDestructive: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler',
              style: GoogleFonts.inter(
                  color: ThemeColors.textSecondary(widget.isDark),
                  fontWeight: FontWeight.w600)),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            widget.onConfirm(deleteForEveryone);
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

  Widget _buildOption({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDestructive
                  ? Colors.red.withOpacity(0.1)
                  : BrandColors.blueElectric.withOpacity(0.2))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? (isDestructive ? Colors.red : BrandColors.blueElectric)
                : (widget.isDark ? AppColors.slate700 : AppColors.slate300),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected
                  ? (isDestructive ? Colors.red : BrandColors.blueElectric)
                  : ThemeColors.textSecondary(widget.isDark),
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: isSelected && isDestructive
                              ? Colors.red
                              : ThemeColors.textPrimary(widget.isDark))),
                  Text(subtitle,
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          color: ThemeColors.textSecondary(widget.isDark))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
