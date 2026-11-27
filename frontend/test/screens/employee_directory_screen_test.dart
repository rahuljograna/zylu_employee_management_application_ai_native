import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zylu_employees/core/app_theme.dart';
import 'package:zylu_employees/data/employee_repository.dart';
import 'package:zylu_employees/models/employee.dart';
import 'package:zylu_employees/screens/employee_directory_screen.dart';

import '../helpers/fakes.dart';

void main() {
  final ananya = employeeFixture(
    id: 1,
    firstName: 'Ananya',
    lastName: 'Sharma',
    highlighted: true,
  );
  final rohan = employeeFixture(
    id: 2,
    firstName: 'Rohan',
    lastName: 'Iyer',
    highlighted: false,
    longTenure: false,
    years: 4.9,
    joinedOn: '2021-12-27',
    designation: 'Senior Backend Engineer',
  );
  final sneha = employeeFixture(
    id: 3,
    firstName: 'Sneha',
    lastName: 'Patel',
    status: EmployeeStatus.inactive,
    highlighted: false,
    longTenure: true,
    years: 7,
    department: 'Human Resources',
    joinedOn: '2019-11-27',
  );

  Future<void> pumpDirectory(
    WidgetTester tester,
    FakeEmployeeRepository repository,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: EmployeeDirectoryScreen(repository: repository),
      ),
    );
    await tester.pumpAndSettle();
  }

  BoxDecoration cardDecoration(WidgetTester tester, int id) {
    final container = tester.widget<Container>(
      find.byKey(ValueKey('employee-card-$id')),
    );
    return container.decoration! as BoxDecoration;
  }

  testWidgets('renders the directory and highlights long-serving active staff',
      (tester) async {
    await pumpDirectory(
      tester,
      FakeEmployeeRepository(employees: [ananya, rohan, sneha]),
    );

    expect(find.text('Zylu People'), findsOneWidget);
    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.text('Rohan Iyer'), findsOneWidget);
    expect(find.text('Sneha Patel'), findsOneWidget);

    // Highlighted: green surface, green border, and a "5+ years" badge.
    final highlighted = cardDecoration(tester, 1);
    expect(highlighted.color, AppColors.highlightSurface);
    expect((highlighted.border! as Border).top.color, AppColors.highlight);
    expect(find.byKey(const ValueKey('tenure-badge-1')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('tenure-badge-1')),
        matching: find.text('5+ years'),
      ),
      findsOneWidget,
    );

    // Not highlighted: neutral surface and no badge.
    final neutral = cardDecoration(tester, 2);
    expect(neutral.color, isNot(AppColors.highlightSurface));
    expect(find.byKey(const ValueKey('tenure-badge-2')), findsNothing);

    // Inactive long-tenure employee must not be highlighted either.
    expect(cardDecoration(tester, 3).color, isNot(AppColors.highlightSurface));
    expect(find.byKey(const ValueKey('tenure-badge-3')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('employee-card-3')),
        matching: find.text('Inactive'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('search and the 5+ years filter narrow the visible list',
      (tester) async {
    await pumpDirectory(
      tester,
      FakeEmployeeRepository(employees: [ananya, rohan, sneha]),
    );

    await tester.enterText(find.byKey(const Key('search-field')), 'rohan');
    await tester.pump();

    expect(find.text('Rohan Iyer'), findsOneWidget);
    expect(find.text('Ananya Sharma'), findsNothing);

    await tester.enterText(find.byKey(const Key('search-field')), '');
    await tester.pump();

    await tester.tap(find.byKey(const Key('filter-long-tenure')));
    await tester.pump();

    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.text('Rohan Iyer'), findsNothing);
    expect(find.text('Sneha Patel'), findsNothing);

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pump();

    expect(find.text('Rohan Iyer'), findsOneWidget);
    expect(find.text('Sneha Patel'), findsOneWidget);
  });

  testWidgets('shows an empty state when the directory has no employees',
      (tester) async {
    await pumpDirectory(tester, FakeEmployeeRepository(employees: []));

    expect(find.byKey(const Key('empty-state')), findsOneWidget);
    expect(find.text('No employees yet'), findsOneWidget);
  });

  testWidgets('shows a retryable error state when the API fails',
      (tester) async {
    final repository = FakeEmployeeRepository(employees: [ananya])
      ..failure = const ApiException('Backend is down.');

    await pumpDirectory(tester, repository);

    expect(find.byKey(const Key('error-state')), findsOneWidget);
    expect(find.text('Backend is down.'), findsOneWidget);

    repository.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Ananya Sharma'), findsOneWidget);
    expect(find.byKey(const Key('error-state')), findsNothing);
  });

  testWidgets('tapping a card opens the detail sheet with actions',
      (tester) async {
    await pumpDirectory(
      tester,
      FakeEmployeeRepository(employees: [ananya]),
    );

    await tester.tap(find.byKey(const ValueKey('employee-card-1')));
    await tester.pumpAndSettle();

    expect(find.text('ananya.sharma@zylu.com'), findsOneWidget);
    expect(find.text('Employee code'), findsOneWidget);
    expect(find.byKey(const Key('detail-edit-button')), findsOneWidget);
    expect(find.byKey(const Key('detail-delete-button')), findsOneWidget);
  });

  testWidgets('uses a two-column grid on wide screens', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpDirectory(
      tester,
      FakeEmployeeRepository(employees: [ananya, rohan, sneha]),
    );

    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(SliverList), findsNothing);
  });
}
