import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'core/questions.dart';
import 'core/round_progress.dart';
import 'core/strings.dart';
import 'core/translations_en.dart';
import 'core/guide.dart';
import 'reminder_tile.dart';

import 'features/settings/settings_page.dart';

void main() => runApp(const App());

class App extends StatefulWidget {
  const App({super.key});
  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  String _lang = 'ar';
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'أسئلة دينية',
    debugShowCheckedModeBanner: false,
    locale: Locale(_lang),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: quizTheme(arabic: _lang == 'ar'),
    home: Home(lang: _lang, onLang: (l) => setState(() => _lang = l)),
  );
}

class Home extends StatefulWidget {
  const Home({super.key, required this.lang, required this.onLang});
  final String lang;
  final ValueChanged<String> onLang;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);
    void open(Widget page, String title) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SafeArea(child: page),
          ),
        ),
      ),
    );
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          // Large accessibility text used to push the toolbar wider than a
          // small phone, clipping the app name. Shrink it instead.
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(s.t('app_name')),
          ),
          actions: [
            PopupMenuButton<int>(
              tooltip: s.t('menu'),
              onSelected: (value) {
                switch (value) {
                  case 0:
                    open(DailyPage(s: s), s.t('tab_daily'));
                  case 1:
                    open(DuelPage(s: s), s.t('tab_duel'));
                  case 2:
                    open(GuidePage(s: s), s.t('tab_guide'));
                  case 3:
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RoidnetSettingsPage(),
                      ),
                    );
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 0, child: Text(s.t('tab_daily'))),
                PopupMenuItem(value: 1, child: Text(s.t('tab_duel'))),
                PopupMenuItem(value: 2, child: Text(s.t('tab_guide'))),
                PopupMenuItem(value: 3, child: Text(s.t('settings'))),
              ],
            ),
            IconButton(
              key: const Key('reminder_button'),
              icon: const Icon(Icons.notifications_outlined),
              tooltip: s.t('reminder_title'),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => Directionality(
                  textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: SafeArea(child: ReminderTile(lang: widget.lang)),
                ),
              ),
            ),
            IconButton(
              key: const Key('language_button'),
              icon: const Icon(Icons.translate),
              tooltip: widget.lang == 'ar' ? 'الإنجليزية' : 'العربية',
              onPressed: () => widget.onLang(widget.lang == 'ar' ? 'en' : 'ar'),
            ),
          ],
        ),
        body: SafeArea(
          child: _QuizHub(
            s: s,
            onStart: () => open(PlayPage(s: s), s.t('choose_cat')),
            onDaily: () => open(DailyPage(s: s), s.t('tab_daily')),
          ),
        ),
      ),
    );
  }
}

const _emerald = Color(0xFF084638);
const _paper = Color(0xFFFAF7EE);
const _gold = Color(0xFFE6C57F);

ThemeData quizTheme({required bool arabic}) => ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: _emerald).copyWith(
    primary: _emerald,
    secondary: const Color(0xFF76551D),
    surface: _paper,
  ),
  useMaterial3: true,
  // A face the app carries, in both languages: the system face differs per
  // device, and one that lacks a glyph the app emits draws a box.
  fontFamily: arabic ? 'Almarai' : 'Noto Sans',
  fontFamilyFallback: const ['Almarai', 'Noto Sans'],
  cardTheme: const CardThemeData(elevation: 0),
);

const _arabicStyle = TextStyle(fontFamily: 'Almarai');

class _QuestionFeedback extends StatelessWidget {
  const _QuestionFeedback({
    required this.question,
    required this.strings,
    this.en,
  });

