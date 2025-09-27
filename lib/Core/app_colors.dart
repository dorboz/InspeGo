// Updated AppColors with missing definitions
import 'package:flutter/material.dart';

class AppColors {
  static const blueDark = Color(0xFF1C3A55);
  static const blueMid = Color(0xFF2D5A85);
  static const blueLight = Color(0xFF4A7BAA);
  static const orange = Color(0xFFF58220);
  static const orangeMid = Color(0xFFE67314);
  static const orangeDark = Color(0xFFD46812);
  static const blueGray = Color(0xFF0F1E2D);

  static const lightStops = <Color>[blueLight, blueMid, orange];
  static const darkStops = <Color>[blueGray, blueDark, blueMid];

  static const success = Color(0xFF4CAF50);
  static const error = Color(0xFFE57373);
  static const warning = Color(0xFFFFB74D);

  // Added missing colors based on common usage
  static const accentColor = orange;
  static const textPrimaryLight = Colors.black87;
  static const textPrimaryDark = Colors.white;
  static const textSecondaryLight = Colors.grey;
  static final textSecondaryDark = Colors.grey[400]!;
  static const cardLight = Colors.white;
  static const cardDark = Color(0xFF1a1a1a);
  static const backgroundLight = Colors.white;
  static const backgroundDark = Color(0xFF121212);
  static const primaryLight = blueLight;
  static const primaryDark = blueDark;
  static const secondaryLight = orange;
  static const secondaryDark = orangeDark;
  static const liveIndicator = error;
}