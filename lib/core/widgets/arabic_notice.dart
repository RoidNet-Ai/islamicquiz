import 'package:material_ui/material_ui.dart';

import '../questions.dart';
import '../strings.dart';
import '../translations_en.dart';

/// The one notice, opened from the category list and from a question that
/// carries no English. Both call this, so the numbers can never disagree.
Future<void> showArabicNotice(BuildContext context, S s) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(
      s.t('arabic_notice_title'),
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.35),
    ),
    content: Text(
      s
          .t('arabic_notice_body')
          .replaceAll(
            '{n}',
            s.digits(allQuestions.length - translationsEn.length),
          )
          .replaceAll('{total}', s.digits(allQuestions.length)),
      style: const TextStyle(fontSize: 18, height: 1.6, fontWeight: FontWeight.w600),
    ),
    actions: [
      TextButton(
        key: const Key('arabic_notice_dismiss'),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(
          s.t('arabic_notice_ok'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
    ],
  ),
);

/// The Arabic-only line, wherever the app says it: above the categories on the
/// play hub, on the first launch, and in settings. It shows the counted numbers
/// and opens the full explanation, so the three places can never disagree.
class ArabicNoticeCard extends StatelessWidget {
  const ArabicNoticeCard({
    super.key,
    required this.s,
    required this.translated,
    required this.total,
  });
  final S s;
  final int translated, total;

  @override
  Widget build(BuildContext context) {
    final unrendered = total - translated;
    // The line counts what is Arabic only; the body counts what carries
    // English. Both are counted here, neither is written down.
    String fill(String text, {required int n}) => text
        .replaceAll('{n}', s.digits(n))
        .replaceAll('{total}', s.digits(total));
    return Material(
      color: const Color(0xFFFFF6DE),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const Key('arabic_notice'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => showArabicNotice(context, s),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              const Icon(Icons.translate, size: 24, color: Color(0xFF76551D)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  fill(s.t('arabic_notice_line'), n: unrendered),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(
                    height: 1.45,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(s.rtl ? Icons.chevron_left : Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
