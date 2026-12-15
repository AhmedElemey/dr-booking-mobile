import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' hide TextDirection;

/// The direction of the text itself, not of the screen it sits on.
///
/// A review written in English sits in an Arabic screen, and an RTL paragraph
/// puts its trailing full stop at the start of the line. Give each paragraph
/// the direction of its own first strong character instead.
TextDirection directionOf(String text) =>
    Bidi.detectRtlDirectionality(text) ? TextDirection.rtl : TextDirection.ltr;
