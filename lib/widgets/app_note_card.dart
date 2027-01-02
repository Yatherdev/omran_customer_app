import 'dart:io';
import 'package:flutter/material.dart';
import 'app_field.dart';
import 'app_image.dart';
import 'app_thumb_strip.dart';
import '../core/theme/theme.dart';
import '../core/formatters.dart';
import '../l10n/app_localizations.dart';

/// One photo and its note, as on the notes screen.
/// White card, 1.5 #DDD5CA, radius 14, padding 9/10.
/// The 44x44 photo on the start side carries the same number as the thumbnail,
/// so the number the customer sees here is the number the workshop uses.
class AppNoteCard extends StatelessWidget {
  const AppNoteCard({
    super.key,
    required this.number,
    required this.controller,
    this.file,
    this.imageUrl,
    this.onChanged,
  });

  final int number;
  final TextEditingController controller;
  final File? file;
  final String? imageUrl;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s9),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.noteCard),
        border: Border.all(color: AppColors.inputBorder, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.noteThumb),
            child: SizedBox(
              width: AppSize.noteThumb,
              height: AppSize.noteThumb,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (file != null)
                    Image.file(file!, fit: BoxFit.cover)
                  else if (imageUrl != null)
                    AppImage(url: imageUrl!)
                  else
                    const AppHatchFill(),
                  Positioned(
                    top: 3,
                    right: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s5, vertical: AppSpace.s1),
                      decoration: BoxDecoration(
                        color: AppColors.badge,
                        borderRadius: BorderRadius.circular(AppRadius.chip),
                      ),
                      child: Text(
                        AppFormats.of(AppLocalizations.of(context).localeName)
                            .digits(number),
                        style: AppText.of(context).caption.copyWith(color: AppColors.muted).copyWith( color: AppColors.onAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.photoNumber(AppFormats.of(l10n.localeName).digits(number)), style: AppText.of(context).cardTitle),
                const SizedBox(height: AppSpace.s3),
                AppTextField(
                  controller: controller,
                  hint: l10n.writeYourNote,
                  maxLines: 2,
                  maxLength: 160,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
