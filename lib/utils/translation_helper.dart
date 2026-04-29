import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/locale_provider.dart';
import '../l10n/app_translations.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Translation Helper — Extension on BuildContext
/// Usage: context.tr('key') or context.trf('key', {'param': 'value'})
/// ═══════════════════════════════════════════════════════════════════════

extension TranslationExtension on BuildContext {
  AppTranslations get _t {
    final locale = Provider.of<LocaleProvider>(this, listen: false).languageCode;
    return AppTranslations(locale);
  }

  /// Get a translated string by key
  String tr(String key) => _t.get(key);

  /// Get a translated string with parameters
  String trf(String key, Map<String, String> params) => _t.format(key, params);
}
