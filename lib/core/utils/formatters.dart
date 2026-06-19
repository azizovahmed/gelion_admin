import 'package:easy_localization/easy_localization.dart';

/// Uzbek so'm (UZS) display and parsing for the admin panel.
class Formatters {
  Formatters._();

  static const String _uzsLocale = 'uz_UZ';
  static const String currencySuffix = "so'm";

  static final NumberFormat _uzsAmount = NumberFormat('#,###', _uzsLocale);
  static final NumberFormat _uzsCompact = NumberFormat.compact(locale: _uzsLocale);

  /// Full amount: `345 000 so'm`, `5 195 175 so'm`.
  static String money(num? value, {String localeCode = 'en'}) {
    final amount = _formatGrouped(value ?? 0);
    return '$amount $currencySuffix';
  }

  /// Short axis / legend labels: `5,2 mln so'm`.
  static String moneyCompact(num? value, {String localeCode = 'en'}) {
    final n = (value ?? 0).round();
    final compact = _normalizeSpaces(_uzsCompact.format(n));
    return '$compact $currencySuffix';
  }

  /// Parses admin price input (digits with optional spaces/commas).
  static int parsePrice(String? text) {
    if (text == null || text.trim().isEmpty) return 0;
    final cleaned = text.trim().replaceAll(RegExp(r'[\s,\u00A0\u202F]'), '');
    final asInt = int.tryParse(cleaned);
    if (asInt != null) return asInt < 0 ? 0 : asInt;
    final asDouble = double.tryParse(cleaned.replaceAll(',', '.'));
    if (asDouble == null) return 0;
    final rounded = asDouble.round();
    if (rounded <= 0) return 0;
    if (rounded >= 999999999999) return 999999999999;
    return rounded.toInt();
  }

  static String compact(num? value, {String localeCode = 'en'}) {
    return _normalizeSpaces(_uzsCompact.format((value ?? 0).round()));
  }

  static String date(DateTime? d, {String localeCode = 'en'}) {
    if (d == null) return tr('common.emdash');
    return DateFormat.yMMMd(_intlLocale(localeCode)).format(d);
  }

  static String time(DateTime? d, {String localeCode = 'en'}) {
    if (d == null) return tr('common.emdash');
    return DateFormat.jm(_intlLocale(localeCode)).format(d);
  }

  static String dateTime(DateTime? d, {String localeCode = 'en'}) {
    if (d == null) return tr('common.emdash');
    return DateFormat.yMMMd(_intlLocale(localeCode)).add_jm().format(d);
  }

  static String relative(DateTime? d) {
    if (d == null) return tr('common.emdash');
    final diff = DateTime.now().difference(d);
    if (diff.inSeconds < 60) return tr('time.just_now');
    if (diff.inMinutes < 60) {
      return tr('time.minutes_ago', namedArgs: {'n': '${diff.inMinutes}'});
    }
    if (diff.inHours < 24) {
      return tr('time.hours_ago', namedArgs: {'n': '${diff.inHours}'});
    }
    if (diff.inDays < 7) {
      return tr('time.days_ago', namedArgs: {'n': '${diff.inDays}'});
    }
    return date(d);
  }

  /// Maps app language code to a BCP 47 locale string for `intl` (dates only).
  static String intlLocaleForLang(String code) => _intlLocale(code);

  static String _formatGrouped(num value) {
    return _normalizeSpaces(_uzsAmount.format(value.round()));
  }

  static String _normalizeSpaces(String input) {
    return input.replaceAll('\u00A0', ' ').replaceAll('\u202F', ' ');
  }

  static String _intlLocale(String code) {
    switch (code) {
      case 'uz':
        return 'uz_UZ';
      case 'ru':
        return 'ru_RU';
      default:
        return 'en_US';
    }
  }
}
