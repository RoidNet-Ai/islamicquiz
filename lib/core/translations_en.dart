// English renderings of the bank, keyed by question id.
//
// The Arabic item is the source of record: it keeps its option order and its
// answer index, and an entry here repeats that index so a mismatch is a test
// failure rather than a wrong answer in English. Nothing is added, softened or
// interpreted in translation; a term with no clean English stays in
// transliteration and is glossed once in the explanation.
class QEn {
  const QEn(this.stem, this.options, this.answer, this.why);
  final String stem;
  final List<String> options;
  final int answer;
  final String why;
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
  ),
  'fq8_a12': QEn(
    'What does the verse forbid in «do not consume riba, doubled and multiplied»?',
    ['Eating the lawful', 'Trade', 'Consuming riba', 'Charity'],
    2,
    'The verse forbids consuming riba, the increase taken on a loan.',
  ),
  'fq8_a13': QEn(
    'What does the verse command in «and give the orphans their wealth»?',
    [
      'Keeping the orphans wealth from them',
      'Taking the orphans wealth',
      'Giving the orphans their wealth',
      'Lending to the orphans',
    ],
    2,
    'The verse commands giving the orphans their wealth.',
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
  ),
  'fq8_a15': QEn(
    'When is the orphans wealth handed over, as in «until they reach marriage»?',
    [
      'At seven years of age',
      'Only when they marry',
      'When their father dies',
      'When they reach marriage',
    ],
    3,
    'The verse sets the reaching of marriage as the time for handing over the wealth.',
  ),
  'fq8_a16': QEn(
    'What has Allah appointed for men and women in «for men is a share of what parents and near relatives leave»?',
    [
      'The whole estate for men',
      'No share for women',
      'A share of what parents and near relatives leave',
      'A share of the fathers estate only',
    ],
    2,
    'The verse establishes a share for men and a share for women of what parents and near relatives leave.',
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
  ),
};
