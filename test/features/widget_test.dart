import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/widgets/common_widgets.dart';
import 'package:taskflow/core/widgets/state_widgets.dart';
import 'package:taskflow/core/widgets/theme_selector.dart';
import 'package:taskflow/features/reports/widgets/metric_tile.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('EmptyState shows the "No projects yet" copy and a create action',
      (WidgetTester tester) async {
    bool tapped = false;
    await tester.pumpWidget(
      _wrap(
        EmptyState(
          title: 'No projects yet',
          message: 'Create your first project to begin planning.',
          actionLabel: 'Create Project',
          onAction: () => tapped = true,
        ),
      ),
    );

    expect(find.text('No projects yet'), findsOneWidget);
    expect(find.text('Create your first project to begin planning.'), findsOneWidget);

    await tester.tap(find.text('Create Project'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('SearchField reports changes and can be cleared', (WidgetTester tester) async {
    final TextEditingController controller = TextEditingController();
    String? lastValue;

    await tester.pumpWidget(
      _wrap(
        SearchField(
          controller: controller,
          onChanged: (String value) => lastValue = value,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'login');
    expect(lastValue, 'login');
    expect(controller.text, 'login');

    // The clear button should appear once there is text, and clear it.
    await tester.pump();
    expect(find.byIcon(Icons.close), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(lastValue, isEmpty);
  });

  testWidgets('ThemeSelector reports the selected mode when tapped', (WidgetTester tester) async {
    ThemeMode? selected;

    await tester.pumpWidget(
      _wrap(
        ThemeSelector(
          mode: ThemeMode.system,
          onChanged: (ThemeMode mode) => selected = mode,
        ),
      ),
    );

    await tester.tap(find.text('Dark'));
    await tester.pump();

    expect(selected, ThemeMode.dark);
  });

  testWidgets('MetricTile displays its label and value', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(const MetricTile(label: 'Completion', value: '75%')),
    );

    expect(find.text('Completion'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
  });
}