  final Q question;
  final S strings;
  final QEn? en;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(strings.t('explanation')),
      Text(question.why, style: _arabicStyle, textDirection: TextDirection.rtl),
      if (en != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            en!.why,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
      const SizedBox(height: 8),
      Text(strings.rtl ? question.sourceAr : question.sourceEn),
      for (var i = 0; i < question.sourceLinks.length; i++)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(Icons.open_in_new, size: 18),
            label: Text(
              // A bare ١ after a word reads as an alef, and a counted
              // position reads better as an ordinal anyway.
              question.sourceLinks.length == 1
                  ? strings.t('read_source')
                  : i < 4
                  ? strings.t('source_link_${i + 1}')
                  : '${strings.t('read_source')} (${strings.digits(i + 1)})',
            ),
            onPressed: () async {
              bool opened = false;
              try {
                opened = await launchUrl(
                  Uri.parse(question.sourceLinks[i]),
                  mode: LaunchMode.externalApplication,
                );
              } catch (_) {
                // The source text and locator remain visible offline.
              }
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(strings.t('source_unavailable'))),
                );
              }
            },
          ),
        ),
    ],
  );
}

/// A labeled count in one RTL-safe line. Score and progress are separate.
class RoundCount extends StatelessWidget {
  const RoundCount({
    super.key,
    required this.strings,
    required this.label,
    required this.current,
    required this.total,
    this.result = false,
    this.suffix,
  });
  final S strings;
  final String label;
  final int current, total;
  final bool result;

  /// A short note on the same line. It costs no height, which matters on a
  /// 320x568 screen where an extra line pushes the pinned Next off the bottom.
  final String? suffix;

  @override
  Widget build(BuildContext context) => Text(
    '${strings.t(label)}: ${strings.fraction(current, total, spaced: result)}'
    '${suffix == null ? '' : ' · $suffix'}',
    textDirection: strings.rtl ? TextDirection.rtl : TextDirection.ltr,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: result
        ? const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)
        : null,
  );
}

/// Shared quiz session widget: runs through [qs], shows explanations,
/// reports score via [onDone].
class QuizSession extends StatefulWidget {
  const QuizSession({
    super.key,
    required this.s,
    required this.qs,
    required this.onDone,
    this.label,
    this.doneLabel,
    this.contextLabel,
    this.onRoundComplete,
  });
  final S s;
  final List<Q> qs;
  /// What this round was: the category name, or today's round. The result
  /// screen says it back, so a result never arrives without its subject.
  final String? contextLabel;
  final void Function(int score, int total) onDone;
  final String? label;
  final String? doneLabel;
  final VoidCallback? onRoundComplete;

  @override
  State<QuizSession> createState() => _QuizSessionState();
}

class _QuizSessionState extends State<QuizSession> {
  late List<Q> _qs = widget.qs;
  final _missed = <Q>[];
  final _scroll = ScrollController();
  final _feedbackKey = GlobalKey();
  final _lastOptionKey = GlobalKey();
  int _i = 0, _score = 0;
  int? _picked;
  bool _reviewing = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _next() {
    setState(() {
      _i++;
      _picked = null;
    });
    if (!_reviewing && _i == _qs.length) {
      widget.onRoundComplete?.call();
    }
  }

