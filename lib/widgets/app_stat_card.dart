import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Small centred number card, used on home and tracking summaries.
class AppStatCard extends StatelessWidget {
  const AppStatCard({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(AppRadius.stat),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(value, style: AppType.hero.copyWith(fontSize: 20)),
            const SizedBox(height: 2),
            Text(label, style: AppType.tiny.copyWith(color: AppColors.ink2), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
