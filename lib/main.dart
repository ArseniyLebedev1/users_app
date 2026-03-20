import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UsersApp());
}

class UsersApp extends StatelessWidget {
  const UsersApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Профиль пользователя',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isReady = false;
  bool _isLoggedIn = false;
  UserProfile _profile = const UserProfile.empty();

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final profile = UserProfile.fromPrefs(prefs);
    final loggedIn = prefs.getBool(LocalStore.keyLoggedIn) ?? false;

    setState(() {
      _profile = profile;
      _isLoggedIn = loggedIn && profile.isComplete;
      _isReady = true;
    });
  }

  Future<void> _handleLogin(UserProfile profile) async {
    await LocalStore.saveProfile(profile);
    await LocalStore.setLoggedIn(true);

    setState(() {
      _profile = profile;
      _isLoggedIn = true;
    });
  }

  Future<void> _handleLogout() async {
    await LocalStore.setLoggedIn(false);

    setState(() {
      _isLoggedIn = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_isLoggedIn) {
      return LoginScreen(
        initialProfile: _profile,
        onLogin: _handleLogin,
      );
    }

    return HomeScreen(
      profile: _profile,
      onLogout: _handleLogout,
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.initialProfile,
    required this.onLogin,
  });

  final UserProfile initialProfile;
  final Future<void> Function(UserProfile profile) onLogin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _cityController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialProfile.name);
    _emailController = TextEditingController(text: widget.initialProfile.email);
    _phoneController = TextEditingController(text: widget.initialProfile.phone);
    _cityController = TextEditingController(text: widget.initialProfile.city);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final profile = UserProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      city: _cityController.text.trim(),
    );

    await widget.onLogin(profile);

    if (!mounted) {
      return;
    }

    setState(() {
      _isSaving = false;
    });
  }

  String? _requiredField(String? value, String label) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите $label';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Введите email';
    }
    if (!text.contains('@')) {
      return 'Email должен содержать @';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Авторизация'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Введите свои данные',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Данные сохраняются локально и будут показаны на главной странице.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Имя',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) => _requiredField(value, 'имя'),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _emailController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          validator: _validateEmail,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Телефон (необязательно)',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _cityController,
                          decoration: const InputDecoration(
                            labelText: 'Город (необязательно)',
                            prefixIcon: Icon(Icons.location_city_outlined),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ? null : _submit,
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.lock_open_outlined),
                            label: Text(
                              _isSaving ? 'Сохранение...' : 'Сохранить и войти',
                            ),
                          ),
                        ),
                      ],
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

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    required this.onLogout,
  });

  final UserProfile profile;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Главная'),
        actions: [
          TextButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout),
            label: const Text('Выйти'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Добро пожаловать, ${profile.name}!',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'Ваши данные сохранены локально на устройстве.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                InfoCard(
                  label: 'Имя',
                  value: profile.name,
                  icon: Icons.person_outline,
                ),
                InfoCard(
                  label: 'Email',
                  value: profile.email,
                  icon: Icons.alternate_email,
                ),
                InfoCard(
                  label: 'Телефон',
                  value: profile.phone,
                  icon: Icons.phone_outlined,
                ),
                InfoCard(
                  label: 'Город',
                  value: profile.city,
                  icon: Icons.location_city_outlined,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        subtitle: Text(value.isEmpty ? '—' : value),
      ),
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.city,
  });

  const UserProfile.empty()
      : name = '',
        email = '',
        phone = '',
        city = '';

  final String name;
  final String email;
  final String phone;
  final String city;

  bool get isComplete => name.trim().isNotEmpty && email.trim().isNotEmpty;

  factory UserProfile.fromPrefs(SharedPreferences prefs) {
    return UserProfile(
      name: prefs.getString(LocalStore.keyName) ?? '',
      email: prefs.getString(LocalStore.keyEmail) ?? '',
      phone: prefs.getString(LocalStore.keyPhone) ?? '',
      city: prefs.getString(LocalStore.keyCity) ?? '',
    );
  }
}

class LocalStore {
  static const String keyLoggedIn = 'logged_in';
  static const String keyName = 'name';
  static const String keyEmail = 'email';
  static const String keyPhone = 'phone';
  static const String keyCity = 'city';

  static Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyName, profile.name);
    await prefs.setString(keyEmail, profile.email);
    await prefs.setString(keyPhone, profile.phone);
    await prefs.setString(keyCity, profile.city);
  }

  static Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyLoggedIn, value);
  }
}
