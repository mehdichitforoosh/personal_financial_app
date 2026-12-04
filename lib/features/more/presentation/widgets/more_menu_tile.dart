import 'package:flutter/material.dart';
import 'package:enefty_icons/enefty_icons.dart';

class MoreMenuTile extends StatelessWidget {
  const MoreMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.availabilityLabel,
    this.isAvailable = true,
    this.backgroundColor,
    this.iconColor,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final String availabilityLabel;
  final bool isAvailable;
  final Color? backgroundColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      enabled: isAvailable,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: backgroundColor ?? colors.primaryContainer,
        child: Icon(icon, color: iconColor ?? colors.onPrimaryContainer),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: isAvailable
          ? const Icon(EneftyIcons.arrow_right_outline)
          : Chip(
              visualDensity: VisualDensity.compact,
              label: Text(availabilityLabel),
            ),
    );
  }
}
