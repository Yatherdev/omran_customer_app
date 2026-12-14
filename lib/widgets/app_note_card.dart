import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import 'app_field.dart';
import 'app_thumb_strip.dart';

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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.noteCard),
        border: Border.all(color: AppColors.border, width: 1.5),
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
                    Image.network(imageUrl!, fit: BoxFit.cover)
                  else
                    const AppHatchFill(),
                  Positioned(
                    top: 3,
                    right: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.badge,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        arDigits(number),
                        style: AppType.pill.copyWith(fontSize: 9, color: AppColors.onAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('صورة ${arDigits(number)}', style: AppType.title.copyWith(fontSize: 11.5)),
                const SizedBox(height: 3),
                AppTextField(
                  controller: controller,
                  hint: 'اكتب ملاحظاتك…',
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
