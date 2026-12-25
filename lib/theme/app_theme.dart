import 'package:flutter/material.dart';

const brandColor = Color(0xFF4F46E5);

ThemeData buildAppTheme(Brightness brightness) => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: brandColor, brightness: brightness),
    );
