import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/auth_repository.dart';
import 'app_failure.dart';
import 'error_log.dart';

const _localePreferenceKey = 'app_locale';

/// حفظ اللغة المختارة في بروفايل العميل. الاختيار المحلي هو المصدر،
/// فالبروفايل بيتكتب على أفضل حال: لو فشل، اللي على الجهاز بيفضل زي ما هو.
typedef ProfileLanguageWriter = Future<void> Function(String code);

final profileLanguageWriterProvider = Provider<ProfileLanguageWriter>(
  (ref) => (String code) async {
    final auth = ref.read(authRepositoryProvider);
    if (!auth.isSignedIn) return;
    await auth.savePreferences(language: code);
  },
);

/// لغة التطبيق. القاعدة: اللي العميل اختاره بنفسه على الجهاز هو اللي بيحكم،
/// ولغة البروفايل بتبقى بذرة أول تثبيت بس.
///
/// قبل كده كان البروفايل بيكتب فوق الاختيار المحلي في كل فتحة، ومفتاح اللغة
/// في الواجهة مكانش بيوصل للبروفايل خالص — فالعربي كان بيرجع لوحده بعد
/// إعادة التشغيل.
class LocaleController extends Notifier<Locale> {
  SharedPreferences? _preferences;
  Future<void>? _loading;

  /// لغة البروفايل لما توصل قبل ما نخلص قراءة الاختيار المحلي.
  String? _profileSeed;

  /// الجهاز فيه اختيار محفوظ — اختاره العميل، أو اتسجّل من البروفايل أول مرة.
  bool _hasLocalChoice = false;

  /// العميل غيّر اللغة في الجلسة دي؛ اختياره ميتغيّرش بعد كده بأي حاجة.
  bool _chosenByUser = false;

  @override
  Locale build() {
    _loading = _load();
    AppFailure.useLanguage('ar');
    return const Locale('ar');
  }

  /// أول قراءة للاختيار المحفوظ، عشان الاختبارات تستنى القراءة بدل ما تعتمد
  /// على توقيت.
  @visibleForTesting
  Future<void> get firstLoad => _loading ?? Future<void>.value();

  Future<void> _load() async {
    final preferences = await _prefs();
    final saved = preferences.getString(_localePreferenceKey);
    _hasLocalChoice = saved == 'en' || saved == 'ar';
    // اختيار العميل وسط التحميل بيكسب: مفيش كتابة فوقه.
    if (_chosenByUser) return;
    _apply(_hasLocalChoice ? saved! : (_profileSeed ?? 'ar'));
  }

  Future<SharedPreferences> _prefs() async =>
      _preferences ??= await SharedPreferences.getInstance();

  void _apply(String code) {
    final locale = code == 'en' ? const Locale('en') : const Locale('ar');
    state = locale;
    AppFailure.useLanguage(locale.languageCode);
  }

  /// تغيير اللغة من أي مكان في التطبيق: على الجهاز الأول، وبعدها في
  /// البروفايل على أفضل حال. فشل البروفايل مايرجّعش اختيار العميل.
  Future<void> setLanguage(String code) async {
    _chosenByUser = true;
    _hasLocalChoice = true;
    _apply(code);
    await _saveLocal(state.languageCode);
    await _saveToProfile(state.languageCode);
  }

  Future<void> _saveLocal(String code) async {
    try {
      final preferences = await _prefs();
      await preferences.setString(_localePreferenceKey, code);
    } catch (error) {
      logError('locale_controller.saveLocal', error);
    }
  }

  Future<void> _saveToProfile(String code) async {
    try {
      await ref.read(profileLanguageWriterProvider)(code);
    } catch (error) {
      // البروفايل مش مصدر الحقيقة، ففشل الشبكة بيسيب اختيار العميل مكانه.
      logError('locale_controller.saveToProfile', error);
    }
  }

  /// لغة البروفايل بتتستخدم كبذرة أول تثبيت بس. أول ما يبقى فيه اختيار
  /// محلي، البروفايل مايقدرش يقلب اللغة تاني.
  Future<void> setLocaleFromProfile(String? code) async {
    if (code != 'en' && code != 'ar') return;
    _profileSeed = code;
    await _loading;
    if (_chosenByUser || _hasLocalChoice) return;
    _apply(code!);
    _hasLocalChoice = true;
    await _saveLocal(state.languageCode);
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
