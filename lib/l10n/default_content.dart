import 'package:flutter/foundation.dart';

import '../models/task_item.dart';
import 'app_localizations.dart';

// These are the IDs and exact titles shipped before localization. User-created
// records use timestamp IDs. Compare both fields so edits keep their own text.
const defaultTaskTitles = {
  '1': "Bizi Google Play'de değerlendir",
  '2': 'Zamanlayıcımızı kullanarak odaklan',
  '3': 'Avatarlarının seviyesini yükselt',
  '4': 'Pozitif kal ve sevdiklerine onları sevdiğini söyle :)',
};

const defaultHabitTitles = {
  '1': 'Hedeflerim Doğrultusunda çalıştım',
  '2': 'Beslenme düzenime uydum',
  '3': '2+ Litre su içttim',
  '4': 'Günlük yazdım',
  '5': 'Spor yaptım',
};

String localizedTaskTitle(TaskItem task, AppLocalizations l10n) {
  final isPreviousIosDefault = task.id == '1' &&
      task.title == "Bizi App Store'da Değerlendir";
  if (task.hasCustomTitle ||
      (defaultTaskTitles[task.id] != task.title && !isPreviousIosDefault)) {
    return task.title;
  }
  return switch (task.id) {
    '1' =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
          ? l10n.rateAppStore
          : l10n.rateGooglePlay,
    '2' => l10n.focusTask,
    '3' => l10n.levelAvatarTask,
    '4' => l10n.stayPositiveTask,
    _ => task.title,
  };
}

String localizedHabitTitle(String id, String title, AppLocalizations l10n) {
  if (defaultHabitTitles[id] != title) return title;
  return switch (id) {
    '1' => l10n.goalHabit,
    '2' => l10n.nutritionHabit,
    '3' => l10n.waterHabit,
    '4' => l10n.journalHabit,
    '5' => l10n.exerciseHabit,
    _ => title,
  };
}
