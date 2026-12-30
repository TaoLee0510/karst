# Informative-condition rule of part E (frozen before any population)

Written 2026-12-03, before any expansion population was simulated
(PLAN_E.md, E2; approved plan section 3, "Informative conditions"). It is
decided from the true population histories only, never from fits, scores or
real data, and it never removes a condition.

## Rule

For each condition, generator and core design:

1. Take the 15 exploration replicates (the sealed replicates are not used).
2. In each replicate, look at the true population at every record day up to
   and including the design's last training day.
3. The replicate passes if, on at least one of those days, some karyotype
   other than the diploid founder (2 copies of each of the 22 chromosomes)
   holds at least 1% of the cells.
4. The condition is **informative** for that generator and design if at least
   8 of its 15 exploration replicates pass (at least half).
5. Otherwise it is **selection-poor** for that generator and design. It stays
   in the matrix and in every panel, labelled selection-poor.

## Core designs and their last training days

| Design | Training days | Last training day |
|---|---|---|
| C-s0060-n2g42 | 60, 102 | 102 |
| C-s0060-n8g6 | 60, 66, …, 102 | 102 |
| C-s0060-n2g336 | 60, 396 | 396 |
| C-s1440-n2g42 | 1440, 1482 | 1482 |
| C-s1440-n8g6 | 1440, 1446, …, 1482 | 1482 |
| C-s1440-n2g336 | 1440, 1776 | 1776 |

For the 10-point series (days 20–200, 820–1,000 and 100–1,000) the same rule
is reported with the series' last day.

## What is reported

- Per condition × generator × design: the number of passing replicates out
  of 15 and the label.
- The first day a non-founder karyotype reaches 1%, per replicate.

The limiting-subunit family may fail the rule: from the diploid founder every
single gain is neutral there. That is expected and is not a reason to change
the family.
