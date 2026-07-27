// Basic smoke test for the Learning App.
//
// Verifies the app builds and renders without throwing.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:learning_app/main.dart';

void main() {
  testWidgets('LearningApp builds without crashing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(create: (_) => ProgressProvider()),
        ],
        child: const LearningApp(),
      ),
    );

    // Just verify a frame was pumped successfully with no exceptions.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
