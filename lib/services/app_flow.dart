import 'package:flutter/material.dart';

import '../screens/consent_screen.dart';
import '../screens/home_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/permission_flow_screen.dart';
import 'app_prefs.dart';

/// Menentukan layar berikutnya berdasarkan progres user:
/// Splash → Onboarding → Consent → Permission → Home.
class AppFlow {
  AppFlow._();

  static Future<Widget> afterSplash() async {
    if (!await AppPrefs.onboardingDone()) return const OnboardingScreen();
    return afterOnboarding();
  }

  static Future<Widget> afterOnboarding() async {
    if (!await AppPrefs.hasCurrentConsent()) return const ConsentScreen();
    return afterConsent();
  }

  static Future<Widget> afterConsent() async {
    if (!await AppPrefs.permissionFlowDone()) return const PermissionFlowScreen();
    return const HomeScreen();
  }
}
