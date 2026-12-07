import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/question_repository.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final repository = await QuestionRepository.load();
    final storage = await StorageService.init(repository.byId);
    runApp(GongjiApp(repository: repository, storage: storage));
  } catch (error) {
    runApp(_StartupErrorApp(message: error.toString()));
  }
}

class GongjiApp extends StatelessWidget {
  const GongjiApp({
    super.key,
    required this.repository,
    required this.storage,
  });

  final QuestionRepository repository;
  final StorageService storage;

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF4F6BFF);
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: '公基刷题',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF4F6FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F6FB),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Color(0xFF1B2340),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
          iconTheme: IconThemeData(color: Color(0xFF1B2340)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            side: const BorderSide(color: Color(0xFFDDE3F0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            foregroundColor: const Color(0xFF1B2340),
          ),
        ),
        sliderTheme: const SliderThemeData(
          trackHeight: 6,
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFEDF0F7),
          thickness: 1,
        ),
      ),
      home: HomeScreen(repository: repository),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                const SizedBox(height: 16),
                const Text(
                  '题库加载失败',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                const Text('请确认 assets/questions.json 存在且格式正确，然后重新启动 App。'),
                const SizedBox(height: 16),
                SelectableText(
                  message,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