  /// After an answer, bring the explanation up as far as the last answer allows:
  /// the player wants to see which option they got wrong, and the explanation
  /// below it, without losing either.
  void _revealExplanation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card =
          _feedbackKey.currentContext?.findRenderObject() as RenderBox?;
      final last =
          _lastOptionKey.currentContext?.findRenderObject() as RenderBox?;
      if (card == null || !_scroll.hasClients) return;
      final position = _scroll.position;
      final viewport = RenderAbstractViewport.of(card);
      // Scroll only if the whole explanation fits while the answered options
      // stay on screen. A card sliced by the bottom edge is worse than one that
      // is plainly below the fold.
      final toCardBottom = viewport.getOffsetToReveal(card, 1.0).offset;
      final cardBottom = card.localToGlobal(Offset.zero).dy + card.size.height;
      final viewportBottom =
          position.context.storageContext.size!.height + position.pixels;
      if (cardBottom <= viewportBottom) return;
      if (last != null) {
        // Scroll only when the whole card can come up while the answered
        // options stay whole. Otherwise leave everything where it is: a card
        // sliced by an edge is worse than one plainly below the fold.
        final keepLastOption = viewport.getOffsetToReveal(last, 1.0).offset;
        if (keepLastOption < toCardBottom) return;
      }
      final target = toCardBottom.clamp(
        position.pixels,
        position.maxScrollExtent,
      );
      if (target > position.pixels) {
        _scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _startReview() => setState(() {
    _qs = List.of(_missed);
    _missed.clear();
    _i = 0;
    _score = 0;
    _picked = null;
    _reviewing = true;
  });

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_i >= _qs.length) {
      // A result is a moment, so the score stays centred; the actions are
      // full-width bars like every other primary action in the app.
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              RoundCount(
                strings: s,
                label: 'finish',
                current: _score,
                total: _qs.length,
                result: true,
              ),
              if (widget.contextLabel != null) ...[
                const SizedBox(height: 6),
                Text(
                  '${widget.contextLabel!} · '
                  '${s.countLabel(_qs.length, 'questions_count')}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
              // The count lives in the button: "Review 3 mistakes" says what
              // the bar does, where a separate "Mistakes: 3" line said it
              // twice and made the stack one element deeper.
              if (_missed.isNotEmpty) ...[
                const SizedBox(height: 14),
                FilledButton.tonal(
                  onPressed: _startReview,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(
                    s.countLabel(_missed.length, 'review_mistakes'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => widget.onDone(_score, _qs.length),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(widget.doneLabel ?? s.t('restart')),
              ),
            ],
          ),
        ),
      );
    }
    final q = _qs[_i];
    // English is shown beside the Arabic, never instead of it: the Arabic item
    // is the source of record, and the rendering follows its option order.
    final en = s.rtl ? null : translationsEn[q.id];
    // The options are the only thing anyone touches here, so they take the room
    // the header does not need: taller buttons and a gap that grows with the
    // screen, which puts the last option where the thumb already rests. On a
    // short screen the same spacing has to give way instead of pushing the last
    // answer off the bottom.
    final height = MediaQuery.sizeOf(context).height;
    final tall = height >= 800;
    final medium = height >= 640;
    // Spacing that fills an empty screen must yield once there is something to
    // read: after an answer the explanation gets the room the gaps were using.
    // Compacting only helps where the gaps were generous to begin with. On a
    // short screen the spacing is already tight, and tightening it further
    // would only push the last answer into the edge.
    final revealed = _picked != null;
    final pad = revealed
        ? (tall ? 10.0 : 7.0)
        : (tall ? 26.0 : (medium ? 18.0 : 9.0));
    final gap = revealed
        ? (tall ? 8.0 : 4.0)
        : tall
        ? (height * 0.055).clamp(10.0, 52.0)
        : (medium ? 20.0 : 5.0);
    final lead = revealed
        ? (tall ? 10.0 : 0.0)
        : tall
        ? (height * 0.04).clamp(10.0, 40.0)
        : (medium ? 16.0 : 5.0);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_reviewing)
                  Text(
                    s.t('review_mistakes'),
                    style: const TextStyle(color: Colors.grey),
                  )
                else if (widget.label != null)
                  Text(
                    widget.label!,
                    style: const TextStyle(color: Colors.grey),
                  ),
                RoundCount(
                  strings: s,
                  label: 'score',
                  current: _score,
                  total: _qs.length,
                ),
                const SizedBox(height: 3),
                // The note exists to explain a language switch, so it shows
                // only where there is one: in the Arabic UI every question is
                // Arabic, and a line saying so would tell the reader nothing.
                Row(
                  children: [
                    Flexible(
                      child: RoundCount(
                        strings: s,
                        label: 'question',
                        current: _i + 1,
                        total: _qs.length,
                        // Says what this item is, not what the bank was.
                        suffix: s.rtl
                            ? null
                            : en == null
                            ? s.t('questions_in_arabic')
                            : s.t('questions_arabic_and_english'),
                      ),
                    ),
                    if (!s.rtl && en == null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4),
                        child: InkWell(
                          key: const Key('question_notice'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => showArabicNotice(context, s),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Colors.black45,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  q.q,
                  textDirection: TextDirection.rtl,
                  style: _arabicStyle.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (en != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      en.stem,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                SizedBox(height: lead),
                for (var o = 0; o < q.options.length; o++)
                  Padding(
                    key: o == q.options.length - 1 ? _lastOptionKey : null,
                    padding: EdgeInsets.only(top: o == 0 ? 0 : gap),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        disabledBackgroundColor: _picked == null
                            ? null
                            : o == q.answer
                            ? Colors.green.shade100
                            : o == _picked
                            ? Colors.red.shade100
                            : null,
                        disabledForegroundColor: Theme.of(context)
                            .colorScheme
                            .onSurface,
                        padding: EdgeInsets.symmetric(
                          vertical: pad,
                          horizontal: 16,
                        ),
                      ),
                      onPressed: _picked != null
                          ? null
                          : () {
                              setState(() {
                                _picked = o;
                                if (o == q.answer) {
                                  _score++;
                                } else {
                                  _missed.add(q);
                                }
                              });
                              _revealExplanation();
                            },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_picked != null &&
                              (o == q.answer || o == _picked)) ...[
                            Icon(
                              o == q.answer ? Icons.check : Icons.close,
                              size: 18,
                              semanticLabel: s.t(
                                o == q.answer
                                    ? 'correct_answer'
                                    : 'wrong_answer',
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  q.options[o],
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: _arabicStyle,
                                ),
                                if (en != null && o < en.options.length)
                                  Text(
                                    en.options[o],
                                    textAlign: TextAlign.center,
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: Colors.black54,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_picked != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    key: _feedbackKey,
                    color: const Color(0xFFFFF8E1),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _QuestionFeedback(question: q, strings: s, en: en),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        // Every question ends with a tap on this button, so it stays where the
        // thumb is instead of below the explanation.
        if (_picked != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _next, child: Text(s.t('next'))),
            ),
          ),
      ],
    );
  }
}

/// The one notice, opened from the category list and from a question that
/// carries no English. Both call this, so the numbers can never disagree.
Future<void> showArabicNotice(BuildContext context, S s) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(s.t('arabic_notice_title')),
    content: Text(
      s
          .t('arabic_notice_body')
          .replaceAll(
            '{n}',
            s.digits(allQuestions.length - translationsEn.length),
          )
          .replaceAll('{total}', s.digits(allQuestions.length)),
      style: const TextStyle(height: 1.5),
    ),
    actions: [
      TextButton(
        key: const Key('arabic_notice_dismiss'),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(s.t('arabic_notice_ok')),
      ),
    ],
  ),
);

