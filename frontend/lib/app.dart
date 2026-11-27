import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'data/api_employee_repository.dart';
import 'data/employee_repository.dart';
import 'screens/employee_directory_screen.dart';

class ZyluApp extends StatelessWidget {
  const ZyluApp({super.key, this.repository});

  /// Injectable for tests and previews; defaults to the live HTTP client.
  final EmployeeRepository? repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zylu People',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: EmployeeDirectoryScreen(
        repository: repository ?? ApiEmployeeRepository(),
      ),
    );
  }
}
