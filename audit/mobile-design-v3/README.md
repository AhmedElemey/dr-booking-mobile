# Mobile design v3: before / after

`before-*` is PR #19 head (69c1208), `after-*` is this branch. Arabic (`ar`, RTL) and English (`en`, LTR), 390x844 at 1.5x.
Rendered by `test/screenshots/design_shots_test.dart` against the mock API:

    flutter test test/screenshots --dart-define=SHOT_DIR=out --dart-define=SHOT_PREFIX=after --dart-define=FONT_DIR=<fonts>

Screens: 01 home (and signed in), 02 search results, 03 clinic page, 04 doctor profile, 05 slots,
06 confirm (guest and signed in), 07 my appointments, 08 booking-limit state, 09 login, 10 OTP, 11 settings.

Notes
- Before shots use Roboto (English) and Noto Sans Arabic (Arabic) as stand-ins for the platform font.
- Before 03 uses a mock `/clinics/nile-smile` route added to the mock only, because #19's mock had none.
- 08 before is the confirm screen with nothing about limits (the old app only showed the backend error). After has the counter, the red notice and the disabled button.
- The mock has no clinic logo or cover, so the clinic shows the initial placeholder and the pale cover.
- 12 to 16 are `after` only, rendered with the phase 2 mock switches on and a signed-in user (780x2600): 12 results with all features, 13 clinic page signed in (doctors inline, Directions, "x of 3" counter), 14 settings with every entry visible (family, waiting list, records, notifications, language, support), 15 slots with a slot picked ("Continue · ..."), 16 confirm with the family-member picker.
- Not in the data the API gives us, so left out: nearest slot on the doctor card, a clinic rating, and the region beside the clinic (the city is shown instead).
- WhatsApp on the clinic page uses the clinic phone and shows only when it is an Egyptian mobile (+201...). The mock clinic phone is a landline, so the button is hidden in these shots.
