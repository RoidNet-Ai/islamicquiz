// AR (primary) + EN UI strings.
class S {
  S(this.code);
  final String code;
  bool get rtl => code == 'ar';

  String digits(int n) => numerals('$n');

  /// Phone and build identifiers retain left-to-right character order.
  /// Digits are Latin (0-9) in every language, Arabic UI included
  /// (owner rule 2026-12-15: never Arabic-Indic digits).
  String numberIdentifier(String value) =>
      rtl ? '\u202D${numerals(value)}\u202C' : value;

  String fraction(int current, int total, {bool spaced = false}) => rtl
      ? '${digits(current)} من ${digits(total)}'
      : spaced
      ? '$current / $total'
      : '$current/$total';

  /// Arabic counts a noun in different forms: one, two, three to ten, and
  /// eleven and up. A number concatenated with one fixed noun is wrong at most
  /// values, so every counted noun asks for the form it needs.
  String countLabel(int n, String key) {
    final raw = t('${key}_${_countForm(n)}');
    return raw.replaceAll('{n}', digits(n));
  }

  String _countForm(int n) {
    if (!rtl) return n == 1 ? 'one' : 'many';
    if (n == 1) return 'one';
    if (n == 2) return 'two';
    final lastTwo = n % 100;
    if (lastTwo >= 3 && lastTwo <= 10) return 'few';
    return 'many';
  }

