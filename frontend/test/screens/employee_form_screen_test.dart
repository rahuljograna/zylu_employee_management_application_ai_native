import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zylu_employees/core/app_theme.dart';
import 'package:zylu_employees/data/employee_repository.dart';
import 'package:zylu_employees/screens/employee_form_screen.dart';
import 'package:zylu_employees/state/employee_controller.dart';

import '../helpers/fakes.dart';

void main() {
  Future<EmployeeController> openForm(
    WidgetTester tester,
    FakeEmployeeRepository repository,
  ) async {
    final controller = EmployeeController(repository: repository);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                key: const Key('open-form'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        EmployeeFormScreen(controller: controller),
                  ),
                ),
                child: const Text('Open form'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-form')));
    await tester.pumpAndSettle();

    return controller;
  }

  Future<void> fillValidForm(WidgetTester tester) async {
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), 'Rahul');
    await tester.enterText(fields.at(1), 'Jograna');
    await tester.enterText(fields.at(2), 'rahul@zylu.com');
    await tester.enterText(fields.at(3), '+91 90000 11111');
    await tester.enterText(fields.at(4), 'Full-Stack Engineer');
    await tester.pump();
  }

  testWidgets('validates required fields before calling the API',
      (tester) async {
    final repository = FakeEmployeeRepository(employees: []);
    await openForm(tester, repository);

    await tester.tap(find.byKey(const Key('save-employee-button')));
    await tester.pump();

    expect(find.text('First name is required'), findsOneWidget);
    expect(find.text('Last name is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Designation is required'), findsOneWidget);
    expect(repository.lastCreatedDraft, isNull);
  });

  testWidgets('validates email format', (tester) async {
    final repository = FakeEmployeeRepository(employees: []);
    await openForm(tester, repository);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Rahul');
    await tester.enterText(fields.at(1), 'Jograna');
    await tester.enterText(fields.at(2), 'not-an-email');
    await tester.enterText(fields.at(4), 'Engineer');
    await tester.tap(find.byKey(const Key('save-employee-button')));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(repository.lastCreatedDraft, isNull);
  });

  testWidgets('creates an employee and pops on success', (tester) async {
    final repository = FakeEmployeeRepository(employees: []);
    final controller = await openForm(tester, repository);

    await fillValidForm(tester);
    await tester.tap(find.byKey(const Key('save-employee-button')));
    await tester.pumpAndSettle();

    expect(repository.lastCreatedDraft, isNotNull);
    expect(repository.lastCreatedDraft!.firstName, 'Rahul');
    expect(repository.lastCreatedDraft!.email, 'rahul@zylu.com');
    expect(controller.employees, hasLength(1));
    expect(find.byKey(const Key('save-employee-button')), findsNothing);
  });

  testWidgets('maps server-side 422 errors back onto the form',
      (tester) async {
    final repository = FakeEmployeeRepository(employees: [])
      ..createFailure = const ApiException(
        'The email has already been taken.',
        statusCode: 422,
        fieldErrors: {'email': 'The email has already been taken.'},
      );
    await openForm(tester, repository);

    await fillValidForm(tester);
    await tester.tap(find.byKey(const Key('save-employee-button')));
    await tester.pumpAndSettle();

    expect(find.text('The email has already been taken.'), findsOneWidget);
    expect(find.byKey(const Key('save-employee-button')), findsOneWidget);
  });

  testWidgets('shows a general error for transport failures', (tester) async {
    final repository = FakeEmployeeRepository(employees: [])
      ..createFailure = const ApiException('Backend is down.');
    await openForm(tester, repository);

    await fillValidForm(tester);
    await tester.tap(find.byKey(const Key('save-employee-button')));
    await tester.pumpAndSettle();

    expect(find.text('Backend is down.'), findsOneWidget);
    expect(find.byKey(const Key('save-employee-button')), findsOneWidget);
  });
}
