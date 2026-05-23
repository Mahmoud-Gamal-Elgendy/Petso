import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:petso/src/core/utils/cache_helper.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(_loadThemeMode());

  static const _themeKey = 'theme_mode';

  static ThemeMode _loadThemeMode() {
    final value = CacheHelper.getData(key: _themeKey);
    return value == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> toggleTheme() async {
    final nextMode = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    emit(nextMode);
    await CacheHelper.saveData(
      key: _themeKey,
      value: nextMode == ThemeMode.dark ? 'dark' : 'light',
    );
  }
}
