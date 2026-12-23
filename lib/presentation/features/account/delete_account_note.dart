import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/theme.dart';

/// جملة دايلوج حذف الحساب، وفيها «سياسة الخصوصية» لينك بيتفتح بنفس مسار
/// الشاشة ([openPrivacyPolicy]).
class DeleteAccountNote extends StatefulWidget {
  const DeleteAccountNote({super.key, required this.onPrivacy});

  final VoidCallback onPrivacy;

  @override
  State<DeleteAccountNote> createState() => _DeleteAccountNoteState();
}

class _DeleteAccountNoteState extends State<DeleteAccountNote> {
  final TapGestureRecognizer _privacy = TapGestureRecognizer();

  @override
  void initState() {
    super.initState();
    _privacy.onTap = widget.onPrivacy;
  }

  @override
  void dispose() {
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppText.of(context).caption.copyWith(color: AppColors.error);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          const TextSpan(
            text: 'هيتشال حسابك وبياناتك الشخصية، وسجل طلباتك يفضل من غير اسمك. التفاصيل في ',
          ),
          TextSpan(
            text: 'سياسة الخصوصية',
            recognizer: _privacy,
            style: const TextStyle(
              color: AppColors.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        ],
      ),
    );
  }
}
