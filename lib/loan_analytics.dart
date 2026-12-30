import 'dart:io';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class LoanAnalytics {
  static Future<void> logEvent(String name) async {
    if (!Platform.isAndroid) return;

    try {
      await FirebaseAnalytics.instance.logEvent(name: name);
    } catch (e) {
      if (kDebugMode) {
        debugPrint("Failed to log event: $e");
      }
    }
  }
}
