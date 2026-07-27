import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:async';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

// Import translations WITHOUT a prefix so the extension works
import 'utils/translations.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => ProgressProvider()),
      ],
      child: const LearningApp(),
    ),
  );
}

////////////////////////////////////////////////////////
/// LANGUAGE PROVIDER
////////////////////////////////////////////////////////

class LanguageProvider extends ChangeNotifier {
  Locale _currentLocale = const Locale('en');
  bool _isLoading = false;

  Locale get currentLocale => _currentLocale;
  bool get isLoading => _isLoading;

  LanguageProvider() {
    _loadSavedLanguage();
  }

  Future<void> _loadSavedLanguage() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final languageCode = prefs.getString('language_code') ?? 'en';
      _currentLocale = Locale(languageCode);
    } catch (e) {
      debugPrint('Error loading language: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> changeLanguage(String languageCode) async {
    try {
      _isLoading = true;
      notifyListeners();

      _currentLocale = Locale(languageCode);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language_code', languageCode);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error saving language: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  String getCurrentLanguage() {
    return _currentLocale.languageCode;
  }
}

////////////////////////////////////////////////////////
/// PROGRESS PROVIDER
////////////////////////////////////////////////////////

class ProgressProvider extends ChangeNotifier {
  Map<String, dynamic> _progress = {};
  bool _isLoading = false;

  Map<String, dynamic> get progress => _progress;
  bool get isLoading => _isLoading;

  ProgressProvider() {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final progressString = prefs.getString('user_progress');

      if (progressString != null && progressString.isNotEmpty) {
        _progress = Map<String, dynamic>.from(json.decode(progressString));
        debugPrint('Progress loaded: $_progress');
      } else {
        _initializeProgress();
      }
    } catch (e) {
      debugPrint('Error loading progress: $e');
      _initializeProgress();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _initializeProgress() {
    _progress = {
      'hardware': {
        'input_devices': {
          'completed': false,
          'score': 0,
          'quiz_attempted': false,
        },
        'output_devices': {
          'completed': false,
          'score': 0,
          'quiz_attempted': false,
        },
        'storage_devices': {
          'completed': false,
          'score': 0,
          'quiz_attempted': false,
        },
        'internal_components': {
          'completed': false,
          'score': 0,
          'quiz_attempted': false,
        },
      },
      'operating_system': {
        'completed': false,
        'score': 0,
        'quiz_attempted': false,
      },
      'total_score': 0,
      'modules_completed_count': 0,
    };
    _saveProgress();
  }

  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final progressJson = json.encode(_progress);
      await prefs.setString('user_progress', progressJson);
      debugPrint('Progress saved: $progressJson');
    } catch (e) {
      debugPrint('Error saving progress: $e');
    }
  }

  Future<void> recordQuizAttempt(
    String module,
    String topic,
    int score,
    int totalQuestions,
    List<Map<String, dynamic>> questionResults,
  ) async {
    final passed =
        totalQuestions > 0 &&
        questionResults.length == totalQuestions &&
        questionResults.every((result) => result['is_correct'] == true);
    final Map<String, dynamic> moduleProgress = module == 'hardware'
        ? Map<String, dynamic>.from(_progress['hardware'][topic] as Map)
        : Map<String, dynamic>.from(_progress['operating_system'] as Map);

    final previousScore = moduleProgress['score'] as int? ?? 0;
    moduleProgress['score'] = score > previousScore ? score : previousScore;
    moduleProgress['quiz_attempted'] = true;
    moduleProgress['attempt_count'] =
        (moduleProgress['attempt_count'] as int? ?? 0) + 1;
    moduleProgress['last_attempt_passed'] = passed;
    moduleProgress['last_question_results'] = questionResults;
    // A module is only completed by answering every question correctly.
    moduleProgress['completed'] =
        (moduleProgress['completed'] == true) || passed;

    if (module == 'hardware') {
      _progress['hardware'][topic] = moduleProgress;
    } else if (module == 'operating_system') {
      _progress['operating_system'] = moduleProgress;
    }

    _updateTotalScore();
    _updateModulesCompleted();
    await _saveProgress();
    notifyListeners();
  }

  void _updateTotalScore() {
    int total = 0;
    final hardware = _progress['hardware'];
    for (var topic in hardware.keys) {
      total += hardware[topic]['score'] as int;
    }
    total += _progress['operating_system']['score'] as int;
    _progress['total_score'] = total;
  }

  void _updateModulesCompleted() {
    int count = 0;
    final hardware = _progress['hardware'];
    for (var topic in hardware.keys) {
      if (hardware[topic]['completed'] == true) {
        count++;
      }
    }
    if (_progress['operating_system']['completed'] == true) {
      count++;
    }
    _progress['modules_completed_count'] = count;
  }

  Map<String, dynamic> getHardwareProgress() {
    return Map<String, dynamic>.from(_progress['hardware']);
  }

  Map<String, dynamic> getOSProgress() {
    return Map<String, dynamic>.from(_progress['operating_system']);
  }

  bool isModuleCompleted(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['completed'] as bool;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['completed'] as bool;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  int getModuleScore(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['score'] as int;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['score'] as int;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  int getModuleProgressPercentage(String module, String topic) {
    try {
      final Map<String, dynamic> moduleProgress = module == 'hardware'
          ? Map<String, dynamic>.from(_progress['hardware'][topic] as Map)
          : Map<String, dynamic>.from(_progress['operating_system'] as Map);
      if (moduleProgress['completed'] == true) return 100;

      final results = moduleProgress['last_question_results'];
      if (results is! List || results.isEmpty) return 0;
      final correctAnswers = results
          .where((result) => result is Map && result['is_correct'] == true)
          .length;
      return (correctAnswers / results.length * 100).round();
    } catch (_) {
      return 0;
    }
  }

  int getHardwareProgressPercentage() {
    const topics = [
      'input_devices',
      'output_devices',
      'storage_devices',
      'internal_components',
    ];
    final total = topics.fold<int>(
      0,
      (sum, topic) => sum + getModuleProgressPercentage('hardware', topic),
    );
    return (total / topics.length).round();
  }

  bool hasAttemptedQuiz(String module, String topic) {
    try {
      if (module == 'hardware') {
        return _progress['hardware'][topic]['quiz_attempted'] as bool;
      } else if (module == 'operating_system') {
        return _progress['operating_system']['quiz_attempted'] as bool;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  bool isHardwareModuleUnlocked(String topic) {
    const topicOrder = [
      'input_devices',
      'output_devices',
      'storage_devices',
      'internal_components',
    ];
    final topicIndex = topicOrder.indexOf(topic);
    if (topicIndex < 0) return false;
    if (topicIndex == 0) return true;

    final previousTopic = topicOrder[topicIndex - 1];
    return _progress['hardware']?[previousTopic]?['completed'] == true;
  }

  bool isOSUnlocked() {
    const hardwareTopics = [
      'input_devices',
      'output_devices',
      'storage_devices',
      'internal_components',
    ];
    return hardwareTopics.every(
      (topic) => _progress['hardware']?[topic]?['completed'] == true,
    );
  }

  Future<void> resetAllProgress() async {
    _initializeProgress();
    await _saveProgress();
    notifyListeners();
  }
}

////////////////////////////////////////////////////////
/// LEARNING APP
////////////////////////////////////////////////////////

class LearningApp extends StatelessWidget {
  const LearningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Digital Literacy App',
          locale: languageProvider.currentLocale,
          supportedLocales: const [Locale('en'), Locale('sw')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true),
          home: const SplashScreen(),
        );
      },
    );
  }
}

////////////////////////////////////////////////////////
/// SPLASH SCREEN
////////////////////////////////////////////////////////

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 4), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school_rounded, size: 120, color: Colors.white),
              const SizedBox(height: 30),
              Text(
                context.tr('welcome_learner'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 30),
                child: Text(
                  context.tr('splash_subtitle'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 50),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// LOGIN SCREEN
////////////////////////////////////////////////////////

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(25),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('welcome_back'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr('login_subtitle'),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 18,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 50),
                    Form(
                      key: formKey,
                      child: Container(
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Column(
                          children: [
                            TextFormField(
                              controller: emailController,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return context.tr('enter_email');
                                }
                                if (!value.contains('@') ||
                                    !value.contains('.')) {
                                  return context.tr('valid_email');
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: context.tr('email'),
                                prefixIcon: const Icon(Icons.email_outlined),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 25),
                            TextFormField(
                              controller: passwordController,
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return context.tr('enter_password');
                                }
                                if (value.length < 6) {
                                  return context.tr('min_password');
                                }
                                if (!RegExp(r'[A-Z]').hasMatch(value)) {
                                  return context.tr('uppercase_required');
                                }
                                if (!RegExp(
                                  r'[!@#$%^&*(),.?":{}|<>]',
                                ).hasMatch(value)) {
                                  return context.tr('special_char_required');
                                }
                                return null;
                              },
                              decoration: InputDecoration(
                                hintText: context.tr('password'),
                                prefixIcon: const Icon(Icons.lock_outline),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 15),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () {},
                                child: Text(
                                  context.tr('forgot_password'),
                                  style: const TextStyle(
                                    color: Colors.purple,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 60,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF7B2CBF),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                onPressed: () {
                                  if (formKey.currentState!.validate()) {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const HomeScreen(),
                                      ),
                                    );
                                  }
                                },
                                child: Text(
                                  context.tr('log_in'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 25),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(context.tr('new_learner')),
                                GestureDetector(
                                  onTap: () {},
                                  child: Text(
                                    context.tr('sign_up'),
                                    style: const TextStyle(
                                      color: Colors.purple,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// HOME SCREEN
////////////////////////////////////////////////////////

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progressProvider = Provider.of<ProgressProvider>(context);
    final completedCount =
        progressProvider.progress['modules_completed_count'] ?? 0;
    final totalModules = 5;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('hi_learner'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          context.tr('ready_to_continue'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.tr('progress_summary'),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '$completedCount/$totalModules',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            context.tr('score'),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${progressProvider.progress['total_score']}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                LanguageToggle(),
                const SizedBox(height: 40),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LessonSelectionScreen(),
                      ),
                    );
                  },
                  child: homeButton(
                    context: context,
                    title: context.tr('lessons'),
                    subtitle: context.tr('start_interactive'),
                    icon: Icons.menu_book,
                  ),
                ),
                const SizedBox(height: 25),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProgressScreen(),
                      ),
                    );
                  },
                  child: homeButton(
                    context: context,
                    title: context.tr('progress'),
                    subtitle: context.tr('track_progress'),
                    icon: Icons.bar_chart,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget homeButton({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: Colors.purple, size: 30),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.white),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// LANGUAGE TOGGLE WIDGET
////////////////////////////////////////////////////////

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final isEnglish = languageProvider.currentLocale.languageCode == 'en';

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => languageProvider.changeLanguage('en'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isEnglish ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    context.tr('english'),
                    style: TextStyle(
                      color: isEnglish ? Colors.purple : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => languageProvider.changeLanguage('sw'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !isEnglish ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: Text(
                    context.tr('swahili'),
                    style: TextStyle(
                      color: !isEnglish ? Colors.purple : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// LESSON SELECTION SCREEN
////////////////////////////////////////////////////////

class LessonSelectionScreen extends StatelessWidget {
  const LessonSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progressProvider = Provider.of<ProgressProvider>(context);
    final osUnlocked = progressProvider.isOSUnlocked();
    final hardwarePercentage = progressProvider.getHardwareProgressPercentage();
    final osPercentage = progressProvider.getModuleProgressPercentage(
      'operating_system',
      '',
    );

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Text(
                      context.tr('lessons'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Text(
                  context.tr('choose_category'),
                  style: const TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 40),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HardwareLessonScreen(),
                      ),
                    );
                  },
                  child: lessonSelectionCard(
                    context: context,
                    title: context.tr('computer_hardware'),
                    subtitle: context.tr('hardware_subtitle'),
                    icon: Icons.memory,
                    progressPercentage: hardwarePercentage,
                  ),
                ),
                const SizedBox(height: 25),
                GestureDetector(
                  onTap: osUnlocked
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const OperatingSystemLessonPage(),
                            ),
                          );
                        }
                      : null,
                  child: lessonSelectionCard(
                    context: context,
                    title: context.tr('operating_systems'),
                    subtitle: osUnlocked
                        ? context.tr('os_subtitle')
                        : context.tr('locked_message'),
                    icon: Icons.desktop_windows,
                    locked: !osUnlocked,
                    progressPercentage: osPercentage,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget lessonSelectionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required int progressPercentage,
    bool locked = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: locked ? Colors.white12 : Colors.white24,
        borderRadius: BorderRadius.circular(25),
        border: locked ? Border.all(color: Colors.white24, width: 1) : null,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: locked ? Colors.white12 : Colors.white,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: locked ? Colors.white54 : Colors.purple,
              size: 35,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: locked ? Colors.white54 : Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: locked ? Colors.white38 : Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _progressBadge(progressPercentage, locked),
              const SizedBox(height: 10),
              if (locked)
                const Icon(Icons.lock_outline, color: Colors.white54)
              else
                const Icon(Icons.arrow_forward_ios, color: Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  Widget _progressBadge(int percentage, bool locked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: locked ? Colors.white12 : Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$percentage%',
        style: TextStyle(
          color: locked ? Colors.white54 : Colors.purple,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// PROGRESS SCREEN
////////////////////////////////////////////////////////

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progressProvider = Provider.of<ProgressProvider>(context);
    final hardwareProgress = progressProvider.getHardwareProgress();

    int completedHardware = 0;
    int totalHardwareScore = 0;
    for (var topic in hardwareProgress.keys) {
      if (hardwareProgress[topic]['completed'] == true) {
        completedHardware++;
      }
      totalHardwareScore += hardwareProgress[topic]['score'] as int;
    }

    final osCompleted = progressProvider.isModuleCompleted(
      'operating_system',
      '',
    );
    final osScore = progressProvider.getModuleScore('operating_system', '');

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Text(
                      context.tr('your_progress'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr('track_journey'),
                  style: const TextStyle(color: Colors.white70, fontSize: 18),
                ),
                const SizedBox(height: 30),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text(
                        context.tr('total_score'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${progressProvider.progress['total_score']}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                progressCard(
                  context: context,
                  title: context.tr('hardware_progress'),
                  completed: completedHardware,
                  total: hardwareProgress.length,
                  score: totalHardwareScore,
                ),
                const SizedBox(height: 25),
                progressCard(
                  context: context,
                  title: context.tr('os_progress'),
                  completed: osCompleted ? 1 : 0,
                  total: 1,
                  score: osScore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget progressCard({
    required BuildContext context,
    required String title,
    required int completed,
    required int total,
    required int score,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$completed/$total',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: total > 0 ? completed / total : 0,
              minHeight: 12,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.tr('score'),
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              Text(
                '$score',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// HARDWARE LESSON SCREEN
////////////////////////////////////////////////////////

bool isStartingQuiz = false;

class HardwareLessonScreen extends StatelessWidget {
  const HardwareLessonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Text(
                          context.tr('hardware_module'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 35),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('welcome'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          context.tr('welcome_message'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 17,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('learning_outcomes'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          '${context.tr('identify_input')}\n'
                          '${context.tr('explain_output')}\n'
                          '${context.tr('describe_storage')}\n'
                          '${context.tr('recognize_internal')}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 17,
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  _buildTopicCard(
                    context: context,
                    icon: Icons.keyboard,
                    title: context.tr('input_devices'),
                    topicKey: 'input_devices',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const InputDevicesLessonPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildTopicCard(
                    context: context,
                    icon: Icons.monitor,
                    title: context.tr('output_devices'),
                    topicKey: 'output_devices',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const OutputDevicesLessonPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildTopicCard(
                    context: context,
                    icon: Icons.sd_storage,
                    title: context.tr('storage_devices'),
                    topicKey: 'storage_devices',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const StorageDevicesLessonPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildTopicCard(
                    context: context,
                    icon: Icons.memory,
                    title: context.tr('internal_components'),
                    topicKey: 'internal_components',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const InternalComponentsLessonPage(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopicCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String topicKey,
    required VoidCallback onTap,
  }) {
    final progressProvider = Provider.of<ProgressProvider>(context);
    final isUnlocked = progressProvider.isHardwareModuleUnlocked(topicKey);
    final isCompleted = progressProvider.isModuleCompleted(
      'hardware',
      topicKey,
    );
    final progressPercentage = progressProvider.getModuleProgressPercentage(
      'hardware',
      topicKey,
    );

    String subtitle;
    if (isCompleted) {
      subtitle = context.tr('completed_review');
    } else if (isUnlocked) {
      subtitle = context.tr('tap_to_begin');
    } else {
      subtitle = context.tr('locked_message');
    }

    return GestureDetector(
      onTap: isUnlocked ? onTap : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isUnlocked ? Colors.white24 : Colors.white12,
          borderRadius: BorderRadius.circular(20),
          border: isUnlocked
              ? (isCompleted
                    ? Border.all(color: Colors.greenAccent, width: 2)
                    : null)
              : Border.all(color: Colors.white24, width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isUnlocked ? Colors.white : Colors.white12,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                icon,
                color: isUnlocked ? Colors.purple : Colors.white54,
                size: 30,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isUnlocked ? Colors.white : Colors.white54,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: isUnlocked ? Colors.white70 : Colors.white38,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isUnlocked ? Colors.white : Colors.white12,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$progressPercentage%',
                    style: TextStyle(
                      color: isUnlocked ? Colors.purple : Colors.white54,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (isCompleted)
                  const Icon(Icons.check_circle, color: Colors.greenAccent)
                else if (!isUnlocked)
                  const Icon(Icons.lock_outline, color: Colors.white54)
                else
                  const Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.white,
                    size: 16,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// QUIZ QUESTION MODEL
////////////////////////////////////////////////////////

class QuizQuestion {
  final String question;
  final List<String> options;
  final String answer;

  QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    return QuizQuestion(
      question: json['question'],
      options: List<String>.from(json['options']),
      answer: json['answer'],
    );
  }
}

////////////////////////////////////////////////////////
/// HARDWARE QUIZ SCREEN
////////////////////////////////////////////////////////

class HardwareQuizScreen extends StatefulWidget {
  final String module;
  final String topic;
  final Widget nextLesson;

  const HardwareQuizScreen({
    super.key,
    required this.module,
    required this.topic,
    required this.nextLesson,
  });

  @override
  State<HardwareQuizScreen> createState() => _HardwareQuizScreenState();
}

class _HardwareQuizScreenState extends State<HardwareQuizScreen> {
  int score = 0;
  int currentQuestionIndex = 0;
  bool answered = false;
  String selectedAnswer = '';
  List<QuizQuestion> questions = [];
  final List<Map<String, dynamic>> questionResults = [];
  bool isLoading = true;

  void checkAnswer(String answer) {
    if (answered) return;
    setState(() {
      selectedAnswer = answer;
      answered = true;
      final isCorrect = answer == currentQuestion().answer;
      questionResults.add({
        'question': currentQuestion().question,
        'selected_answer': answer,
        'correct_answer': currentQuestion().answer,
        'is_correct': isCorrect,
      });
      if (isCorrect) {
        score += 10;
      }
    });
  }

  void nextQuestion() async {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        answered = false;
        selectedAnswer = '';
      });
    } else {
      final progressProvider = Provider.of<ProgressProvider>(
        context,
        listen: false,
      );
      final passed =
          questionResults.length == questions.length &&
          questionResults.every((result) => result['is_correct'] == true);
      await progressProvider.recordQuizAttempt(
        widget.module,
        widget.topic,
        score,
        questions.length,
        questionResults,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizCompletedScreen(
            score: score,
            total: questions.length,
            nextLesson: widget.nextLesson,
            passed: passed,
            onRetake: () => HardwareQuizScreen(
              module: widget.module,
              topic: widget.topic,
              nextLesson: widget.nextLesson,
            ),
          ),
        ),
      );
    }
  }

  Future<void> loadQuiz() async {
    String fileName;
    switch (widget.topic) {
      case 'input_devices':
        fileName = 'input_devices_quiz.json';
        break;
      case 'output_devices':
        fileName = 'output_devices_quiz.json';
        break;
      case 'storage_devices':
        fileName = 'storage_devices_quiz.json';
        break;
      case 'internal_components':
        fileName = 'internal_components_quiz.json';
        break;
      default:
        fileName = 'input_devices_quiz.json';
    }

    final String data = await rootBundle.loadString('assets/quizzes/$fileName');
    final List<dynamic> jsonData = json.decode(data);
    questions = jsonData.map((item) => QuizQuestion.fromJson(item)).toList();
    questions.shuffle();
    setState(() {
      isLoading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    loadQuiz();
  }

  QuizQuestion currentQuestion() {
    return questions[currentQuestionIndex];
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    String title;
    switch (widget.topic) {
      case 'input_devices':
        title = context.tr('input_quiz_title');
        break;
      case 'output_devices':
        title = context.tr('output_quiz_title');
        break;
      case 'storage_devices':
        title = context.tr('storage_quiz_title');
        break;
      case 'internal_components':
        title = context.tr('internal_quiz_title');
        break;
      default:
        title = 'Quiz';
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.tr('score')}: $score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${context.tr('question')} ${currentQuestionIndex + 1} ${context.tr('of')} ${questions.length}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  LinearProgressIndicator(
                    value: (currentQuestionIndex + 1) / questions.length,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(20),
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      currentQuestion().question,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  ...currentQuestion().options.map((option) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: answerButton(option),
                    );
                  }),
                  if (answered) ...[
                    Center(
                      child: Text(
                        selectedAnswer == currentQuestion().answer
                            ? context.tr('correct')
                            : context.tr('wrong'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: nextQuestion,
                        child: Text(
                          currentQuestionIndex == questions.length - 1
                              ? context.tr('finish_quiz')
                              : context.tr('next_question'),
                          style: const TextStyle(
                            color: Colors.purple,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget answerButton(String text) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          onPressed: () {
            checkAnswer(text);
          },
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.purple,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// QUIZ COMPLETED SCREEN
////////////////////////////////////////////////////////

class QuizCompletedScreen extends StatelessWidget {
  final int score;
  final int total;
  final Widget nextLesson;
  final bool passed;
  final Widget Function() onRetake;

  const QuizCompletedScreen({
    super.key,
    required this.score,
    required this.total,
    required this.nextLesson,
    required this.passed,
    required this.onRetake,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    passed ? Icons.emoji_events : Icons.replay,
                    color: passed ? Colors.amber : Colors.white,
                    size: 100,
                  ),
                  const SizedBox(height: 25),
                  Text(
                    passed
                        ? context.tr('quiz_completed')
                        : context.tr('quiz_retry_required'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.tr('your_score'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "$score / ${total * 10}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => passed ? nextLesson : onRetake(),
                          ),
                        );
                      },
                      child: Text(
                        passed
                            ? context.tr('continue_next')
                            : context.tr('retake_quiz'),
                        style: const TextStyle(
                          color: Colors.purple,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// INPUT DEVICES LESSON PAGE
////////////////////////////////////////////////////////

class InputDevicesLessonPage extends StatefulWidget {
  const InputDevicesLessonPage({super.key});

  @override
  State<InputDevicesLessonPage> createState() => _InputDevicesLessonPageState();
}

class _InputDevicesLessonPageState extends State<InputDevicesLessonPage> {
  Map<String, dynamic>? lesson;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  Future<void> loadLesson() async {
    final String data = await rootBundle.loadString(
      'assets/lessons/input_devices.json',
    );
    setState(() {
      lesson = json.decode(data);
    });
  }

  IconData getIcon(String heading) {
    switch (heading.toLowerCase()) {
      case 'keyboard':
        return Icons.keyboard;
      case 'mouse':
        return Icons.mouse;
      case 'scanner':
        return Icons.document_scanner;
      case 'microphone':
        return Icons.mic;
      case 'webcam':
        return Icons.videocam;
      default:
        return Icons.devices;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (lesson == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      lesson!['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson!['description'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ...lesson!['content'].map<Widget>((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            getIcon(item['heading']),
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['heading'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['text'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.greenAccent),
                        SizedBox(width: 12),
                        Text(
                          "Lesson Completed",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(
                          Icons.play_circle_fill,
                          color: Colors.orangeAccent,
                        ),
                        SizedBox(width: 12),
                        Text(
                          "Interactive Demonstration",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const LessonVideoPlayer(
                videoPath: "assets/videos/input_output_devices.mp4",
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: isStartingQuiz
                      ? null
                      : () async {
                          setState(() {
                            isStartingQuiz = true;
                          });
                          await Future.delayed(
                            const Duration(milliseconds: 700),
                          );
                          if (!context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HardwareQuizScreen(
                                module: 'hardware',
                                topic: 'input_devices',
                                nextLesson: OutputDevicesLessonPage(),
                              ),
                            ),
                          );
                          setState(() {
                            isStartingQuiz = false;
                          });
                        },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: isStartingQuiz
                        ? const Row(
                            key: ValueKey("loading"),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.purple,
                                ),
                              ),
                              SizedBox(width: 15),
                              Text(
                                "Loading Quiz...",
                                style: TextStyle(
                                  color: Colors.purple,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            context.tr('start_quiz'),
                            key: const ValueKey("start"),
                            style: const TextStyle(
                              color: Colors.purple,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// OUTPUT DEVICES LESSON PAGE
////////////////////////////////////////////////////////

class OutputDevicesLessonPage extends StatefulWidget {
  const OutputDevicesLessonPage({super.key});

  @override
  State<OutputDevicesLessonPage> createState() =>
      _OutputDevicesLessonPageState();
}

class _OutputDevicesLessonPageState extends State<OutputDevicesLessonPage> {
  Map<String, dynamic>? lesson;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  Future<void> loadLesson() async {
    final String data = await rootBundle.loadString(
      'assets/lessons/output_devices.json',
    );
    setState(() {
      lesson = json.decode(data);
    });
  }

  IconData getIcon(String heading) {
    switch (heading.toLowerCase()) {
      case 'monitor':
        return Icons.monitor;
      case 'printer':
        return Icons.print;
      case 'speaker':
        return Icons.volume_up;
      case 'projector':
        return Icons.cast;
      default:
        return Icons.devices;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (lesson == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      lesson!['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson!['description'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ...lesson!['content'].map<Widget>((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            getIcon(item['heading']),
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['heading'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['text'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 30),
              const LessonVideoPlayer(
                videoPath: "assets/videos/input_output_devices.mp4",
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.greenAccent,
                      size: 70,
                    ),
                    SizedBox(height: 15),
                    Text(
                      "Lesson Completed!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "You can now test your knowledge by taking the quiz.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: isStartingQuiz
                      ? null
                      : () async {
                          setState(() {
                            isStartingQuiz = true;
                          });
                          await Future.delayed(
                            const Duration(milliseconds: 700),
                          );
                          if (!context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HardwareQuizScreen(
                                module: 'hardware',
                                topic: 'output_devices',
                                nextLesson: StorageDevicesLessonPage(),
                              ),
                            ),
                          );
                          setState(() {
                            isStartingQuiz = false;
                          });
                        },
                  child: isStartingQuiz
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: Colors.purple,
                              ),
                            ),
                            SizedBox(width: 15),
                            Text(
                              "Loading Quiz...",
                              style: TextStyle(
                                color: Colors.purple,
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          context.tr('start_quiz'),
                          style: const TextStyle(
                            color: Colors.purple,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// STORAGE DEVICES LESSON PAGE
////////////////////////////////////////////////////////

class StorageDevicesLessonPage extends StatefulWidget {
  const StorageDevicesLessonPage({super.key});

  @override
  State<StorageDevicesLessonPage> createState() =>
      _StorageDevicesLessonPageState();
}

class _StorageDevicesLessonPageState extends State<StorageDevicesLessonPage> {
  Map<String, dynamic>? lesson;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  Future<void> loadLesson() async {
    final String data = await rootBundle.loadString(
      'assets/lessons/storage_devices.json',
    );
    setState(() {
      lesson = json.decode(data);
    });
  }

  IconData getIcon(String heading) {
    switch (heading.toLowerCase()) {
      case 'hard disk drive':
        return Icons.storage;
      case 'solid state drive':
        return Icons.sd_storage;
      case 'usb flash drive':
        return Icons.usb;
      case 'optical disc':
        return Icons.album;
      case 'cloud storage':
        return Icons.cloud;
      default:
        return Icons.storage;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (lesson == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      lesson!['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson!['description'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ...lesson!['content'].map<Widget>((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            getIcon(item['heading']),
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['heading'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['text'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 30),
              const LessonVideoPlayer(
                videoPath: "assets/videos/computer_storage_devices.mp4",
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.greenAccent,
                      size: 70,
                    ),
                    SizedBox(height: 15),
                    Text(
                      "Lesson Completed!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "You can now test your knowledge by taking the quiz.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HardwareQuizScreen(
                          module: 'hardware',
                          topic: 'storage_devices',
                          nextLesson: InternalComponentsLessonPage(),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    context.tr('start_quiz'),
                    style: const TextStyle(
                      color: Colors.purple,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// INTERNAL COMPONENTS LESSON PAGE
////////////////////////////////////////////////////////

class InternalComponentsLessonPage extends StatefulWidget {
  const InternalComponentsLessonPage({super.key});

  @override
  State<InternalComponentsLessonPage> createState() =>
      _InternalComponentsLessonPageState();
}

class _InternalComponentsLessonPageState
    extends State<InternalComponentsLessonPage> {
  Map<String, dynamic>? lesson;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  Future<void> loadLesson() async {
    final String data = await rootBundle.loadString(
      'assets/lessons/internal_components.json',
    );
    setState(() {
      lesson = json.decode(data);
    });
  }

  IconData getIcon(String heading) {
    switch (heading.toLowerCase()) {
      case 'motherboard':
        return Icons.memory;
      case 'cpu':
        return Icons.developer_board;
      case 'ram':
        return Icons.sd_storage;
      case 'power supply unit':
        return Icons.power;
      case 'cooling fan':
        return Icons.air;
      default:
        return Icons.computer;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (lesson == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      lesson!['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson!['description'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ...lesson!['content'].map<Widget>((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            getIcon(item['heading']),
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['heading'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['text'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 30),
              const LessonVideoPlayer(
                videoPath: "assets/videos/internal_components.mp4",
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.greenAccent,
                      size: 70,
                    ),
                    SizedBox(height: 15),
                    Text(
                      "Lesson Completed!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "You can now test your knowledge by taking the quiz.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const HardwareQuizScreen(
                          module: 'hardware',
                          topic: 'internal_components',
                          nextLesson: HardwareCompletedScreen(),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    context.tr('start_quiz'),
                    style: const TextStyle(
                      color: Colors.purple,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// HARDWARE COMPLETED SCREEN
////////////////////////////////////////////////////////

class HardwareCompletedScreen extends StatelessWidget {
  const HardwareCompletedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.workspace_premium,
                  size: 120,
                  color: Colors.amber,
                ),
                const SizedBox(height: 25),
                Text(
                  context.tr('congratulations'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  context.tr('hardware_completed'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 20,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),
                const Icon(Icons.school, color: Colors.greenAccent, size: 80),
                const SizedBox(height: 20),
                Text(
                  context.tr('ready_for_os'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 22),
                ),
                const SizedBox(height: 50),
                SizedBox(
                  width: double.infinity,
                  height: 60,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const OperatingSystemLessonPage(),
                        ),
                      );
                    },
                    child: Text(
                      context.tr('continue'),
                      style: const TextStyle(
                        color: Colors.purple,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// OPERATING SYSTEM LESSON PAGE
////////////////////////////////////////////////////////

class OperatingSystemLessonPage extends StatefulWidget {
  const OperatingSystemLessonPage({super.key});

  @override
  State<OperatingSystemLessonPage> createState() =>
      _OperatingSystemLessonPageState();
}

class _OperatingSystemLessonPageState extends State<OperatingSystemLessonPage> {
  Map<String, dynamic>? lesson;
  String? loadError;

  @override
  void initState() {
    super.initState();
    loadLesson();
  }

  Future<void> loadLesson() async {
    try {
      final String data = await rootBundle.loadString(
        'assets/lessons/operating_systems.json',
      );
      setState(() {
        lesson = json.decode(data);
      });
    } catch (e) {
      debugPrint('Failed to load operating_systems.json: $e');
      setState(() {
        loadError = e.toString();
      });
    }
  }

  IconData getIcon(String heading) {
    switch (heading.toLowerCase()) {
      case 'what is an operating system?':
        return Icons.computer;
      case 'functions':
        return Icons.settings;
      case 'examples':
        return Icons.desktop_windows;
      default:
        return Icons.computer;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (lesson == null) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: Center(
            child: loadError == null
                ? const CircularProgressIndicator(color: Colors.white)
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.white,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Couldn't load this lesson",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          loadError!,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              loadError = null;
                            });
                            loadLesson();
                          },
                          child: const Text("Retry"),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Text(
                      lesson!['title'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lesson!['description'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 25),
              ...lesson!['content'].map<Widget>((item) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            getIcon(item['heading']),
                            color: Colors.white,
                            size: 30,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['heading'],
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['text'],
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.greenAccent),
                        SizedBox(width: 12),
                        Text(
                          "Lesson Completed",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(
                          Icons.play_circle_fill,
                          color: Colors.orangeAccent,
                        ),
                        SizedBox(width: 12),
                        Text(
                          "Interactive Demonstration",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const LessonVideoPlayer(
                videoPath: "assets/videos/operating_systems_overview.mp4",
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 60,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: isStartingQuiz
                      ? null
                      : () async {
                          setState(() {
                            isStartingQuiz = true;
                          });
                          await Future.delayed(
                            const Duration(milliseconds: 700),
                          );
                          if (!context.mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OperatingSystemQuizScreen(),
                            ),
                          );
                          setState(() {
                            isStartingQuiz = false;
                          });
                        },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: isStartingQuiz
                        ? const Row(
                            key: ValueKey("loading"),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.purple,
                                ),
                              ),
                              SizedBox(width: 15),
                              Text(
                                "Loading Quiz...",
                                style: TextStyle(
                                  color: Colors.purple,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            context.tr('start_quiz'),
                            key: const ValueKey("start"),
                            style: const TextStyle(
                              color: Colors.purple,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// OPERATING SYSTEM QUIZ SCREEN
////////////////////////////////////////////////////////

class OperatingSystemQuizScreen extends StatefulWidget {
  const OperatingSystemQuizScreen({super.key});

  @override
  State<OperatingSystemQuizScreen> createState() =>
      _OperatingSystemQuizScreenState();
}

class _OperatingSystemQuizScreenState extends State<OperatingSystemQuizScreen> {
  int score = 0;
  int currentQuestionIndex = 0;
  bool answered = false;
  String selectedAnswer = '';
  List<QuizQuestion> questions = [];
  final List<Map<String, dynamic>> questionResults = [];
  bool isLoading = true;

  void checkAnswer(String answer) {
    if (answered) return;
    setState(() {
      selectedAnswer = answer;
      answered = true;
      final isCorrect = answer == currentQuestion().answer;
      questionResults.add({
        'question': currentQuestion().question,
        'selected_answer': answer,
        'correct_answer': currentQuestion().answer,
        'is_correct': isCorrect,
      });
      if (isCorrect) {
        score += 10;
      }
    });
  }

  void nextQuestion() async {
    if (currentQuestionIndex < questions.length - 1) {
      setState(() {
        currentQuestionIndex++;
        answered = false;
        selectedAnswer = '';
      });
    } else {
      final progressProvider = Provider.of<ProgressProvider>(
        context,
        listen: false,
      );
      final passed =
          questionResults.length == questions.length &&
          questionResults.every((result) => result['is_correct'] == true);
      await progressProvider.recordQuizAttempt(
        'operating_system',
        '',
        score,
        questions.length,
        questionResults,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizCompletedScreen(
            score: score,
            total: questions.length,
            nextLesson: const OperatingSystemCompletedScreen(),
            passed: passed,
            onRetake: () => const OperatingSystemQuizScreen(),
          ),
        ),
      );
    }
  }

  Future<void> loadQuiz() async {
    final String data = await rootBundle.loadString(
      'assets/quizzes/operating_system_quiz.json',
    );
    final List<dynamic> jsonData = json.decode(data);
    questions = jsonData.map((item) => QuizQuestion.fromJson(item)).toList();
    questions.shuffle();
    setState(() {
      isLoading = false;
    });
  }

  @override
  void initState() {
    super.initState();
    loadQuiz();
  }

  QuizQuestion currentQuestion() {
    return questions[currentQuestionIndex];
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Text(
                        context.tr('os_quiz_title'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.tr('score')}: $score',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${context.tr('question')} ${currentQuestionIndex + 1} ${context.tr('of')} ${questions.length}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  LinearProgressIndicator(
                    value: (currentQuestionIndex + 1) / questions.length,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(20),
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      currentQuestion().question,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  ...currentQuestion().options.map((option) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: answerButton(option),
                    );
                  }),
                  if (answered) ...[
                    Center(
                      child: Text(
                        selectedAnswer == currentQuestion().answer
                            ? context.tr('correct')
                            : context.tr('wrong'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: nextQuestion,
                        child: Text(
                          currentQuestionIndex == questions.length - 1
                              ? context.tr('finish_quiz')
                              : context.tr('next_question'),
                          style: const TextStyle(
                            color: Colors.purple,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget answerButton(String text) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          onPressed: () {
            checkAnswer(text);
          },
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.purple,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// OPERATING SYSTEM COMPLETED SCREEN
////////////////////////////////////////////////////////

class OperatingSystemCompletedScreen extends StatelessWidget {
  const OperatingSystemCompletedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF7B2CBF), Color(0xFFFF4D9D)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: Colors.amber,
                    size: 110,
                  ),
                  const SizedBox(height: 25),
                  Text(
                    context.tr('congratulations'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    context.tr('os_completed'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 20,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 50),
                  SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: () {
                        Navigator.popUntil(context, (route) => route.isFirst);
                      },
                      child: Text(
                        context.tr('back_to_home'),
                        style: const TextStyle(
                          color: Colors.purple,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

////////////////////////////////////////////////////////
/// LESSON VIDEO PLAYER
////////////////////////////////////////////////////////

class LessonVideoPlayer extends StatefulWidget {
  final String videoPath;

  const LessonVideoPlayer({super.key, required this.videoPath});

  @override
  State<LessonVideoPlayer> createState() => _LessonVideoPlayerState();
}

class _LessonVideoPlayerState extends State<LessonVideoPlayer> {
  late VideoPlayerController controller;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  void _initializeVideo() {
    errorMessage = null;
    controller = VideoPlayerController.asset(widget.videoPath);

    controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          controller.setLooping(true);
          controller.play();
          setState(() {});
        })
        .catchError((Object error) {
          debugPrint(
            'LessonVideoPlayer failed to load "${widget.videoPath}": $error',
          );
          if (!mounted) return;
          setState(() {
            errorMessage = error.toString();
          });
        });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (errorMessage != null) {
      return Container(
        height: 250,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.orangeAccent,
                size: 36,
              ),
              const SizedBox(height: 10),
              const Text(
                "Couldn't load this video",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  setState(() {
                    _initializeVideo();
                  });
                },
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (!controller.value.isInitialized) {
      return Container(
        height: 250,
        decoration: BoxDecoration(
          color: Colors.white24,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: GestureDetector(
          onTap: () {
            setState(() {
              controller.value.isPlaying
                  ? controller.pause()
                  : controller.play();
            });
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              VideoPlayer(controller),
              if (!controller.value.isPlaying)
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.black45,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(12),
                  child: const Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
