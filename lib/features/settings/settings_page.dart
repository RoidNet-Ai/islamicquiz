import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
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
  const RoidnetSettingsPage({super.key, this.pro, this.onOpenPaywall});

  /// Pro state from billing, when the caller has it (the app router).
  /// Null in standalone tests: the Pro tile is then omitted rather than
  /// guessing a purchase state.
  final bool? pro;
  final VoidCallback? onOpenPaywall;

  @override
  Widget build(BuildContext context) {
    final code = Localizations.localeOf(context).languageCode;
    final s = S(code);
    return Scaffold(
      appBar: AppBar(title: Text(_settingsTitle[code] ?? _settingsTitle['en']!)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // The same line as the play hub and the first launch: a reader who
          // lands here instead of on the quiz still learns what language the
          // questions are in before they start one.
          ArabicNoticeCard(
            s: s,
            translated: translationsEn.length,
            total: allQuestions.length,
          ),
          const SizedBox(height: 12),
          if (onOpenPaywall != null) ...[
            Card(
              child: ListTile(
                key: const Key('settings_pro'),
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(s.t('pro_open')),
                subtitle: Text(s.t(pro == true ? 'pro_active' : 'pro_sub')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onOpenPaywall,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: ListTile(
              key: const Key('settings_phone'),
              leading: const Icon(Icons.phone_outlined),
              title: Text(s.t('contact_phone')),
              subtitle: Text(
                s.numberIdentifier(AppConfig.storeContactPhone),
                textDirection: TextDirection.ltr,
              ),
              onTap: () async {
                try {
                  await launchUrl(
                    Uri.parse('tel:${AppConfig.storeContactPhone}'),
                  );
                } catch (_) {}
              },
            ),
          ),
          const SizedBox(height: 12),
          const RoidnetSettingsSection(),
        ],
      ),
    );
  }
}
