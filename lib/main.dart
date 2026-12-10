import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Подключаем Supabase
  await Supabase.initialize(
    url: 'https://jelbapbjxzuqeimkwsen.supabase.co',
    publishableKey: 'sb_publishable_87_6sK-L0b_UYb8mgZ3gUA_10nybP',
  );

  // Подключаем Firebase
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyAepai0V-KW92h5Q41GSQCxjWBqZkfY3-M',
      authDomain: 'mobiledevelopment-93ef7.firebaseapp.com',
      databaseURL: 'https://mobiledevelopment-93ef7-default-rtdb.firebaseio.com',
      projectId: 'mobiledevelopment-93ef7',
      storageBucket: 'mobiledevelopment-93ef7.firebasestorage.app',
      messagingSenderId: '530535962521',
      appId: '1:530535962521:web:5b2ccc09b0c1e9c6c56508',
    ),
  );

  runApp(const MyApp());
}

// Главный класс приложения
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AuthPage(),
    );
  }
}

// Страница авторизации
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {

  // ================= SUPABASE =================

  final supabase = Supabase.instance.client;

  final supName = TextEditingController();
  final supEmail = TextEditingController();
  final supPassword = TextEditingController();

  User? supUser;

  String supStatus = 'Не авторизован';

  List<Map<String, dynamic>> supUsers = [];

  // ================= FIREBASE =================

  final firebaseAuth = fb.FirebaseAuth.instance;
  final firebaseDB = FirebaseFirestore.instance;

  final fbName = TextEditingController();
  final fbEmail = TextEditingController();
  final fbPassword = TextEditingController();

  fb.User? fbUser;

  String fbStatus = 'Не авторизован';

  List<Map<String, dynamic>> fbUsers = [];

  // Проверяем авторизацию при запуске
  @override
  void initState() {
    super.initState();

    // Проверяем Supabase
    supabase.auth.onAuthStateChange.listen((data) {
      setState(() {
        supUser = data.session?.user;
      });

      if (supUser != null) {
        loadSupabaseUsers();
      }
    });

    // Проверяем Firebase
    firebaseAuth.authStateChanges().listen((user) {
      setState(() {
        fbUser = user;
      });

      if (fbUser != null) {
        loadFirebaseUsers();
      }
    });
  }

  // ================= SUPABASE =================

  // Регистрация Supabase
  Future<void> supabaseRegister() async {
    try {
      final result = await supabase.auth.signUp(
        email: supEmail.text.trim(),
        password: supPassword.text.trim(),
        data: {
          'full_name': supName.text.trim(),
        },
      );

      if (result.session != null) {
        setState(() {
          supUser = result.user;
          supStatus = 'Регистрация успешна';
        });

        loadSupabaseUsers();
      } else {
        setState(() {
          supStatus = 'Проверьте почту для подтверждения регистрации';
        });
      }
    } catch (e) {
      setState(() {
        supStatus = 'Ошибка: $e';
      });
    }
  }

  // Вход в Supabase
  Future<void> supabaseLogin() async {
    try {
      final result = await supabase.auth.signInWithPassword(
        email: supEmail.text.trim(),
        password: supPassword.text.trim(),
      );

      setState(() {
        supUser = result.user;
        supStatus = 'Вы успешно вошли';
      });

      loadSupabaseUsers();
    } catch (e) {
      setState(() {
        supStatus = 'Ошибка: $e';
      });
    }
  }

  // Вход через Google или GitHub в Supabase
  Future<void> supabaseSocialLogin(String provider) async {
    try {
      if (provider == 'google') {
        await supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
        );
      } else {
        await supabase.auth.signInWithOAuth(
          OAuthProvider.github,
          redirectTo: Uri.base.origin,
        );
      }
    } catch (e) {
      setState(() {
        supStatus = 'Ошибка: $e';
      });
    }
  }

  // Получение пользователей Supabase
  Future<void> loadSupabaseUsers() async {
    try {
      final data = await supabase.from('users').select();

      setState(() {
        supUsers = List<Map<String, dynamic>>.from(data);
      });
    } catch (e) {
      setState(() {
        supStatus = 'Ошибка загрузки пользователей: $e';
      });
    }
  }

  // Выход из Supabase
  Future<void> supabaseLogout() async {
    await supabase.auth.signOut();

    setState(() {
      supUser = null;
      supUsers = [];
      supStatus = 'Вы вышли из аккаунта';
    });
  }

  // ================= FIREBASE =================

  // Регистрация Firebase
  Future<void> firebaseRegister() async {
    try {
      final result = await firebaseAuth.createUserWithEmailAndPassword(
        email: fbEmail.text.trim(),
        password: fbPassword.text.trim(),
      );

      // Сохраняем имя пользователя
      await result.user?.updateDisplayName(fbName.text.trim());

      // Записываем пользователя в Firestore
      await firebaseDB.collection('users').doc(result.user!.uid).set({
        'name': fbName.text.trim(),
        'email': fbEmail.text.trim(),
      });

      setState(() {
        fbUser = result.user;
        fbStatus = 'Регистрация успешна';
      });

      loadFirebaseUsers();
    } catch (e) {
      setState(() {
        fbStatus = 'Ошибка: $e';
      });
    }
  }

  // Вход в Firebase
  Future<void> firebaseLogin() async {
    try {
      final result = await firebaseAuth.signInWithEmailAndPassword(
        email: fbEmail.text.trim(),
        password: fbPassword.text.trim(),
      );

      // Сохраняем пользователя в Firestore, если его там ещё нет
      if (result.user != null) {
        await saveFirebaseUser(result.user!);
      }

      setState(() {
        fbUser = result.user;
        fbStatus = 'Вы успешно вошли';
      });

      // Показываем уведомление после успешного входа
      if (result.user != null) {
        showFirebaseLoginNotification(result.user!, 'Email');
      }

      await loadFirebaseUsers();
    } catch (e) {
      setState(() {
        fbStatus = 'Ошибка: $e';
      });
    }
  }

  // Вход через Google или GitHub в Firebase
  Future<void> firebaseSocialLogin(String provider) async {
    try {
      String providerName = 'GitHub';

      if (provider == 'google') {
        providerName = 'Google';

        await firebaseAuth.signInWithPopup(
          fb.GoogleAuthProvider(),
        );
      } else {
        await firebaseAuth.signInWithPopup(
          fb.GithubAuthProvider(),
        );
      }

      fbUser = firebaseAuth.currentUser;

      if (fbUser != null) {
        await saveFirebaseUser(fbUser!);

        setState(() {
          fbStatus = 'Вы успешно вошли';
        });

        // Показываем уведомление после входа через Google или GitHub
        showFirebaseLoginNotification(fbUser!, providerName);

        await loadFirebaseUsers();
      }
    } catch (e) {
      setState(() {
        fbStatus = 'Ошибка: $e';
      });
    }
  }

  // Уведомление об успешном входе в Firebase
  void showFirebaseLoginNotification(fb.User user, String providerName) {
    final name = user.displayName?.isNotEmpty == true
        ? user.displayName!
        : 'Пользователь';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF252A33),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: Color(0xFF367D60),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ВХОД ВЫПОЛНЕН',
                      style: TextStyle(
                        color: Color(0xFF9AD9B8),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    Text(
                      '${user.email ?? ''} • $providerName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFBFC5CE),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'OK',
            textColor: const Color(0xFF9AD9B8),
            onPressed: () {},
          ),
        ),
      );
  }

  // Сохранение пользователя в Firestore
  Future<void> saveFirebaseUser(fb.User user) async {
    await firebaseDB.collection('users').doc(user.uid).set({
      'name': user.displayName ?? '',
      'email': user.email ?? '',
    });
  }

  // Получение пользователей Firebase
  Future<void> loadFirebaseUsers() async {
    try {
      final result = await firebaseDB.collection('users').get();

      setState(() {
        fbUsers = [];

        for (var document in result.docs) {
          fbUsers.add(document.data());
        }
      });
    } catch (e) {
      setState(() {
        fbStatus = 'Ошибка загрузки пользователей: $e';
      });
    }
  }

  // Выход из Firebase
  Future<void> firebaseLogout() async {
    await firebaseAuth.signOut();

    setState(() {
      fbUser = null;
      fbUsers = [];
      fbStatus = 'Вы вышли из аккаунта';
    });
  }

  // Освобождаем контроллеры
  @override
  void dispose() {
    supName.dispose();
    supEmail.dispose();
    supPassword.dispose();

    fbName.dispose();
    fbEmail.dispose();
    fbPassword.dispose();

    super.dispose();
  }

  // ================= ИНТЕРФЕЙС =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Авторизация'),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [

            // ========== SUPABASE ==========

            const Text(
              'Supabase',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (supUser == null) ...[

              Row(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      supabaseSocialLogin('google');
                    },
                    child: const Text('Google'),
                  ),

                  const SizedBox(width: 8),

                  ElevatedButton(
                    onPressed: () {
                      supabaseSocialLogin('github');
                    },
                    child: const Text('GitHub'),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              const Text('Обычная авторизация'),

              TextField(
                controller: supName,
                decoration: const InputDecoration(
                  labelText: 'Имя',
                ),
              ),

              TextField(
                controller: supEmail,
                decoration: const InputDecoration(
                  labelText: 'Email',
                ),
              ),

              TextField(
                controller: supPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  ElevatedButton(
                    onPressed: supabaseRegister,
                    child: const Text('Регистрация'),
                  ),

                  const SizedBox(width: 8),

                  ElevatedButton(
                    onPressed: supabaseLogin,
                    child: const Text('Войти'),
                  ),
                ],
              ),

            ] else ...[

              Text(
                supUser!.userMetadata?['full_name'] ??
                    supUser!.email ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(supUser!.email ?? ''),

              const SizedBox(height: 10),

              const Text('Пользователи Supabase'),

              for (var user in supUsers)
                Text(
                  '${user['name']} - ${user['email']}',
                ),

              ElevatedButton(
                onPressed: supabaseLogout,
                child: const Text('Выйти'),
              ),
            ],

            Text(
              supStatus,
              style: const TextStyle(color: Colors.grey),
            ),

            const Divider(
              height: 40,
              thickness: 2,
            ),

            // ========== FIREBASE ==========

            const Text(
              'Firebase',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 10),

            if (fbUser == null) ...[

              Row(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      firebaseSocialLogin('google');
                    },
                    child: const Text('Google'),
                  ),

                  const SizedBox(width: 8),

                  ElevatedButton(
                    onPressed: () {
                      firebaseSocialLogin('github');
                    },
                    child: const Text('GitHub'),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              const Text('Обычная авторизация'),

              TextField(
                controller: fbName,
                decoration: const InputDecoration(
                  labelText: 'Имя',
                ),
              ),

              TextField(
                controller: fbEmail,
                decoration: const InputDecoration(
                  labelText: 'Email',
                ),
              ),

              TextField(
                controller: fbPassword,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  ElevatedButton(
                    onPressed: firebaseRegister,
                    child: const Text('Регистрация'),
                  ),

                  const SizedBox(width: 8),

                  ElevatedButton(
                    onPressed: firebaseLogin,
                    child: const Text('Войти'),
                  ),
                ],
              ),

            ] else ...[

              Text(
                fbUser!.displayName ?? fbUser!.email ?? '',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(fbUser!.email ?? ''),

              const SizedBox(height: 10),

              const Text('Пользователи Firebase'),

              for (var user in fbUsers)
                Text(
                  '${user['name']} - ${user['email']}',
                ),

              ElevatedButton(
                onPressed: firebaseLogout,
                child: const Text('Выйти'),
              ),
            ],

            Text(
              fbStatus,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}