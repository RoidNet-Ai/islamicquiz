import 'package:material_ui/material_ui.dart';

import '../../core/questions.dart';
import '../../core/strings.dart';
import '../../core/translations_en.dart';
import '../../core/widgets/arabic_notice.dart';
import '../../core/widgets/roidnet_settings_section.dart';

const Map<String, String> _settingsTitle = {
  'en': 'Settings',
  'ar': 'الإعدادات',
  'tr': 'Ayarlar',
};

class RoidnetSettingsPage extends StatelessWidget {
  const RoidnetSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(_settingsTitle[code] ?? _settingsTitle['en']!)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // The same line as the play hub and the first launch: a reader who
          // lands here instead of on the quiz still learns what language the
          // questions are in before they start one.
          ArabicNoticeCard(
            s: S(code),
            translated: translationsEn.length,
            total: allQuestions.length,
          ),
          const SizedBox(height: 12),
          const RoidnetSettingsSection(),
        ],
      ),
    );
  }
}
