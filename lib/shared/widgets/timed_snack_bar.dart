import 'dart:async';

import 'package:flutter/material.dart';

/// Shows [snackBar] and takes it away after [life].
///
/// Flutter keeps a snack bar that carries an action on screen for as long as the app is open once the reader has
/// accessible navigation turned on, and it does not travel with the screen it was shown on: the waiting-list
/// confirmation stayed over five screens, the offers card and the tab bar for minutes (QA P-10). The push banner in
/// app.dart met the same thing and gives itself a life of its own; this does the same for any snack bar a screen shows.
void showTimedSnackBar(
  ScaffoldMessengerState messenger,
  SnackBar snackBar, {
  Duration life = const Duration(seconds: 8),
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(snackBar);
  Timer(life, () {
    if (messenger.mounted) messenger.hideCurrentSnackBar();
  });
}
