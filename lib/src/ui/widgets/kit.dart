/// Componenti base dell'interfaccia, riesportati dal design system `metron_ui`.
library;

import 'package:flutter/material.dart';
import 'package:metron_ui/metron_ui.dart';

export 'package:metron_ui/metron_ui.dart';

/// Il foglio che sale dal basso, con il suo titolo e la sua croce.
Future<T?> showAmphionSheet<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext context) builder,
  Widget? action,
  bool scrollable = false,
}) =>
    showMetronSheet<T>(
      context,
      title: title,
      builder: builder,
      action: action,
      scrollable: scrollable,
    );
