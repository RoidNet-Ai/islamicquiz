/// What's new and a short study guide. Original app-usage content only.
class GuideEntry {
  const GuideEntry(this.titleAr, this.titleEn, this.bodyAr, this.bodyEn);
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
}

const guideSections = <GuideEntry>[
  GuideEntry(
    'كيف تستخدم التطبيق',
    'How to use this app',
    'اختر فئة ثم أجب عن عشرة أسئلة. اقرأ الشرح والمصدر بعد كل إجابة.',
    'Choose a category, then answer ten questions. Read the explanation and source after each answer.',
  ),
  GuideEntry(
    'جلسات قصيرة يومية',
    'Short daily sessions',
    'عشر دقائق كل يوم تثبت المعلومات أفضل من جلسة طويلة مرة واحدة في الأسبوع. استخدم تحدي اليوم كعادة ثابتة.',
    'Ten minutes every day fixes knowledge better than one long weekly session. Use the daily challenge as a steady habit.',
  ),
  GuideEntry(
    'فئة واحدة في كل مرة',
    'One category at a time',
    'ركز على فئة واحدة حتى تتقنها قبل الانتقال إلى غيرها، فالتشتت بين الفئات يبطئ التقدم.',
    'Focus on one category until you master it before moving on; switching between categories slows progress.',
  ),
  GuideEntry(
    'راجع أخطاءك',
    'Review your mistakes',
    'الأخطاء هي أسرع طريق للتعلم. أعد حل الأسئلة التي أخطأت فيها حتى تتوقف عن تكرارها.',
    'Mistakes are the fastest way to learn. Re-answer the questions you missed until you stop repeating them.',
  ),
  GuideEntry(
    'تحدَّ نفسك',
    'Challenge yourself',
    'عندما تشعر بالجاهزية، جرّب التحدي الثنائي مع صديق لقياس تقدمك تحت ضغط.',
    'When you feel ready, try a two-player duel with a friend to measure your progress under pressure.',
  ),
];
