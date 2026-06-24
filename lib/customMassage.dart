import 'package:flutter/material.dart';

class ShowCustomMessage {

  void showOverlay(
      BuildContext context, {
        required Color color,
        required String text,
        required Color textColor,
        IconData? icon,
        Duration duration = const Duration(seconds: 2),
      }) {
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) => _ToastWidget(
        color:     color,
        text:      text,
        textColor: textColor,
        icon:      icon ?? _defaultIcon(color),
      ),
    );

    Overlay.of(context).insert(entry);
    Future.delayed(duration, () {
      if (entry.mounted) entry.remove();
    });
  }

  IconData _defaultIcon(Color color) {
    if (color == Colors.redAccent || color == Colors.red) return Icons.delete_outline_rounded;
    if (color == Colors.green || color == Colors.greenAccent) return Icons.check_circle_outline_rounded;
    if (color == Colors.orange) return Icons.warning_amber_rounded;
    return Icons.info_outline_rounded;
  }
}

// ─── Toast Widget ─────────────────────────────────────────────────────────────
class _ToastWidget extends StatefulWidget {
  final Color     color;
  final String    text;
  final Color     textColor;
  final IconData  icon;

  const _ToastWidget({
    required this.color,
    required this.text,
    required this.textColor,
    required this.icon,
  });

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide   = Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));

    _ctrl.forward();

    // fade out before removal
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) _ctrl.reverse();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 20,
      right: 20,
      child: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: widget.color,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withOpacity(0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.icon, color: widget.textColor, size: 18),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.text,
                      style: TextStyle(
                        color:      widget.textColor,
                        fontSize:   14,
                        fontWeight: FontWeight.w600,
                        height:     1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}