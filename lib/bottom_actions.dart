import 'package:flutter/material.dart';

/// زر في شريط الإجراءات السفلي: أيقونة وتحتها كلمة صغيرة.
class BarAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  const BarAction(this.icon, this.label, this.onTap, {this.danger = false});
}

/// شريط إجراءات ثابت أسفل الشاشة (أقرب إلى الإبهام). يراعي أزرار النظام.
class BottomActionBar extends StatelessWidget {
  final List<BarAction> actions;
  final bool dark;
  const BottomActionBar({super.key, required this.actions, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = dark ? Colors.white : cs.onSurface;
    final bg = dark ? Colors.black.withValues(alpha: 0.72) : cs.surface;
    return Material(
      color: bg,
      elevation: dark ? 0 : 8,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (final a in actions)
                Expanded(
                  child: InkWell(
                    onTap: a.onTap,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(a.icon,
                            size: 24,
                            color: a.danger ? Colors.redAccent : fg),
                        const SizedBox(height: 3),
                        Text(
                          a.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11.5,
                              color: a.danger
                                  ? Colors.redAccent
                                  : fg.withValues(alpha: 0.75)),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
