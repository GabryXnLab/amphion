/// Tema dell'app, riesportato dal design system condiviso `metron_ui`.
library;

import 'package:flutter/material.dart';
import 'package:metron_ui/metron_ui.dart';

export 'package:metron_ui/metron_ui.dart';

typedef AmphionTokens = MetronTokens;
typedef AmphionType = MetronType;

/// Costruisce il [ThemeData] di Amphion usando il preset [MetronPreset.crimson].
ThemeData amphionTheme(Brightness brightness, [Color? source]) =>
    metronTheme(brightness, preset: MetronPreset.crimson, source: source);
