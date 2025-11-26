import 'dart:convert';
import 'package:flutter/services.dart';

class LocalizationService {
  static final LocalizationService _instance = LocalizationService._internal();
  static LocalizationService get instance => _instance;

  Map<String, String> _localizedStrings = {};

  LocalizationService._internal();

  Future<void> load() async {
    try {
      final jsonString = await rootBundle.loadString('assets/i18n/en.json');
      final Map<String, dynamic> jsonMap = json.decode(jsonString);
      _localizedStrings = jsonMap.map((key, value) => MapEntry(key, value.toString()));
    } catch (e) {
      print('Error loading localization: $e');
    }
  }

  String getString(String key, {Map<String, String>? args}) {
    String? value = _localizedStrings[key];
    if (value == null) return key;

    if (args != null) {
      args.forEach((k, v) {
        value = value!.replaceAll('{$k}', v);
      });
    }
    return value!;
  }
}
