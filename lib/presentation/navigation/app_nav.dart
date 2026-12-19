// أدوات التنقل المشتركة: مفتاح الـ Navigator، قراءة آمنة لمعاملات المسار،
// وفتح محادثة الطلب بالمعرّف الصح.
//
// سبب وجود الملف: كان فيه أماكن بتفتح /chat/<requestId> بدل
// /chat/<conversationId>، والشاشة كانت بتفتح فاضية. المحادثة بتتعمل
// بـ openRequestChat وبعدها بنفتح معرّف المحادثة اللي رجع.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_error_reporter.dart';
import '../../data/chat_repository.dart';

/// قراءة رقم من المسار من غير ما نكسر الشاشة لو الرقم مش رقم.
int safeIndexParam(String? raw, {int fallback = 0}) {
  final value = int.tryParse(raw ?? '');
  if (value == null || value < 0) return fallback;
  return value;
}

/// بيفتح محادثة عامة (من غير طلب). لو موجودة بتتفتح، ولو لأ بتتعمل.
Future<void> openGeneralChat(
  BuildContext context,
  WidgetRef ref, {
  String screen = '',
}) async {
  try {
    final conversationId =
        await ref.read(chatRepositoryProvider).openGeneralChat();
    if (!context.mounted) return;
    context.push('/chat/$conversationId');
  } catch (e) {
    final failure = AppErrorReporter.instance.report(
      screen: screen,
      operation: 'open_general_chat',
      error: e,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(failure.message)),
    );
  }
}

/// بيفتح محادثة الطلب. لو المحادثة مش موجودة بيتعمل واحد جديد، ولو فشل
/// بيظهر سبب مفهوم للعميل بدل ما الشاشة تفضل ساكتة.
Future<void> openRequestChat(
  BuildContext context,
  WidgetRef ref,
  String requestId, {
  String screen = '',
}) async {
  try {
    final conversationId =
        await ref.read(chatRepositoryProvider).openRequestChat(requestId);
    if (!context.mounted) return;
    context.push('/chat/$conversationId');
  } catch (e) {
    final failure = AppErrorReporter.instance.report(
      screen: screen,
      operation: 'open_request_chat',
      error: e,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(failure.message)),
    );
  }
}
