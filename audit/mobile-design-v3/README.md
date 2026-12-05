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
