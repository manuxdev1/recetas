import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:recetas/core/core.dart';
import 'package:recetas/ui/theme/theme.dart';
import 'package:recetas/ui/widgets/app_card.dart';
import 'package:recetas/ui/widgets/app_icon.dart';

/// Tarjeta que lleva a otra pantalla y resume lo que hay en ella.
class AppNavCard extends StatelessWidget {
  const AppNavCard({
    super.key,
    required this.icon,
    required this.title,
    required this.help,
    required this.onTap,
    this.backgroundColor,
  });

  final IconData icon;
  final String title;
  final String help;
  final VoidCallback onTap;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: onTap,
      backgroundColor: backgroundColor,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        children: [
          AppIcon(icon, size: 24, color: colors.onSurface),
          horizontalSpaceM,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.heading),
                Text(help, style: context.text.help),
              ],
            ),
          ),
          AppIcon(
            Symbols.chevron_right_rounded,
            size: 22,
            color: colors.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
