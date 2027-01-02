import 'package:flutter/material.dart';
import '../core/theme/theme.dart';

/// Segmented control (2 or 3 options), used for the measurement source default.
class AppSegmented extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.ground,
        borderRadius: BorderRadius.circular(AppRadius.banner),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final on = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s7),
                decoration: BoxDecoration(
                  color: on ? AppColors.paper : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.iconSquare),
                  boxShadow: on
                      ? const [BoxShadow(color: AppColors.shadowSegmented, blurRadius: 2, offset: Offset(0, 1))]
                      : null,
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith(color: on ? AppColors.ink : AppColors.ink2),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
