import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Configure clean path URLs on the web (removes /#/ hashbang from browser address bar)
  if (kIsWeb) {
    usePathUrlStrategy();
  }

  final token = await StorageService.getToken();
  final isDarkSaved = await StorageService.getThemeMode();

  runApp(StarkVmsApp(
    initialToken: token,
    initialDarkMode: isDarkSaved ?? false,
  ));
}

class StarkVmsApp extends StatefulWidget {
  final String? initialToken;
  final bool initialDarkMode;

  const StarkVmsApp({
    super.key,
    this.initialToken,
    required this.initialDarkMode,
  });

  @override
  State<StarkVmsApp> createState() => _StarkVmsAppState();
}

class _StarkVmsAppState extends State<StarkVmsApp> {
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
    if (widget.initialToken != null) {
      ApiService.instance.setToken(widget.initialToken);
    }
  }

  void _toggleTheme() {
    setState(() {
      _isDarkMode = !_isDarkMode;
    });
    StorageService.saveThemeMode(_isDarkMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stark VMS — Fleet Management Console',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: widget.initialToken != null && widget.initialToken!.isNotEmpty
          ? DashboardScreen(
              onToggleTheme: _toggleTheme,
              isDarkMode: _isDarkMode,
            )
          : LoginScreen(
              onToggleTheme: _toggleTheme,
              isDarkMode: _isDarkMode,
            ),
    );
  }
}
