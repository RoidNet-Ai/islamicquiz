# Duplicate removals

Items removed because the bank already asked the same fact, with the id that
survived. Kept for reversibility: a later reader can see the choice was made
rather than lost, and can put an item back from git history if it was the
better worded one.

| Removed | Survivor | Fact |
| --- | --- | --- |
| `ak2_m7` | `ak_h5` | المسلم من سلم المسلمون من لسانه ويده |
| `ak13_m1` | `ak_h5` | المسلم من سلم المسلمون من لسانه ويده |
| `ak44_m3` | `ak_h5` | المسلم من سلم المسلمون من لسانه ويده |
| `ak49_m2` | `ak_h5` | المسلم من سلم المسلمون من لسانه ويده |
| `ak11_e4` | `ak2_h2` | من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت |
| `ak14_m3` | `ak2_h2` | من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت |
| `ak44_e1` | `ak2_h2` | من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت |
| `ak13_e2` | `ak3_m8` | لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه |
| `ak44_e2` | `ak3_m8` | لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه |
| `ak49_e1` | `ak3_m8` | لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه |
| `ak44_m1` | `ak39_h1` | ليس الشديد بالصرعة |
| `ak15_e2` | `ak14_m1` | ما زال جبريل يوصيني بالجار |
| `ak43_m1` | `ak14_m1` | ما زال جبريل يوصيني بالجار |
| `ak49_h1` | `ak14_m1` | ما زال جبريل يوصيني بالجار |
| `ak2_e5` | `ak_m1` | تعريف الغيبة: ذكر أخيك بما يكره |
| `ak12_m2` | `ak_m1` | تعريف الغيبة: ذكر أخيك بما يكره |
| `ak3_e7` | `ak16_e2` | تشميت العاطس: يرحمك الله |
| `ak42_e2` | `ak16_e2` | تشميت العاطس: يرحمك الله |
| `ak50_e2` | `ak16_e2` | تشميت العاطس: يرحمك الله |
| `ak14_e2` | `ak3_m1` | علامات المنافق الثلاث |
| `ak52_e2` | `ak39_m2` | من كان في حاجة أخيه كان الله في حاجته |
| `ak13_e1` | `ak40_e1` | وإنك لعلى خلق عظيم |

Each removal came from reading the category for the ask against the key, not
from an id collision: these items carry different keys for the same hadith,
which is why no automated scan found them.
