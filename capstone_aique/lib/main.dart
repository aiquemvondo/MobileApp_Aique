import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User;
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';
import 'firebase_options.dart';

import 'features/users/providers/auth_provider.dart';

import 'features/reminders/providers/reminder_provider.dart';
import 'features/reminders/repository/reminder_repository.dart';
import 'features/reminders/services/sqlite_service.dart';
import 'features/reminders/services/firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),

        Provider<ReminderRepository>(
          create: (_) => ReminderRepository(
            localService: SqliteService(),
            cloudService: FirestoreService(),
          ),
          dispose: (_, repository) {
            repository.close();
          },
        ),

        StreamProvider<User?>(
          create: (_) => FirebaseAuth.instance.authStateChanges(),
          initialData: null,
        ),

        ChangeNotifierProxyProvider<User?, ReminderProvider>(
          create: (context) =>
              ReminderProvider(context.read<ReminderRepository>()),
          update: (context, user, previous) {
            final provider =
                previous ??
                ReminderProvider(context.read<ReminderRepository>());

            if (user == null) {
              provider.clearReminders();
            }

            return provider;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    _router = AppRouter.createRouter(context.read<AuthProvider>());
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'GotYouCovered',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
    );
  }
}
