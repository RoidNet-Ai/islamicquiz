// AR (primary) + EN UI strings.
class S {
  S(this.code);
  final String code;
  bool get rtl => code == 'ar';

  static const _ar = {
    'tab_guide': 'الدليل',
    'whats_new': 'ما الجديد',
    'wn1': '٢٦٠٠ سؤال أصلي في ست فئات وثلاثة مستويات.',
    'wn2': 'تحدي يومي جديد كل يوم من كل الفئات.',
    'wn3': 'تحدي ثنائي للعب مع صديق على نفس الجهاز.',
    'app_name': 'أسئلة دينية',
    'tab_play': 'العب',
    'tab_daily': 'تحدي اليوم',
    'tab_duel': 'تحدي ثنائي',
    'choose_cat': 'اختر الفئة',
    'choose_level': 'اختر المستوى',
    'anbiya': 'الأنبياء',
    'quran': 'القرآن الكريم',
    'sira': 'السيرة النبوية',
    'fiqh': 'الفقه',
    'aqida': 'العقيدة',
    'akhlaq': 'الأخلاق',
    'easy': 'سهل',
    'medium': 'متوسط',
    'hard': 'صعب',
    'score': 'النتيجة',
    'next': 'التالي',
    'finish': 'النتيجة النهائية',
    'explanation': 'الشرح',
    'restart': 'إعادة',
    'review_mistakes': 'مراجعة الأخطاء',
    'mistakes_count': 'أخطاء',
    'player1': 'اللاعب ١',
    'player2': 'اللاعب ٢',
    'turn_of': 'الدور على',
    'wins': 'فاز',
    'draw': 'تعادل',
    'daily_intro': 'عشرة أسئلة جديدة كل يوم من كل الفئات',
    'questions_count': 'سؤالا',
  };
  static const _en = {
    'tab_guide': 'Guide',
    'whats_new': "What's new",
    'wn1': '2,600 original questions across six categories and three levels.',
    'wn2': 'A fresh daily challenge every day from all categories.',
    'wn3': 'A two-player duel on the same device.',
    'app_name': 'Islamic Quiz',
    'tab_play': 'Play',
    'tab_daily': 'Daily',
    'tab_duel': 'Duel',
    'choose_cat': 'Choose a category',
    'choose_level': 'Choose a level',
    'anbiya': 'Prophets',
    'quran': 'Quran',
    'sira': 'Sira',
    'fiqh': 'Fiqh',
    'aqida': 'Aqida',
    'akhlaq': 'Manners',
    'easy': 'Easy',
    'medium': 'Medium',
    'hard': 'Hard',
    'score': 'Score',
    'next': 'Next',
    'finish': 'Final score',
    'explanation': 'Explanation',
    'restart': 'Restart',
    'review_mistakes': 'Review mistakes',
    'mistakes_count': 'Mistakes',
    'player1': 'Player 1',
    'player2': 'Player 2',
    'turn_of': 'Turn of',
    'wins': 'wins',
    'draw': 'Draw',
    'daily_intro': 'Ten new questions every day from all categories',
    'questions_count': 'questions',
  };

  /// Raw locale tables, exposed for tests so coverage checks bypass the
  /// English fallback in [t].
  static Map<String, Map<String, String>> get debugTable => {'ar': _ar, 'en': _en};

  String t(String k) => (code == 'ar' ? _ar : _en)[k] ?? _en[k] ?? k;
}
