import 'package:flutter/material.dart';

import '../features/meal_order/presentation/meal_order_screen.dart';

/// Root navigator for session reset (logout → login gate).
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// Opens the meal-order screen from a push tap (cold start or background).
Future<void> openMealOrderFromPush() async {
  for (var i = 0; i < 25; i++) {
    final nav = rootNavigatorKey.currentState;
    if (nav != null) {
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => const MealOrderScreen(),
        ),
      );
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}
