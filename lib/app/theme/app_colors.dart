import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Backgrounds
  static const Color pureBlack = Color(0xFF050505);
  static const Color bg = Color(0xFF0A0A0A);
  static const Color surface = Color(0xFF111412);
  static const Color surfaceRaised = Color(0xFF181D1A);
  static const Color border = Color(0xFF233028);
  static const Color borderBright = Color(0xFF334A3B);

  // Accent utama
  static const Color matrixGreen = Color(0xFF00FF41);
  static const Color greenDim = Color(0xFF00AA2A);
  static const Color redAlert = Color(0xFFFF3333);
  static const Color redDim = Color(0xFF881111);
  static const Color amber = Color(0xFFFFAA00);
  static const Color cyan = Color(0xFF00FFFF);
  static const Color purple = Color(0xFF9B59B6);

  // Status
  static const Color statusHigh = Color(0xFFFF3333);
  static const Color statusMedium = Color(0xFFFFAA00);
  static const Color statusLow = Color(0xFF00FF41);
  static const Color statusOffline = Color(0xFF555555);
  static const Color statusOk = Color(0xFF00FF41);

  // Security type (AP table)
  static const Color secOpen = Color(0xFFFF3333);
  static const Color secWep = Color(0xFFFF6600);
  static const Color secWpa = Color(0xFFFFAA00);
  static const Color secWpa2 = Color(0xFF00AA2A);
  static const Color secWpa3 = Color(0xFF00FF41);

  // Text
  static const Color textPrimary = Color(0xFFE4ECE6);
  static const Color textSecondary = Color(0xFF8C9E91);
  static const Color textDim = Color(0xFF5A695E);
  static const Color textGreen = Color(0xFF00FF41);
  static const Color textRed = Color(0xFFFF3333);
  static const Color textAmber = Color(0xFFFFAA00);

  // Modern border radii
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 14.0;

  static Color forSecurityType(String sec) {
    switch (sec.toUpperCase()) {
      case 'OPEN':
        return secOpen;
      case 'WEP':
        return secWep;
      case 'WPA':
        return secWpa;
      case 'WPA2':
        return secWpa2;
      case 'WPA3':
        return secWpa3;
      default:
        return textSecondary;
    }
  }

  static Color forSC1Category(String category) {
    switch (category.toUpperCase()) {
      case 'HIGH':
        return statusHigh;
      case 'MEDIUM':
        return statusMedium;
      case 'LOW':
        return statusLow;
      default:
        return textSecondary;
    }
  }

  static Color forRssi(num rssi) {
    if (rssi >= -50) return matrixGreen;
    if (rssi >= -65) return amber;
    return redAlert;
  }
}
