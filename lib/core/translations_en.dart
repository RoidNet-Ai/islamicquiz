// English renderings of the bank, keyed by question id.
//
// The Arabic item is the source of record: it keeps its option order and its
// answer index, and an entry here repeats that index so a mismatch is a test
// failure rather than a wrong answer in English. Nothing is added, softened or
// interpreted in translation; a term with no clean English stays in
// transliteration and is glossed once in the explanation.
class QEn {
  const QEn(
    this.stem,
    this.options,
    this.answer,
    this.why, {
    required this.provenance,
  });
  final String stem;
  final List<String> options;
  final int answer;
  final String why;

  /// What the stem's material is: 'verse', 'hadith', or 'summary' when the
  /// question is the app's own wording and quotes no revelation. The
  /// explanation is always the app's own sentence, in either language, and the
  /// UI must not present it as scripture.
  final String provenance;
}

const translationsEn = <String, QEn>{
  'fq8_a1': QEn(
    'What does the verse command in «Eat of the good things We have provided you»?',
    [
      'To leave the good things',
      'To eat of the good things and give thanks to Allah',
      'To eat of everything on the earth',
      'To fast from the good things',
    ],
    1,
    'The verse commands eating of the good things and giving thanks to Allah for them.',
    provenance: 'verse',
  ),
  'fq8_a2': QEn(
    'What does the verse command in «Eat of what is on the earth, lawful and good»?',
    [
      'To eat everything on the earth',
      'To abstain from what is on the earth',
      'To eat the lawful and good of the earth',
      'To eat what is unlawful',
    ],
    2,
    'The verse commands eating of the lawful and the good of the earth.',
    provenance: 'verse',
  ),
  'fq8_a3': QEn(
    'What has Allah prescribed at the approach of death for one who leaves wealth, as in «the bequest is for parents and near relatives»?',
    [
      'A bequest to strangers',
      'A bequest to neighbours only',
      'A bequest for parents and near relatives',
      'No bequest in wealth',
    ],
    2,
    'The verse prescribes a bequest for parents and near relatives, in fairness, for one who leaves wealth.',
    provenance: 'verse',
  ),
  'fq8_a4': QEn(
    'On whom falls the sin of altering a bequest, as in «so whoever alters it after hearing it, the sin is only on those who alter it»?',
    [
      'On the one who made the bequest',
      'On the executor alone',
      'On those who alter it',
      'On the witnesses',
    ],
    2,
    'The verse attaches the sin of alteration to the one who alters it.',
    provenance: 'verse',
  ),
  'fq8_a5': QEn(
    'What does the verse forbid in «and do not marry polytheist women until they believe»?',
    [
      'Marrying polytheist women',
      'Marrying believing women',
      'Marrying women of the Book',
      'Marrying relatives',
    ],
    0,
    'The verse forbids marrying polytheist women until they believe.',
    provenance: 'verse',
  ),
  'fq8_a6': QEn(
    'When may the marriage tie be concluded, as in «and do not resolve on the marriage tie until the prescribed term is reached»?',
    [
      'At the start of the waiting period',
      'At any time during the waiting period',
      'A year after the waiting period',
      'Until the prescribed term is reached',
    ],
    3,
    'The verse sets the time of the contract at the reaching of the term.',
    provenance: 'verse',
  ),
  'fq8_a7': QEn(
    'What nullifies charity, as in «do not nullify your charities with reminders and injury»?',
    [
      'Concealment',
      'Reminders and injury',
      'Giving much of it',
      'Giving it to the poor',
    ],
    1,
    'The verse forbids nullifying charity with reminders and injury.',
    provenance: 'verse',
  ),
  'fq8_a8': QEn(
    'From what does Allah command spending in «spend from the good things you have earned»?',
    [
      'From the bad',
      'From all that you earn',
      'From the wealth of others',
      'From the good things you have earned',
    ],
    3,
    'The verse commands spending from the good of what one earns.',
    provenance: 'verse',
  ),
  'fq8_a9': QEn(
    'What does Allah erase and what does He increase, as in «Allah erases riba and increases charities»?',
    [
      'He erases charities and increases riba',
      'He erases both',
      'He increases both',
      'He erases riba and increases charities',
    ],
    3,
    'The verse states the erasing of riba, the increase taken on a loan, and the increase of charities.',
    provenance: 'verse',
  ),
  'fq8_a10': QEn(
    'What does Allah command in «and give up what remains of riba»?',
    [
      'Taking what remains of riba',
      'Increasing riba',
      'Giving up what remains of riba',
      'Delaying riba',
    ],
    2,
    'The verse commands giving up what remains of riba, the increase taken on a loan.',
    provenance: 'verse',
  ),
  'fq8_a11': QEn(
    'What does the verse command in «and if he is in hardship, then deferment until ease»?',
    [
      'Imprisonment until he can pay',
      'Taking all the wealth',
      'Deferment until ease',
      'Writing off the debt of the rich',
    ],
    2,
    'The verse commands deferring the one in hardship until ease.',
    provenance: 'verse',
  ),
  'fq8_a12': QEn(
    'What does the verse forbid in «do not consume riba, doubled and multiplied»?',
    ['Eating the lawful', 'Trade', 'Consuming riba', 'Charity'],
    2,
    'The verse forbids consuming riba, the increase taken on a loan.',
    provenance: 'verse',
  ),
  'fq8_a13': QEn(
    'What does the verse command in «and give the orphans their wealth»?',
    [
      'Keeping the orphans\' wealth from them',
      'Taking the orphans wealth',
      'Giving the orphans their wealth',
      'Lending to the orphans',
    ],
    2,
    'The verse commands giving the orphans their wealth.',
    provenance: 'verse',
  ),
  'fq8_a14': QEn(
    'What does the verse forbid in «and do not give the weak-minded your wealth»?',
    [
      'Giving the weak-minded wealth',
      'Eating the lawful',
      'Spending on the poor',
      'Lending',
    ],
    0,
    'The verse forbids handing wealth to the weak-minded.',
    provenance: 'verse',
  ),
  'fq8_a15': QEn(
    'When is the orphans\' wealth handed over, as in «until they reach marriage»?',
    [
      'At seven years of age',
      'Only when they marry',
      'When their father dies',
      'When they reach marriage',
    ],
    3,
    'The verse sets the reaching of marriage as the time for handing over the wealth.',
    provenance: 'verse',
  ),
  'fq8_a16': QEn(
    'What has Allah appointed for men and women in «for men is a share of what parents and near relatives leave»?',
    [
      'The whole estate for men',
      'No share for women',
      'A share of what parents and near relatives leave',
      'A share of the father\'s estate only',
    ],
    2,
    'The verse establishes a share for men and a share for women of what parents and near relatives leave.',
    provenance: 'verse',
  ),
  'fq8_a17': QEn(
    'What does the verse deny in «it is not lawful for you to inherit women against their will»?',
    [
      'Inheriting women against their will',
      'Inheriting from men',
      'Inheriting from parents',
      'Inheriting from near relatives',
    ],
    0,
    'The verse denies that women may be inherited against their will.',
    provenance: 'verse',
  ),
  'fq8_a18': QEn(
    'What does the verse forbid in «and do not marry those women whom your fathers married»?',
    [
      'Marrying widows and divorcees',
      'Marrying believing women',
      'Marrying those whom the fathers married',
      'Marrying women of the Book',
    ],
    2,
    'The verse forbids marrying the women their fathers married.',
    provenance: 'verse',
  ),
  'fq8_a19': QEn(
    'What does the verse command when discord between the spouses is feared, in «then appoint an arbiter from his family and an arbiter from her family»?',
    [
      'Separation without arbitration',
      'Appointing two arbiters',
      'Waiting a year',
      'Calling witnesses to the divorce',
    ],
    1,
    'The verse commands appointing an arbiter from his family and an arbiter from hers.',
    provenance: 'verse',
  ),
  'fq8_a20': QEn(
    'What does Allah command in «Allah commands you to render trusts to their owners»?',
    [
      'Rendering trusts to their owners',
      'Keeping trusts from their owners',
      'Rendering trusts to rulers',
      'Abandoning trusts',
    ],
    0,
    'The verse commands rendering trusts to their owners.',
    provenance: 'verse',
  ),
  'fq8_a21': QEn(
    'What is the expiation for killing by mistake for one who cannot find a slave, as in «then whoever does not find one, a fast of two consecutive months»?',
    [
      'A fast of one month',
      'Feeding sixty poor people',
      'A fast of three days',
      'A fast of two consecutive months',
    ],
    3,
    'The verse mentions a fast of two consecutive months for one who does not find a slave to free.',
    provenance: 'verse',
  ),
  'fq8_a22': QEn(
    'What does the verse command in «Fulfil your contracts»?',
    [
      'Breaking contracts',
      'Fulfilling contracts',
      'Delaying fulfilment',
      'Only writing contracts',
    ],
    1,
    'The verse commands fulfilling contracts.',
    provenance: 'verse',
  ),
  'fq8_a23': QEn(
    'What does the verse forbid in «and do not cooperate in sin and aggression»?',
    [
      'Cooperating in righteousness',
      'Cooperating in sin and aggression',
      'Taqwa, the fear of Allah',
      'Charity',
    ],
    1,
    'The verse forbids cooperating in sin and aggression.',
    provenance: 'verse',
  ),
  'fq8_a24': QEn(
    'What does Allah state about retaliation in «a life for a life, and an eye for an eye»?',
    [
      'An eye for a life',
      'Blood money for every life',
      'A life for a life and an eye for an eye',
      'No retaliation for an eye',
    ],
    2,
    'The verse states retaliation: a life for a life and an eye for an eye.',
    provenance: 'verse',
  ),
  'fq8_a25': QEn(
    'What does the verse forbid in «do not forbid the good things Allah has made lawful for you»?',
    [
      'Eating the good things',
      'Excess in eating',
      'Forbidding the good things Allah made lawful',
      'Giving the good things in charity',
    ],
    2,
    'The verse forbids forbidding what Allah has made lawful of the good things.',
    provenance: 'verse',
  ),
  'fq8_a26': QEn(
    'What does the verse command in «and give full measure and weight with justice»?',
    [
      'Giving short measure',
      'Giving full measure and weight with justice',
      'Adding to the weight',
      'Leaving off measuring',
    ],
    1,
    'The verse commands giving full measure and weight with justice.',
    provenance: 'verse',
  ),
  'fq8_a27': QEn(
    'How does Allah describe those who hoard gold and silver, in «and do not spend it in the way of Allah»?',
    [
      'That they spend it all',
      'That they give it in secret charity',
      'That they do not own it',
      'That they do not spend it in the way of Allah',
    ],
    3,
    'The verse states that they hoard it and do not spend it in the way of Allah.',
    provenance: 'verse',
  ),
  'fq8_a28': QEn(
    'What does the verse command before entering houses, in «until you seek permission and greet its people»?',
    [
      'Entering directly',
      'Greeting without seeking permission',
      'Seeking permission without greeting',
      'Seeking permission and greeting its people',
    ],
    3,
    'The verse commands seeking permission and greeting before entering.',
    provenance: 'verse',
  ),
  'fq8_a29': QEn(
    'What does the verse command the believing women, in «and tell the believing women to lower their gaze»?',
    [
      'Letting the gaze roam',
      'Lowering the gaze',
      'Abandoning all adornment',
      'Staying in their houses',
    ],
    1,
    'The verse commands the believing women to lower their gaze.',
    provenance: 'verse',
  ),
  'fq8_a30': QEn(
    'What does the verse command in «and marry the unmarried among you»?',
    [
      'Marrying only the wealthy',
      'Marrying the unmarried',
      'Preventing marriage',
      'Marrying only relatives',
    ],
    1,
    'The verse commands marrying the ayama, those among the believers who have no spouse.',
    provenance: 'verse',
  ),
  'fq8_a31': QEn(
    'What is the waiting period of a woman divorced before consummation, as in «then you have no waiting period to count against them»?',
    [
      'No waiting period for her',
      'Three menstrual cycles',
      'Four months and ten days',
      'Two months',
    ],
    0,
    'The verse denies any waiting period for a woman divorced before consummation.',
    provenance: 'verse',
  ),
  'fq8_a32': QEn(
    'What is the expiation for zihar for one who does not find a slave, as in «then whoever does not find one, a fast of two consecutive months»?',
    [
      'A fast of two consecutive months',
      'A fast of one month',
      'Feeding ten poor people',
      'A fast of three days',
    ],
    0,
    'The verse mentions a fast of two consecutive months for one who does not find a slave. Zihar is a husband pronouncing his wife unlawful to him.',
    provenance: 'verse',
  ),
  'fq8_a33': QEn(
    'What is the expiation for zihar for one unable to fast, as in «then whoever is unable, the feeding of sixty poor people»?',
    [
      'Feeding sixty poor people',
      'Feeding ten poor people',
      'Feeding thirty poor people',
      'A fast of two months',
    ],
    0,
    'The verse mentions feeding sixty poor people for one unable to fast.',
    provenance: 'verse',
  ),
  'fq8_a34': QEn(
    'What does the verse command at divorce, in «then divorce them at their waiting period»?',
    [
      'Divorcing them during menstruation',
      'Divorcing them at their waiting period',
      'Divorcing them three times in one sitting',
      'Divorcing them without witnesses',
    ],
    1,
    'The verse commands that the divorce be at the waiting period.',
    provenance: 'verse',
  ),
  'fq8_a35': QEn(
    'Until when does maintenance for a divorced pregnant woman continue, as in «until they deliver their burden»?',
    [
      'Three months',
      'A full year',
      'Until the waiting period ends at four months',
      'Until she delivers her burden',
    ],
    3,
    'The verse sets maintenance to the delivery of the burden.',
    provenance: 'verse',
  ),
  'fq8_a36': QEn(
    'What does the verse command in «let the one of ample means spend from his means»?',
    [
      'That the poor spend beyond their means',
      'That maintenance be abandoned',
      'That everyone spend from the wealth of others',
      'That the one of ample means spend from his means',
    ],
    3,
    'The verse commands each person of ample means to spend from his means.',
    provenance: 'verse',
  ),
  'fq8_a37': QEn(
    'What is the share of siblings in the kalalah case, as in «so for the male is the like of the share of two females»?',
    [
      'For the female the like of two males',
      'The estate for males alone',
      'No inheritance for siblings',
      'For the male the like of the share of two females',
    ],
    3,
    'The verse states in the kalalah case, where the deceased leaves neither parent nor child, that the male has the like of the share of two females.',
    provenance: 'verse',
  ),
  'fq8_a38': QEn(
    'Until when is it permitted to draw near an orphan\'s wealth, as in «until he reaches his strength»?',
    [
      'Until he reaches his strength',
      'Until he is seven years old',
      'For ever',
      'Until he marries',
    ],
    0,
    'The verse permits drawing near in the best manner until the orphan reaches his strength.',
    provenance: 'verse',
  ),
  'fq8_a39': QEn(
    'What does the verse command in «and give full measure when you measure»?',
    [
      'Giving full measure',
      'Giving short measure',
      'Leaving off measuring',
      'Adding to the measure',
    ],
    0,
    'The verse commands giving full measure when measuring.',
    provenance: 'verse',
  ),
  'fq8_a40': QEn(
    'What does the verse command in «be steadfast in justice, witnesses for Allah»?',
    [
      'Standing firm in justice and bearing witness for Allah',
      'Standing for people',
      'Abandoning testimony',
      'Testifying only for relatives',
    ],
    0,
    'The verse commands standing firm in justice and bearing witness for Allah.',
    provenance: 'verse',
  ),
  'fq8_a41': QEn(
    'Whom does Allah love, as in «Allah loves those who repent and loves those who purify themselves»?',
    [
      'The heedless',
      'The arrogant',
      'The negligent',
      'Those who repent and purify themselves',
    ],
    3,
    'The verse states that Allah loves those who repent and those who purify themselves.',
    provenance: 'verse',
  ),
};
