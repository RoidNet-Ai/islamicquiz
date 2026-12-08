import 'package:material_ui/material_ui.dart';
import 'core/questions.dart';
import 'core/strings.dart';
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
        theme: ThemeData(
            colorSchemeSeed: const Color(0xFF1B5E20), useMaterial3: true),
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
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);
    return Directionality(
      textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(s.t('app_name')), actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RoidnetSettingsPage())),
          ),
          IconButton(
            key: const Key('reminder_button'),
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            tooltip: s.t('reminder_title'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) => Directionality(
                textDirection: s.rtl ? TextDirection.rtl : TextDirection.ltr,
                child: SafeArea(child: ReminderTile(lang: widget.lang)),
              ),
            ),
          ),
          TextButton(
            onPressed: () =>
                widget.onLang(widget.lang == 'ar' ? 'en' : 'ar'),
            child: Text(widget.lang == 'ar' ? 'EN' : 'عربي',
                style: const TextStyle(color: Colors.white)),
          ),
        ]),
        body: switch (_tab) {
          1 => DailyPage(s: s),
          2 => DuelPage(s: s),
          3 => GuidePage(s: s),
          _ => PlayPage(s: s),
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.play_arrow), label: s.t('tab_play')),
            NavigationDestination(
                icon: const Icon(Icons.calendar_today),
                label: s.t('tab_daily')),
            NavigationDestination(
                icon: const Icon(Icons.people), label: s.t('tab_duel')),
            NavigationDestination(
                icon: const Icon(Icons.menu_book), label: s.t('tab_guide')),
          ],
        ),
      ),
    );
  }
}

/// Shared quiz session widget: runs through [qs], shows explanations,
/// reports score via [onDone].
class QuizSession extends StatefulWidget {
  const QuizSession(
      {super.key,
      required this.s,
      required this.qs,
      required this.onDone,
      this.label});
  final S s;
  final List<Q> qs;
  final void Function(int score, int total) onDone;
  final String? label;

  @override
  State<QuizSession> createState() => _QuizSessionState();
}

class _QuizSessionState extends State<QuizSession> {
  late List<Q> _qs = widget.qs;
  final _missed = <Q>[];
  int _i = 0, _score = 0;
  int? _picked;
  bool _reviewing = false;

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
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${s.t('finish')}: $_score / ${_qs.length}',
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          if (_missed.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text("${s.t('mistakes_count')}: ${_missed.length}"),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: _startReview,
              child: Text(s.t('review_mistakes')),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => widget.onDone(_score, _qs.length),
            child: Text(s.t('restart')),
          ),
        ]),
      );
    }
    final q = _qs[_i];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_reviewing)
          Text(s.t('review_mistakes'),
              style: const TextStyle(color: Colors.grey))
        else if (widget.label != null)
          Text(widget.label!, style: const TextStyle(color: Colors.grey)),
        Text('${s.t('score')}: $_score  ·  ${_i + 1}/${_qs.length}'),
        const SizedBox(height: 12),
        Text(q.q,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        for (var o = 0; o < q.options.length; o++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _picked == null
                    ? null
                    : o == q.answer
                        ? Colors.green.shade100
                        : o == _picked
                            ? Colors.red.shade100
                            : null,
                padding: const EdgeInsets.symmetric(
                    vertical: 12, horizontal: 16),
              ),
              onPressed: _picked != null
                  ? null
                  : () => setState(() {
                        _picked = o;
                        if (o == q.answer) {
                          _score++;
                        } else {
                          _missed.add(q);
                        }
                      }),
              child: Text(q.options[o], textAlign: TextAlign.center),
            ),
          ),
        if (_picked != null) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${s.t('explanation')}: ${q.why}'),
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
      ]),
    );
  }
}

class PlayPage extends StatefulWidget {
  const PlayPage({super.key, required this.s});
  final S s;
  @override
  State<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends State<PlayPage> {
  String? _cat;
  int? _level;
  int _round = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    if (_cat == null) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('choose_cat'),
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        for (final c in cats)
          Card(
            child: ListTile(
              leading: const Icon(Icons.folder_open,
                  color: Color(0xFF1B5E20)),
              title: Text(s.t(c)),
              trailing: Text(
                  '${byCat(c).length} ${s.t('questions_count')}'),
              onTap: () => setState(() => _cat = c),
            ),
          ),
      ]);
    }
    if (_level == null) {
      final lv = [(1, s.t('easy')), (2, s.t('medium')), (3, s.t('hard'))];
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text('${s.t(_cat!)} · ${s.t('choose_level')}',
            style:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        for (final l in lv)
          Card(
            child: ListTile(
              title: Text(l.$2),
              trailing:
                  Text('${byCatLevel(_cat!, l.$1).length}'),
              onTap: () => setState(() => _level = l.$1),
            ),
          ),
        TextButton(
          onPressed: () => setState(() => _cat = null),
          child: Text('‹ ${s.t('choose_cat')}'),
        ),
      ]);
    }
    return QuizSession(
      key: ValueKey('$_cat-$_level-$_round'),
      s: s,
      qs: byCatLevel(_cat!, _level!),
      label: '${s.t(_cat!)} · ${s.t(switch (_level!) {
        1 => 'easy',
        2 => 'medium',
        _ => 'hard',
      })}',
      onDone: (_, _) => setState(() {
        _round++;
        _level = null;
        _cat = null;
      }),
    );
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
      label: s.t('daily_intro'),
      onDone: (_, _) {},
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
      ]
    ];
    if (_i >= qs.length) {
      final winner = _s1 > _s2
          ? s.t('player1')
          : _s2 > _s1
              ? s.t('player2')
              : null;
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(
            winner == null
                ? s.t('draw')
                : '$winner ${s.t('wins')}!',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text('${s.t('player1')}: $_s1  ·  ${s.t('player2')}: $_s2'),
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
        ]),
      );
    }
    final q = qs[_i];
    final p1 = _i.isEven;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
            '${s.t('turn_of')} ${p1 ? s.t('player1') : s.t('player2')}  ·  ${_i + 1}/${qs.length}',
            style: const TextStyle(
                fontWeight: FontWeight.w600, color: Color(0xFF1B5E20))),
        Text(
            '${s.t('player1')}: $_s1  ·  ${s.t('player2')}: $_s2'),
        const SizedBox(height: 12),
        Text(q.q,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        for (var o = 0; o < q.options.length; o++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _picked == null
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
              child: Text(q.options[o], textAlign: TextAlign.center),
            ),
          ),
        if (_picked != null) ...[
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFFFF8E1),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('${s.t('explanation')}: ${q.why}'),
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
      ]),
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
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.t('whats_new'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('- ${s.t('wn1')}'),
            Text('- ${s.t('wn2')}'),
            Text('- ${s.t('wn3')}'),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      for (final g in guideSections)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ar ? g.titleAr : g.titleEn,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(ar ? g.bodyAr : g.bodyEn),
            ]),
          ),
        ),
    ]);
  }
}
