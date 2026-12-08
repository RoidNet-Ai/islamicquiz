import 'package:material_ui/material_ui.dart';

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
          const RoidnetSettingsSection(),
        ],
      ),
    );
  }
}
