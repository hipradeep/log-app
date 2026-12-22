import 'package:flutter/material.dart';
import 'app_bar_icon_button.dart';

class GridToggleButton extends StatelessWidget {
  final bool isGridView;
  final VoidCallback onTap;

  const GridToggleButton({
    super.key,
    required this.isGridView,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppBarIconButton(
      icon: isGridView ? Icons.view_agenda_outlined : Icons.grid_view_outlined,
      tooltip: isGridView ? 'List View' : 'Grid View',
      onTap: onTap,
    );
  }
}