/// The Arabic-only notice, on the screen where a reader picks what to play:
/// one tap from the home, above the categories, showing the counted numbers
/// and opening the full explanation.
class _ArabicNotice extends StatelessWidget {
  const _ArabicNotice({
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
              const Icon(Icons.translate, size: 18, color: Color(0xFF76551D)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  fill(s.t('arabic_notice_line'), n: unrendered),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.4),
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

class _QuizHub extends StatelessWidget {
  const _QuizHub({
    required this.s,
    required this.onStart,
    required this.onDaily,
  });
  final S s;
  final VoidCallback onStart;
  final VoidCallback onDaily;

  /// One thing on screen: a ten-question round, chosen by category, or today's
  /// round. Counts, the disclaimer and the Arabic-only notice are not here;
  /// they live where they are used.
  ///
  /// The block is centred on purpose, not by accident: two choices on an empty
  /// screen read as a deliberate stop, where a top-aligned block leaves half
  /// the screen blank below it. The centre is measured against the viewport so
  /// it holds on a tall phone and on a short one, and it still scrolls when
  /// accessibility text makes the block taller than the screen.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.t('hub_title'),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 32,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: _emerald,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Material(
                    color: _emerald,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      key: const Key('home_round'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: onStart,
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              s.t('hub_round'),
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.t('hub_round_sub'),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.5,
                                color: const Color(0xFFEEF2E9),
                              ),
                            ),
                            const SizedBox(height: 22),
                            FilledButton(
                              onPressed: onStart,
                              style: FilledButton.styleFrom(
                                backgroundColor: _gold,
                                foregroundColor: _emerald,
                                minimumSize: const Size.fromHeight(48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: Text(s.t('hub_start')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    key: const Key('home_daily'),
                    onPressed: onDaily,
                    icon: const Icon(Icons.today_outlined),
                    label: Text(s.t('daily_intro')),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlayPage extends StatelessWidget {
  const PlayPage({super.key, required this.s});
  final S s;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _ArabicNotice(
        s: s,
        translated: translationsEn.length,
        total: allQuestions.length,
      ),
      const SizedBox(height: 12),
      for (final cat in cats)
        if (byCat(cat).length >= 10) ...[
          ListTile(
            title: Text(s.t(cat)),
            // The hub gives a total; each row should say how much it holds.
            subtitle: Text(s.countLabel(byCat(cat).length, 'questions_count')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CategoryRounds(s: s, cat: cat),
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      const SizedBox(height: 12),
      Text(s.t('disclaimer'), style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class CategoryRounds extends StatefulWidget {
  const CategoryRounds({super.key, required this.s, required this.cat});
  final S s;
  final String cat;

  @override
  State<CategoryRounds> createState() => _CategoryRoundsState();
}

class _CategoryRoundsState extends State<CategoryRounds> {
  late final List<Q> _bank = byCat(widget.cat);
  late final String _storageKey = 'quiz_category_seen_${widget.cat}';
  late final Future<void> _load = _restoreProgress();
  SharedPreferences? _prefs;
  List<Q> _questions = [];
  Set<String> _seenAfterRound = {};
  bool _repeats = false;
  int _round = 0;

  Future<void> _restoreProgress() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Play is still available if storage is unavailable.
    }
    _select((_prefs?.getStringList(_storageKey) ?? const <String>[]).toSet());
  }

  void _select(Set<String> prior) {
    final next = nextCategoryRound(_bank, prior);
    _questions = next.questions;
    _seenAfterRound = next.seen;
    _repeats = next.repeats;
  }

  void _advance() {
    setState(() {
      _select(_seenAfterRound);
      _round++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.t(widget.cat)),
          actions: [
            if (widget.cat == 'quran')
              IconButton(
                icon: const Icon(Icons.info_outline),
                tooltip: s.t('quran_text_credit'),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(s.t('quran_text_credit')),
                    content: Text(s.t('quran_text_credit_body')),
                    actions: [
                      TextButton(
                        onPressed: () async {
                          await launchUrl(
                            Uri.https('tanzil.net'),
                            mode: LaunchMode.externalApplication,
                          );
                        },
                        child: Text(s.t('quran_text_credit_link')),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: FutureBuilder<void>(
            future: _load,
            builder: (context, _) => _questions.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : QuizSession(
                    key: ValueKey(_round),
                    s: s,
                    qs: _questions,
                    contextLabel: s.t(widget.cat),
                    label: _repeats ? s.t('review_round') : null,
                    doneLabel: s.t('next_round'),
                    onRoundComplete: _recordCompletedRound,
                    onDone: (_, _) => _advance(),
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _recordCompletedRound() async {
    try {
      await _prefs?.setStringList(_storageKey, _seenAfterRound.toList());
    } catch (_) {
      // The current session can continue without saved progress.
    }
  }
}

class DailyPage extends StatelessWidget {
  const DailyPage({super.key, required this.s});
  final S s;

  @override
  Widget build(BuildContext context) {
    final qs = dailyChallenge(DateTime.now());
    return QuizSession(
      key: ValueKey(DateTime.now().day),
      s: s,
      qs: qs,
      contextLabel: s.t('tab_daily'),
      label: s.t('daily_intro'),
      doneLabel: s.t('choose_cat'),
      onDone: (_, _) => Navigator.of(context).maybePop(),
    );
  }
}

class DuelPage extends StatefulWidget {
  const DuelPage({super.key, required this.s});
  final S s;
  @override
  State<DuelPage> createState() => _DuelPageState();
}

/// Pass-and-play: players alternate questions (10 each) from the daily set.
class _DuelPageState extends State<DuelPage> {
  int _i = 0, _s1 = 0, _s2 = 0, _round = 0;
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final qs = [
      for (var i = 0; i < 10; i++) ...[
        dailyChallenge(DateTime.now())[i],
        dailyChallenge(DateTime.now().add(Duration(days: 7 + _round)))[i],
      ],
    ];
    if (_i >= qs.length) {
      final winner = _s1 > _s2
          ? s.t('player1')
          : _s2 > _s1
          ? s.t('player2')
          : null;
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              winner == null ? s.t('draw') : '$winner ${s.t('wins')}!',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text('${s.t('player1')}: ${s.digits(_s1)}'),
            Text('${s.t('player2')}: ${s.digits(_s2)}'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => setState(() {
                _i = 0;
                _s1 = 0;
                _s2 = 0;
                _round++;
              }),
              child: Text(s.t('restart')),
            ),
          ],
        ),
      );
    }
    final q = qs[_i];
    // English is shown beside the Arabic, never instead of it: the Arabic item
    // is the source of record, and the rendering follows its option order.
    final en = s.rtl ? null : translationsEn[q.id];
    final p1 = _i.isEven;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${s.t('turn_of')} ${p1 ? s.t('player1') : s.t('player2')}'
            ' · ${s.t('questions_in_arabic')}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B5E20),
            ),
          ),
          RoundCount(
            strings: s,
            label: 'question',
            current: _i + 1,
            total: qs.length,
          ),
          Text('${s.t('player1')}: ${s.digits(_s1)}'),
          Text('${s.t('player2')}: ${s.digits(_s2)}'),
          const SizedBox(height: 12),
          Text(
            q.q,
            textDirection: TextDirection.rtl,
            style: _arabicStyle.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          for (var o = 0; o < q.options.length; o++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  disabledBackgroundColor: _picked == null
                      ? null
                      : o == q.answer
                      ? Colors.green.shade100
                      : o == _picked
                      ? Colors.red.shade100
                      : null,
                ),
                onPressed: _picked != null
                    ? null
                    : () => setState(() {
                        _picked = o;
                        if (o == q.answer) {
                          p1 ? _s1++ : _s2++;
                        }
                      }),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_picked != null && (o == q.answer || o == _picked)) ...[
                      Icon(
                        o == q.answer ? Icons.check : Icons.close,
                        size: 18,
                        semanticLabel: s.t(
                          o == q.answer ? 'correct_answer' : 'wrong_answer',
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        q.options[o],
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: _arabicStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_picked != null) ...[
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFFFFF8E1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _QuestionFeedback(question: q, strings: s, en: en),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => setState(() {
                _i++;
                _picked = null;
              }),
              child: Text(s.t('next')),
            ),
          ],
        ],
      ),
    );
  }
}

/// What's new + short study guide tab.
class GuidePage extends StatelessWidget {
  const GuidePage({super.key, required this.s});
  final S s;
  @override
  Widget build(BuildContext context) {
    final ar = s.rtl;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('whats_new'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text('- ${s.t('wn1')}'),
                Text('- ${s.t('wn2')}'),
                Text('- ${s.t('wn3')}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final g in guideSections)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ar ? g.titleAr : g.titleEn,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(ar ? g.bodyAr : g.bodyEn),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
