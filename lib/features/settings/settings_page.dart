import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/questions.dart';
import '../../core/strings.dart';
import '../../core/translations_en.dart';
import '../../core/widgets/arabic_notice.dart';
import '../../core/ads/banner_ad_bar.dart';
import '../../core/widgets/islamic_art.dart';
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
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
      appBar: AppBar(title: Text(_settingsTitle[code] ?? _settingsTitle['en']!)),
      // Banner fully above the slim bottom bar, collapsing on
      // no-fill or for Pro (owner rule 2026-12-15).
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BannerAdBar(enabled: pro != true),
          SlimBottomBar(
            labels: [
              s.t('tab_home'),
              s.t('tab_categories'),
              s.t('tab_daily'),
              s.t('settings'),
            ],
            selected: 3,
            onTap: (i) {
              switch (i) {
                case 0:
                  context.go('/');
                case 1:
                  context.go('/categories');
                case 2:
                  context.go('/daily');
                case 3:
                  break;
              }
            },
          ),
        ],
      ),
      body: PatternBackground(
        child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          MosqueArchHeader(
            title: _settingsTitle[code] ?? _settingsTitle['en']!,
            subtitle: s.t('hub_caption'),
            height: 150,
          ),
          const SizedBox(height: 14),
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
                leading: const Icon(Icons.workspace_premium_rounded, size: 30),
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
              key: const Key('settings_whatsapp'),
              leading: const Icon(Icons.chat_rounded, size: 30),
              title: Text(s.t('contact_whatsapp')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () async {
                try {
                  await launchUrl(
                    Uri.parse(AppConfig.getWhatsappUrl(code)),
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {}
              },
            ),
          ),
          const SizedBox(height: 12),
          const RoidnetSettingsSection(),
          ],
        ),
        ),
      ),
      ),
    );
  }
}
