import 'package:flutter/material.dart';

class Translations {
  static final Map<String, Map<String, String>> _translations = {
    'en': {
      // General
      'app_title': 'Digital Literacy App',
      'welcome': 'Welcome!',
      'welcome_learner': 'Welcome Learner 👋',
      'welcome_back': 'Welcome Back 👋',
      // FIX: main.dart's SplashScreen calls context.tr('splash_subtitle')
      // but this key didn't exist, so it rendered the literal string
      // "splash_subtitle" on screen instead of real copy.
      'splash_subtitle':
          'Learn essential computer and digital skills at your own pace.',
      'welcome_message':
          'In this module you will learn about the physical components of a computer and understand how they work together to receive, process, store and display information.',
      'learning_outcomes': 'Learning Outcomes',
      'identify_input': '✓ Identify input devices',
      'explain_output': '✓ Explain output devices',
      'describe_storage': '✓ Describe storage devices',
      'recognize_internal': '✓ Recognize internal computer components',

      // Navigation
      'lessons': 'Lessons',
      'progress': 'Progress',
      'continue_learning': 'Ready to continue learning?',
      'choose_lesson': 'Choose a lesson category',
      // FIX: LessonSelectionScreen calls context.tr('choose_category'),
      // not 'choose_lesson'. Keeping both keys so nothing else that may
      // reference 'choose_lesson' breaks.
      'choose_category': 'Choose a lesson category',
      'back': 'Back',
      'continue': 'Continue',
      'finish': 'Finish',

      // Lessons
      'computer_hardware': 'Computer Hardware',
      'computer_hardware_sub': 'Learn about physical computer components',
      // FIX: LessonSelectionScreen calls context.tr('hardware_subtitle'),
      // not 'computer_hardware_sub'.
      'hardware_subtitle': 'Learn about physical computer components',
      'operating_systems': 'Operating Systems',
      'operating_systems_sub': 'Understand how operating systems work',
      // FIX: LessonSelectionScreen calls context.tr('os_subtitle'), not
      // 'operating_systems_sub'.
      'os_subtitle': 'Understand how operating systems work',

      // Hardware Topics
      'input_devices': 'Input Devices',
      'output_devices': 'Output Devices',
      'storage_devices': 'Storage Devices',
      'internal_components': 'Internal Components',
      'tap_to_begin': 'Tap here to begin Learning',
      'module_locked': 'Complete previous module to unlock',
      // FIX: both LessonSelectionScreen and HardwareLessonScreen call
      // context.tr('locked_message'), not 'module_locked'.
      'locked_message': 'Complete previous module to unlock',
      // FIX: HardwareLessonScreen's _buildTopicCard calls
      // context.tr('completed_review') for finished topics; key was missing.
      'completed_review': 'Completed — tap to review',

      // Quiz
      'start_quiz': 'Start Quiz',
      'loading_quiz': 'Loading Quiz...',
      'score': 'Score',
      'question': 'Question',
      'of': 'of',
      'correct': 'Correct! 🎉',
      'wrong': 'Wrong! ❌',
      'next_question': 'Next Question',
      'finish_quiz': 'Finish Quiz',
      'quiz_completed': 'Quiz Completed!',
      'quiz_retry_required': 'Review and Retake',
      'retake_quiz': 'Retake Quiz',
      'your_score': 'Your Score',
      'continue_next_lesson': 'Continue to Next Lesson',
      // FIX: QuizCompletedScreen calls context.tr('continue_next'), not
      // 'continue_next_lesson'.
      'continue_next': 'Continue to Next Lesson',
      // FIX: HardwareQuizScreen/OperatingSystemQuizScreen build per-topic
      // quiz titles via context.tr('input_quiz_title') etc; none existed.
      'input_quiz_title': 'Input Devices Quiz',
      'output_quiz_title': 'Output Devices Quiz',
      'storage_quiz_title': 'Storage Devices Quiz',
      'internal_quiz_title': 'Internal Components Quiz',
      'os_quiz_title': 'Operating Systems Quiz',

      // Progress
      'your_progress': 'Your Progress',
      'track_progress': 'Track your learning journey',
      // FIX: ProgressScreen calls context.tr('track_journey') (HomeScreen
      // separately uses 'track_progress' for a different subtitle) — both
      // keys are needed since they're used in different places.
      'track_journey': 'Track your learning journey',
      'total_score': 'Total Score',
      'modules_completed': 'Modules Completed',
      'hardware_progress': 'Hardware Progress',
      'os_progress': 'Operating System',

      // Home screen
      // FIX: HomeScreen calls context.tr('hi_learner'),
      // context.tr('ready_to_continue'), context.tr('progress_summary'),
      // and context.tr('start_interactive') — none of these existed.
      'hi_learner': 'Hi, Learner! 👋',
      'ready_to_continue': 'Ready to continue learning?',
      'progress_summary': 'Modules Completed',
      'start_interactive': 'Start an interactive lesson',

      // Hardware lesson screen
      // FIX: HardwareLessonScreen's app bar title calls
      // context.tr('hardware_module'); key was missing.
      'hardware_module': 'Hardware Module',

      // Language
      'english': 'English',
      'swahili': 'Swahili',
      'language': 'Language',

      // Login
      'email': 'Email Address',
      'password': 'Password',
      'forgot_password': 'Forgot Password?',
      'log_in': 'Log In',
      'new_learner': 'New learner? ',
      'sign_up': 'Sign Up',
      'enter_email': 'Please enter your email',
      'valid_email': 'Enter a valid email',
      'enter_password': 'Please enter your password',
      'min_password': 'Minimum 6 characters required',
      'uppercase_required': 'Must contain uppercase letter',
      'special_char_required': 'Must contain special character',
      // FIX: LoginScreen's subtitle calls context.tr('login_subtitle');
      // key was missing.
      'login_subtitle': 'Log in to continue your learning journey.',

      // Lesson completion
      'lesson_completed': 'Lesson Completed!',
      'lesson_completed_message':
          'You can now test your knowledge by taking the quiz.',
      'congratulations': 'Congratulations!',
      'hardware_completed':
          'You have successfully completed the Hardware Module.',
      'os_completed':
          'You have successfully completed the Operating Systems Module.',
      'ready_for_os': 'Ready for the Operating Systems Module?',
      'back_to_home': 'Back to Home',

      // Interactive
      'interactive_demo': 'Interactive Demonstration',
    },
    'sw': {
      // General
      'app_title': 'Programu ya Kujifunza Dijitali',
      'welcome': 'Karibu!',
      'welcome_learner': 'Karibu Mwanafunzi 👋',
      'welcome_back': 'Karibu Tena 👋',
      'splash_subtitle':
          'Jifunze ujuzi muhimu wa kompyuta na kidijitali kwa kasi yako mwenyewe.',
      'welcome_message':
          'Katika moduli hii utajifunza kuhusu vipengele vya kimwili vya kompyuta na kuelewa jinsi vinavyofanya kazi pamoja kupokea, kuchakata, kuhifadhi na kuonyesha taarifa.',
      'learning_outcomes': 'Matokeo ya Kujifunza',
      'identify_input': '✓ Tambua vifaa vya kuingiza data',
      'explain_output': '✓ Eleza vifaa vya kutoa data',
      'describe_storage': '✓ Eleza vifaa vya kuhifadhi',
      'recognize_internal': '✓ Tambua vipengele vya ndani vya kompyuta',

      // Navigation
      'lessons': 'Masomo',
      'progress': 'Maendeleo',
      'continue_learning': 'Tayari kuendelea na kujifunza?',
      'choose_lesson': 'Chagua kategoria ya somo',
      'choose_category': 'Chagua kategoria ya somo',
      'back': 'Rudi',
      'continue': 'Endelea',
      'finish': 'Maliza',

      // Lessons
      'computer_hardware': 'Vifaa vya Kompyuta',
      'computer_hardware_sub':
          'Jifunze kuhusu vipengele vya kimwili vya kompyuta',
      'hardware_subtitle': 'Jifunze kuhusu vipengele vya kimwili vya kompyuta',
      'operating_systems': 'Mifumo ya Uendeshaji',
      'operating_systems_sub':
          'Elewa jinsi mifumo ya uendeshaji inavyofanya kazi',
      'os_subtitle': 'Elewa jinsi mifumo ya uendeshaji inavyofanya kazi',

      // Hardware Topics
      'input_devices': 'Vifaa vya Kuingiza',
      'output_devices': 'Vifaa vya Kutoa',
      'storage_devices': 'Vifaa vya Kuhifadhi',
      'internal_components': 'Vipengele vya Ndani',
      'tap_to_begin': 'Bonyeza hapa kuanza kujifunza',
      'module_locked': 'Kamilisha moduli iliyotangulia kufungua',
      'locked_message': 'Kamilisha moduli iliyotangulia kufungua',
      'completed_review': 'Imekamilika — bonyeza kupitia tena',

      // Quiz
      'start_quiz': 'Anza Jaribio',
      'loading_quiz': 'Inapakia Jaribio...',
      'score': 'Alama',
      'question': 'Swali',
      'of': 'kati ya',
      'correct': 'Sahihi! 🎉',
      'wrong': 'Sio Sahihi! ❌',
      'next_question': 'Swali Linalofuata',
      'finish_quiz': 'Maliza Jaribio',
      'quiz_completed': 'Jaribio Limekamilika!',
      'quiz_retry_required': 'Pitia na Jaribu Tena',
      'retake_quiz': 'Rudia Jaribio',
      'your_score': 'Alama Yako',
      'continue_next_lesson': 'Endelea kwenye Somo Linalofuata',
      'continue_next': 'Endelea kwenye Somo Linalofuata',
      'input_quiz_title': 'Jaribio la Vifaa vya Kuingiza',
      'output_quiz_title': 'Jaribio la Vifaa vya Kutoa',
      'storage_quiz_title': 'Jaribio la Vifaa vya Kuhifadhi',
      'internal_quiz_title': 'Jaribio la Vipengele vya Ndani',
      'os_quiz_title': 'Jaribio la Mifumo ya Uendeshaji',

      // Progress
      'your_progress': 'Maendeleo Yako',
      'track_progress': 'Fuatilia safari yako ya kujifunza',
      'track_journey': 'Fuatilia safari yako ya kujifunza',
      'total_score': 'Alama Jumla',
      'modules_completed': 'Moduli Zilizokamilishwa',
      'hardware_progress': 'Maendeleo ya Vifaa',
      'os_progress': 'Mfumo wa Uendeshaji',

      // Home screen
      'hi_learner': 'Habari, Mwanafunzi! 👋',
      'ready_to_continue': 'Tayari kuendelea na kujifunza?',
      'progress_summary': 'Moduli Zilizokamilishwa',
      'start_interactive': 'Anza somo shirikishi',

      // Hardware lesson screen
      'hardware_module': 'Moduli ya Vifaa vya Kompyuta',

      // Language
      'english': 'Kiingereza',
      'swahili': 'Kiswahili',
      'language': 'Lugha',

      // Login
      'email': 'Barua pepe',
      'password': 'Nenosiri',
      'forgot_password': 'Umesahau Nenosiri?',
      'log_in': 'Ingia',
      'new_learner': 'Mwanafunzi mpya? ',
      'sign_up': 'Jisajili',
      'enter_email': 'Tafadhali ingiza barua pepe yako',
      'valid_email': 'Ingiza barua pepe sahihi',
      'enter_password': 'Tafadhali ingiza nenosiri lako',
      'min_password': 'Herufi 6 minimum zinahitajika',
      'uppercase_required': 'Lazima iwe na herufi kubwa',
      'special_char_required': 'Lazima iwe na herufi maalum',
      'login_subtitle': 'Ingia ili kuendelea na safari yako ya kujifunza.',

      // Lesson completion
      'lesson_completed': 'Somo Limekamilika!',
      'lesson_completed_message':
          'Sasa unaweza kujaribu maarifa yako kwa kufanya jaribio.',
      'congratulations': 'Hongera!',
      'hardware_completed': 'Umekamilisha Moduli ya Vifaa vya Kompyuta.',
      'os_completed': 'Umekamilisha Moduli ya Mifumo ya Uendeshaji.',
      'ready_for_os': 'Uko tayari kwa Moduli ya Mifumo ya Uendeshaji?',
      'back_to_home': 'Rudi Nyumbani',

      // Interactive
      'interactive_demo': 'Maonyesho Shirikishi',
    },
  };

  static String translate(BuildContext context, String key) {
    final locale = Localizations.localeOf(context).languageCode;
    final language = _translations[locale] ?? _translations['en']!;
    return language[key] ?? _translations['en']![key] ?? key;
  }
}

// FIX: main.dart calls `context.tr('some_key')` throughout (e.g.
// `context.tr('welcome_learner')`), but this extension method never
// existed in this file — only the static `Translations.translate(context,
// key)` method did. Without this extension, main.dart would fail to
// compile with "The method 'tr' isn't defined for the type 'BuildContext'".
extension TranslationExtension on BuildContext {
  String tr(String key) => Translations.translate(this, key);
}
