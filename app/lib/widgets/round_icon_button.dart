import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import 'app_icon.dart';

class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color = AppColors.card,
    this.size = 48,
    this.isSelected,
    super.key,
  });

  final List<IconPath> icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color color;
  final double size;
  final bool? isSelected;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: color,
      fixedSize: Size.square(size),
      minimumSize: Size.square(size),
    ),
    icon: Semantics(selected: isSelected, child: AppIcon(icon, size: 24)),
  );
}
