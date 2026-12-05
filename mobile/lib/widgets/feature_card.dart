import 'package:flutter/material.dart';

class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Жоғары контраст режимінде: қара фон, сары жиек
    final contrast = Theme.of(context).brightness == Brightness.dark;
    final accent = contrast ? const Color(0xFFFFD400) : const Color(0xFF1558B0);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      child: Material(
        color: contrast ? const Color(0xFF151515) : const Color(0xFFF0F5FF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: contrast ? BorderSide(color: accent, width: 2) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 34, color: accent),
                const SizedBox(height: 14),
                Text(title, style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700,
                )),
                const SizedBox(height: 5),
                Flexible(
                  child: Text(subtitle, overflow: TextOverflow.fade, style: TextStyle(
                    fontSize: 13, color: contrast ? Colors.white70 : const Color(0xFF53647A),
                  )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
