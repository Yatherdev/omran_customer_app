import 'package:flutter/material.dart';

import '../../../../core/formatters.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/theme/theme.dart';
import '../../../../widgets/app_image.dart';
import '../../../../widgets/app_photo_viewer.dart';

class OmranSheetPhoto {
  const OmranSheetPhoto({required this.url, this.index, this.note = ''});
  final String url;

  final int? index;

  final String note;

  bool get hasNote => note.trim().isNotEmpty;
}

class PhotoSheetView extends StatelessWidget {
  const PhotoSheetView({
    super.key,
    required this.photos,
    required this.countLine,
    this.onAdd,
    this.onDelete,
    this.title,
    this.hint,
    this.limitLine,
    this.onOpen,
    this.selectedIndex,
    this.onNote,
    this.noteLabel,
    this.noteHint,
    this.header,
  });

  final List<OmranSheetPhoto> photos;
  final String countLine;
  /// null لو الشيت بيستعرض الصور بس من غير أزرار (مثلاً في شاشة قراءة فقط).
  final VoidCallback? onAdd;
  final VoidCallback? onDelete;
  final String? title;
  final String? hint;
  final String? limitLine;
  final ValueChanged<int>? onOpen;

  final int? selectedIndex;
  final void Function(int index, String note)? onNote;
  final String? noteLabel;
  final String? noteHint;

  /// شريط فوق العنوان (تبويبات الأوض وصور المكان). بيقع جوه الشيت الأبيض.
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.sheetTop)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.screenPadding,
            AppSpace.s8,
            AppSpace.screenPadding,
            AppSpace.s14,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.dashedBorder,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              if (header != null) ...[
                const SizedBox(height: AppSpace.s10),
                header!,
              ],
              const SizedBox(height: AppSpace.s10),
              Row(
                children: [
                  Text(title ?? AppLocalizations.of(context).photoSheetTitle,
                      style: AppText.of(context)
                          .sectionTitle
                          .copyWith(color: AppColors.heading)),
                  const SizedBox(width: AppSpace.s8),
                  Text(countLine, style: AppText.of(context).caption.copyWith(color: AppColors.muted)),
                ],
              ),
              const SizedBox(height: AppSpace.s10),
              GridView.builder(
                shrinkWrap: true,
                physics: const ClampingScrollPhysics(),
                itemCount: photos.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: AppSpace.s6,
                  mainAxisSpacing: AppSpace.s6,
                ),
                itemBuilder: (context, i) {
                  final p = photos[i];
                  return GestureDetector(
                    onTap: () => openPhotoViewer(
                      context,
                      urls: <String>[for (final p in photos) p.url],
                      initial: i,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.row),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(url: p.url),
                          if (p.hasNote)
                            PositionedDirectional(
                              bottom: 4,
                              start: 4,
                              child: Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.sticky_note_2_rounded,
                                    size: 11, color: AppColors.onAccent),
                              ),
                            ),
                          if (p.index != null)
                            PositionedDirectional(
                              top: 4,
                              start: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpace.s6, vertical: AppSpace.s1),
                                decoration: BoxDecoration(
                                  color: AppColors.badge,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Text(
                                  arDigits('${p.index}'),
                                  style: AppText.of(context)
                                      .caption.copyWith(color: AppColors.muted)
                                      .copyWith(color: AppColors.onAccent),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (selectedIndex != null && onNote != null) ...[
                const SizedBox(height: AppSpace.s12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${noteLabel ?? AppLocalizations.of(context).photoNoteLabel} '
                    '${AppFormats.of(AppLocalizations.of(context).localeName).digits(selectedIndex! + 1)}',
                    style: AppText.of(context).sectionTitle.copyWith(color: AppColors.heading),
                  ),
                ),
                const SizedBox(height: AppSpace.s6),
                TextFormField(
                  key: ValueKey<int>(selectedIndex!),
                  initialValue: photos[selectedIndex!].note,
                  onChanged: (v) => onNote!(selectedIndex!, v),
                  maxLines: 2,
                  minLines: 1,
                  style: AppText.of(context)
                      .body.copyWith(color: AppColors.body)
                      .copyWith(color: AppColors.heading),
                  decoration: InputDecoration(
                    hintText:
                        noteHint ?? AppLocalizations.of(context).photoNoteHint,
                    hintStyle: AppText.of(context).caption.copyWith(color: AppColors.muted),
                    filled: true,
                    fillColor: AppColors.inputFill,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s12, vertical: AppSpace.s10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: const BorderSide(color: AppColors.inputBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: const BorderSide(color: AppColors.inputBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      borderSide: const BorderSide(
                          color: AppColors.primary, width: AppBorder.focus),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.s8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  limitLine == null
                      ? (hint ?? AppLocalizations.of(context).photoSheetHint)
                      : '$limitLine · ${hint ?? AppLocalizations.of(context).photoSheetHint}',
                  style: AppText.of(context).caption.copyWith(color: AppColors.muted),
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              if (onAdd != null || onDelete != null)
                Row(
                  children: [
                    if (onAdd != null)
                      Expanded(
                          child: _SheetButton(
                              label:
                                  AppLocalizations.of(context).photosAddAction,
                              onTap: onAdd!)),
                    if (onAdd != null && onDelete != null)
                      const SizedBox(width: AppSpace.s8),
                    if (onDelete != null)
                      Expanded(
                        child: _SheetButton(
                          label:
                              AppLocalizations.of(context).photoDeleteAction,
                          onTap: onDelete!,
                          danger: true,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({required this.label, this.onTap, this.danger = false});

  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Material(
        color: danger ? AppColors.surface : AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: danger
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(
                        color: AppColors.errorBorder, width: AppBorder.focus),
                  )
                : null,
            child: Text(
              label,
              style: AppText.of(context).button.copyWith(
                    color: danger ? AppColors.error : AppColors.onPrimary,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