  /// Latin digits only, in every language. Any Arabic-Indic or Eastern
  /// Arabic digit that reaches the UI (store price strings, content,
  /// locale formatting) is folded to 0-9 here; nothing may render
  /// Arabic-Indic digits. No locale NumberFormat is used anywhere.
  String numerals(String value, {bool decimal = false}) {
    return value.replaceAllMapped(RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'), (
      m,
    ) {
      final code = m[0]!.codeUnitAt(0);
      final digit = code >= 0x06F0 ? code - 0x06F0 : code - 0x0660;
      return '$digit';
    });
  }

  static const _ar = {
    'hub_title': 'تعلّم وتذكّر',
    'hub_caption': 'راجع معلوماتك الدينية، واقرأ مصدر كل إجابة.',
    'arabic_notice_title': 'بعض الأسئلة بالعربية وحدها',
    'arabic_notice_body':
        '{n} من {total} سؤالًا بالعربية وحدها، والباقي يحمل ترجمة إنجليزية اليوم. الأسئلة العربية وحدها تبقى بالعربية لأن جوابها نص قرآني أو كلمة منه.',
    'questions_arabic_and_english': 'بالعربية والإنجليزية',
    'arabic_notice_ok': 'فهمت',
    'arabic_notice_line': '{n} من {total} سؤالًا بالعربية وحدها',
    'questions_in_arabic': 'الأسئلة بالعربية',
    'hub_round': 'جولة من عشرة أسئلة',
    'hub_round_sub': 'اختر فئة، وأجب عن سؤال واحد في كل مرة.',
    'hub_start': 'ابدأ جولة',
    'hub_categories_one': 'فئة واحدة',
    'hub_categories_two': 'فئتان',
    'hub_categories_few': '{n} فئات',
    'hub_categories_many': '{n} فئة',
    'hub_questions_one': 'سؤال موثّق واحد',
    'hub_questions_two': 'سؤالان موثّقان',
    'hub_questions_few': '{n} أسئلة موثّقة',
    'hub_questions_many': '{n} سؤالًا موثّقًا',
    'correct_answer': 'الإجابة الصحيحة',
    'wrong_answer': 'إجابة خاطئة',

    'settings': 'الإعدادات',
    'menu': 'خيارات الاختبار',
    'next_round': 'الجولة التالية',
    'disclaimer': 'هذا الاختبار للتعلّم والمراجعة، وليس للفتوى. في مسائل العبادات والأحكام الخاصة بحالتك، اسأل أهل العلم المؤهلين.',

    'tab_guide': 'الدليل',
    'whats_new': 'ما الجديد',
    'wn1': 'المصدر مذكور بعد كل إجابة.',
    'wn2': 'تحدي يومي جديد كل يوم من كل الفئات.',
    'wn3': 'تحدي ثنائي للعب مع صديق على نفس الجهاز.',
    'app_name': 'أسئلة دينية',
    'reminder_title': 'تذكير يومي',
    'reminder_sub': 'اختياري. يُطلب إذن الإشعارات عند تفعيله.',
    'reminder_time': 'وقت التذكير',
    'reminder_body': 'بعض الأسئلة في انتظارك اليوم.',
    'reminder_notif': 'حان وقت الأسئلة',
    'reminder_channel': 'تذكيرات الأسئلة',
    'reminder_denied': 'الإشعارات غير مسموحة، لذلك يبقى التذكير متوقفًا.',
    'source_link_1': 'اقرأ المصدر الأول',
    'source_link_2': 'اقرأ المصدر الثاني',
    'source_link_3': 'اقرأ المصدر الثالث',
    'source_link_4': 'اقرأ المصدر الرابع',
    'reminder_preview': 'معاينة الإشعار',
    'reminder_note': 'يصلك تذكير واحد في اليوم، ويمكنك إيقافه في أي وقت.',
    'tab_play': 'العب',
    'tab_home': 'الرئيسية',
    'tab_categories': 'الفئات',
    'home_categories': 'اختر فئة وابدأ',
    'home_rewarded_sub': 'افتح أسئلة إضافية مجانًا',
    'home_duel_sub': 'العب مع صديق على نفس الجهاز',
    'home_daily_sub': 'عشرة أسئلة جديدة كل يوم',
    'tab_daily': 'تحدي اليوم',
    'tab_duel': 'تحدي ثنائي',
    'choose_cat': 'اختر الفئة',
    'choose_level': 'اختر المستوى',
    'anbiya': 'الأنبياء',
    'quran': 'القرآن الكريم',
    'quran_text_credit': 'مصدر نصّ القرآن',
    'quran_text_credit_body': 'النصّ الإملائي من مشروع تنزيل، بعد مطابقته بنصّ مصحف المدينة برواية حفص.',
    'quran_text_credit_link': 'مشروع تنزيل',
    'sira': 'السيرة النبوية',
    'fiqh': 'الفقه',
    'aqida': 'العقيدة',
    'akhlaq': 'الأخلاق',
    'easy': 'سهل',
    'medium': 'متوسط',
    'hard': 'صعب',
    'score': 'النتيجة',
    'question': 'السؤال',
    'next': 'التالي',
    'finish': 'النتيجة النهائية',
    'explanation': 'الشرح',
    'read_source': 'اقرأ المصدر',
    'source_unavailable': 'تعذّر فتح الرابط. يبقى مرجع الإجابة معروضًا.',
    'restart': 'إعادة',
    'review_mistakes': 'مراجعة الأخطاء',
    'review_mistakes_one': 'راجع خطأً واحدًا',
    'review_mistakes_two': 'راجع الخطأين',
    'review_mistakes_few': 'راجع {n} أخطاء',
    'review_mistakes_many': 'راجع {n} خطأً',
    'review_round': 'جولة مراجعة: أكملت أسئلة هذه الفئة',
    'mistakes_count': 'أخطاء',
    'player1': 'اللاعب الأول',
    'player2': 'اللاعب الثاني',
    'turn_of': 'الدور على',
    'wins': 'فاز',
    'draw': 'تعادل',
    'daily_intro': 'عشرة أسئلة للمراجعة اليومية',
    'questions_count_one': 'سؤال واحد',
    'questions_count_two': 'سؤالان',
    'questions_count_few': '{n} أسئلة',
    'questions_count_many': '{n} سؤالًا',
    'pro_title': 'النسخة الكاملة',
    'pro_sub': 'افتح كل الأسئلة وتابع التعلم دون حدود.',
    'pro_benefit_all': 'كل الأسئلة في الفئات الست مع الشرح والمصدر',
    'pro_benefit_ads': 'إزالة كل الإعلانات',
    'pro_benefit_daily': 'تحدي اليوم والتحدي الثنائي من بنك الأسئلة الكامل',
    'plan_pro_weekly': 'أسبوعي',
    'plan_pro_monthly': 'شهري',
    'plan_pro_yearly': 'سنوي',
    'plan_pro_lifetime': 'مدى الحياة',
    'plan_pro_yearly_discount': 'سنوي مخفّض',
    'plan_pro_lifetime_discount': 'مدى الحياة مخفّض',
    'discount_title': 'عرض خاص لك',
    'discount_sub': 'قبل أن تذهب: نفس النسخة الكاملة بسعر أقل، لفترة محدودة.',
    'ad_label': 'إعلان',
    'paywall_unavailable': 'الشراء غير متاح حاليًا. الأسئلة المجانية مفتوحة، وحاول لاحقًا.',
    'paywall_loading': 'جارٍ تحميل الخطط...',
    'restore_purchases': 'استعادة المشتريات',
    'restore_done': 'تمت استعادة النسخة الكاملة.',
    'restore_none': 'لم نجد شراءً سابقًا لهذا الحساب.',
    'purchase_failed': 'تعذّر إتمام الشراء. لم يُخصم شيء، وحاول مرة أخرى.',
    'purchase_confirming': 'تمّ الشراء. نؤكّد التفعيل الآن، وسيُفتح كل المحتوى خلال لحظة.',
    'pro_active': 'النسخة الكاملة مفعّلة',
    'pro_open': 'النسخة الكاملة',
    'menu_pro': 'النسخة الكاملة',
    'contact_whatsapp': 'تواصل معنا عبر واتساب',
    'paywall_privacy': 'سياسة الخصوصية',
    'paywall_terms': 'شروط الاستخدام (EULA)',
    'paywall_close': 'إغلاق',
    'locked_title': 'أسئلة مقفلة',
    'locked_body': 'المفتوح الآن {free} من {total} سؤالًا في هذه الفئة، و{locked} مقفل.',
    'free_locked_counts': 'المجاني: {free} · المقفل: {locked}',
    'unlock_rewarded': 'شاهد إعلانًا وافتح {n} أسئلة',
    'unlock_pro': 'افتح الكل بالنسخة الكاملة',
    'rewarded_unavailable': 'الإعلان غير متاح الآن. لم يُفتح شيء، وحاول لاحقًا.',
    'rewarded_done': 'فُتحت {n} أسئلة إضافية في هذه الفئة.',
    'locked_entry': 'الأسئلة المقفلة في هذه الفئة',
  };
  static const _en = {
    'hub_title': 'Learn and review',
    'hub_caption': 'Test what you know and read the source behind each answer.',
    'arabic_notice_title': 'Some questions are in Arabic only',
    'arabic_notice_body':
        '{n} of {total} questions are Arabic only, and the rest carry English today. The Arabic-only ones stay Arabic because their answer is a verse or a word of one.',
    'questions_arabic_and_english': 'Arabic + English',
    'arabic_notice_ok': 'Got it',
    'arabic_notice_line': '{n} of {total} questions are Arabic only',
    'questions_in_arabic': 'Questions in Arabic',
    'hub_round': 'A ten-question round',
    'hub_round_sub': 'Choose a category, then take one question at a time.',
    'hub_start': 'Start a round',
    'hub_categories_one': '{n} category',
    'hub_categories_two': '{n} categories',
    'hub_categories_few': '{n} categories',
    'hub_categories_many': '{n} categories',
    'hub_questions_one': '{n} sourced question',
    'hub_questions_two': '{n} sourced questions',
    'hub_questions_few': '{n} sourced questions',
    'hub_questions_many': '{n} sourced questions',
    'correct_answer': 'Correct answer',
    'wrong_answer': 'Incorrect answer',

    'settings': 'Settings',
    'menu': 'Quiz options',
    'next_round': 'Next round',
    'disclaimer': 'This quiz is for learning and review, not a source of fatwas. For religious rulings about your situation, consult a qualified scholar.',

    'tab_guide': 'Guide',
    'whats_new': "What's new",
    'wn1': 'Each answer shows its source.',
    'wn2': 'A fresh daily challenge every day from all categories.',
    'wn3': 'A two-player duel on the same device.',
    'app_name': 'Islamic Quiz',
    'reminder_title': 'Daily reminder',
    'reminder_sub':
        'Optional. Asks for notification permission when you turn it on.',
    'reminder_time': 'Reminder time',
    'reminder_body': 'A few questions are waiting for you today.',
    'reminder_notif': 'Quiz time',
    'reminder_channel': 'Quiz reminders',
    'reminder_denied':
        'Notifications are not allowed, so the reminder stays off.',
    'source_link_1': 'Read source 1',
    'source_link_2': 'Read source 2',
    'source_link_3': 'Read source 3',
    'source_link_4': 'Read source 4',
    'reminder_preview': 'Notification preview',
    'reminder_note': 'One reminder a day; you can turn it off anytime.',
    'tab_play': 'Play',
    'tab_home': 'Home',
    'tab_categories': 'Categories',
    'home_categories': 'Pick a category and start',
    'home_rewarded_sub': 'Open more questions for free',
    'home_duel_sub': 'Play with a friend on this device',
    'home_daily_sub': 'Ten new questions every day',
    'tab_daily': 'Daily',
    'tab_duel': 'Duel',
    'choose_cat': 'Choose a category',
    'choose_level': 'Choose a level',
    'anbiya': 'Prophets',
    'quran': 'Quran',
    'quran_text_credit': 'Quran text source',
    'quran_text_credit_body': 'The plain-script text is from the Tanzil Project, checked against the Madinah Mushaf in the Hafs narration.',
    'quran_text_credit_link': 'Tanzil Project',
    'sira': 'Sira',
    'fiqh': 'Fiqh',
    'aqida': 'Aqida',
    'akhlaq': 'Manners',
    'easy': 'Easy',
    'medium': 'Medium',
    'hard': 'Hard',
    'score': 'Score',
    'question': 'Question',
    'next': 'Next',
    'finish': 'Final score',
    'explanation': 'Explanation',
    'read_source': 'Read source',
    'source_unavailable':
        'Could not open the link. The citation is still shown.',
    'restart': 'Restart',
    'review_mistakes': 'Review mistakes',
    'review_mistakes_one': 'Review {n} mistake',
    'review_mistakes_two': 'Review {n} mistakes',
    'review_mistakes_few': 'Review {n} mistakes',
    'review_mistakes_many': 'Review {n} mistakes',
    'review_round': 'Review round: you have answered every question here',
    'mistakes_count': 'Mistakes',
    'player1': 'Player 1',
    'player2': 'Player 2',
    'turn_of': 'Turn of',
    'wins': 'wins',
    'draw': 'Draw',
    'daily_intro': 'Ten questions for daily review',
    'questions_count_one': '{n} question',
    'questions_count_two': '{n} questions',
    'questions_count_few': '{n} questions',
    'questions_count_many': '{n} questions',
    'pro_title': 'Full version',
    'pro_sub': 'Unlock every question and keep learning without limits.',
    'pro_benefit_all': 'Every question in all six categories, with explanation and source',
    'pro_benefit_ads': 'Remove all ads',
    'pro_benefit_daily': 'Daily challenge and duel from the full question bank',
    'plan_pro_weekly': 'Weekly',
    'plan_pro_monthly': 'Monthly',
    'plan_pro_yearly': 'Yearly',
    'plan_pro_lifetime': 'Lifetime',
    'plan_pro_yearly_discount': 'Yearly (discount)',
    'plan_pro_lifetime_discount': 'Lifetime (discount)',
    'discount_title': 'A special offer for you',
    'discount_sub':
        'Before you go: the same full version for less, for a limited time.',
    'ad_label': 'Ad',
    'paywall_unavailable': 'Purchases are not available right now. The free questions stay open; try again later.',
    'paywall_loading': 'Loading plans...',
    'restore_purchases': 'Restore purchases',
    'restore_done': 'Your full version was restored.',
    'restore_none': 'No previous purchase was found for this account.',
    'purchase_failed': 'The purchase could not be completed. Nothing was charged; try again.',
    'purchase_confirming': 'Your purchase went through. We are confirming it; the full content opens in a moment.',
    'pro_active': 'Full version is active',
    'pro_open': 'Full version',
    'menu_pro': 'Full version',
    'contact_whatsapp': 'Contact us on WhatsApp',
    'paywall_privacy': 'Privacy Policy',
    'paywall_terms': 'Terms of Use (EULA)',
    'paywall_close': 'Close',
    'locked_title': 'Locked questions',
    'locked_body': '{free} of {total} questions in this category are open now, and {locked} are locked.',
    'free_locked_counts': 'Free: {free} · Locked: {locked}',
    'unlock_rewarded': 'Watch an ad, unlock {n} questions',
    'unlock_pro': 'Unlock everything with the full version',
    'rewarded_unavailable': 'The ad is not available right now. Nothing was unlocked; try again later.',
    'rewarded_done': '{n} more questions opened in this category.',
    'locked_entry': 'Locked questions in this category',
  };

  /// Raw locale tables, exposed for tests so coverage checks bypass the
  /// English fallback in [t].
  static Map<String, Map<String, String>> get debugTable => {
    'ar': _ar,
    'en': _en,
  };

  String t(String k) => (code == 'ar' ? _ar : _en)[k] ?? _en[k] ?? k;
}
