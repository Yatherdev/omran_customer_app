# ADR 004: Arabic-Indic digits in the app UI

## Context
The v5 design file (`docs/design/omran-ui-ux-v5-text.txt`, page 6) says «الأرقام غربية (0 إلى 9) في كل مكان» and its mock screens show 420, 240 and 70,000. The owner later chose Arabic-Indic digits for the staff app, and the customer app follows the same rule: `arDigits` in `core/formatters.dart` is used in 78 places, covering prices, dates, times and counters.

## Decision
Every number the customer sees is written with Arabic-Indic digits (٤٢٠، ٧٠٬٠٠٠، ٣:٤٠ م). The line in the design file is superseded by this decision.

Two exceptions:

**A field the customer types into.** Its value stays in Latin digits (01023456789) because the keyboard produces Latin digits, and a value that flips to Arabic-Indic would confuse the person editing it. Read-only text is Arabic-Indic, including the same value shown elsewhere: the phone on «بياناتي» is Latin inside the input, and ٠١٠ ٢٣٤٥ ٦٧٨٩ on the membership card.

**A phone or wallet number the customer transfers to or dials** (owner, Dec 19, 2026). The Vodafone Cash wallet number on the transfer screen is written in Latin digits, left to right (`01507116315`), never Arabic-Indic and never reordered by the RTL paragraph. The customer reads it digit by digit against another app, or copies it, so Arabic-Indic digits there cost him a mistake in a money transfer. The same applies to any phone number shown for dialing or copying. Money amounts, dates, counters and document numbers stay Arabic-Indic.

## Consequences
- All number formatting goes through `core/formatters.dart` (`arDigits`, `formatEgp`, `formatDateAr`, `formatTimeAr`, `formatCountAr`); no screen formats a number by itself.
- A text field never holds Arabic-Indic digits: values go in and out of inputs as Latin digits, and only their read-only presentations are converted.
- The design file's page 6 note needs correcting when the design file is next revised; this ADR is the record until then.
