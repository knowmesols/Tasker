import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'store.dart';
import 'i18n.dart' show langN, isRtl;
import 'theme.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'screens/tasks.dart';
import 'screens/projects.dart';
import 'screens/files.dart';
import 'screens/team.dart';
import 'screens/misc.dart';

class _Lifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    store.setPresence(state == AppLifecycleState.resumed);
  }
}

final AppStore store = AppStore();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  WidgetsBinding.instance.addObserver(_Lifecycle());
  await store.load();
  runApp(const TaskerApp());
}

class TaskerApp extends StatelessWidget {
  const TaskerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final dark = store.themeMode == 'Dark';
        return MaterialApp(
          title: 'Tasker',
          debugShowCheckedModeBanner: false,
          builder: (context, child) => ValueListenableBuilder<String>(
            valueListenable: langN,
            builder: (_, __, ___) => Directionality(textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr, child: child!),
          ),
          theme: buildTheme(dark),
          initialRoute: '/splash',
          onGenerateRoute: (s) {
            final a = s.arguments;
            Widget w;
            switch (s.name) {
              case '/splash': w = const SplashScreen(); break;
              case '/welcome': w = const WelcomeScreen(); break;
              case '/onboarding': w = const OnboardingScreen(); break;
              case '/login': w = const LoginScreen(); break;
              case '/register': w = const RegisterScreen(); break;
              case '/forgot': w = const ForgotScreen(); break;
              case '/loading': w = const LoadingScreen(); break;
              case '/home': w = const HomeScreen(); break;
              case '/today': w = const TodayScreen(); break;
              case '/calendar': w = const CalendarScreen(); break;
              case '/task': w = TaskDetailsScreen(taskId: a as String); break;
              case '/edit-task': w = EditTaskScreen(taskId: a as String); break;
              case '/add-task': w = AddTaskScreen(projectId: a as String?); break;
              case '/add-project': w = const AddProjectScreen(); break;
              case '/projects': w = const AllProjectsScreen(); break;
              case '/project': w = ProjectScreen(projectId: a as String); break;
              case '/activity': w = const ProjectActivityScreen(); break;
              case '/notifications': w = const NotificationsScreen(); break;
              case '/notif-settings': w = const NotifSettingsScreen(); break;
              case '/files': w = const FilesScreen(); break;
              case '/upload': w = const UploadScreen(); break;
              case '/share': w = ShareScreen(fileId: a as String); break;
              case '/file': w = FileDetailsScreen(fileId: a as String); break;
              case '/team': w = const TeamScreen(); break;
              case '/member': w = MemberScreen(initial: (a as int?) ?? 1); break;
              case '/invite': w = const InviteScreen(); break;
              case '/chat': w = ChatScreen(peer: a as Member); break;
              case '/search': w = const SearchScreen(); break;
              case '/settings': w = const SettingsScreen(); break;
              case '/edit-profile': w = const EditProfileScreen(); break;
              case '/privacy': w = const PrivacyScreen(); break;
              case '/appearance': w = const AppearanceScreen(); break;
              case '/help': w = const HelpScreen(); break;
              case '/success': w = SuccessScreen(projectId: a as String?); break;
              case '/empty': w = const EmptyScreen(); break;
              case '/offline': w = const OfflineScreen(); break;
              case '/error': w = const ErrorScreen(); break;
              default: w = const ErrorScreen();
            }
            return MaterialPageRoute(builder: (_) => w, settings: s);
          },
        );
      },
    );
  }
}

// Silence unused import warning for theme helpers in release builds.
// ignore: unused_element
TextStyle _unused() => ts(12);
