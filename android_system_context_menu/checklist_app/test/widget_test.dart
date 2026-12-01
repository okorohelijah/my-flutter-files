import 'package:checklist_app/main.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders checklist header, log panel, and cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ChecklistApp());
    await tester.pump();

    expect(find.text('System Toolbar Checklist'), findsOneWidget);
    expect(find.text('OS / API'), findsOneWidget);
    expect(find.text('Manifest opt-in'), findsOneWidget);
    expect(find.text('supportsShowingSystemContextMenu'), findsOneWidget);
    expect(find.text('SystemContextMenu.isSupported'), findsOneWidget);
    expect(find.byKey(const Key('case_1_text_field')), findsOneWidget);
  });
}
