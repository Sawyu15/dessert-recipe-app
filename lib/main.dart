import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

void main() {
  runApp(const DessertRecipeApp());
}

class DessertRecipeApp extends StatelessWidget {
  const DessertRecipeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Dessert Recipe App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE89AAE),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF8F3),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

//////SPLASH SCREEN /////////

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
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
            colors: [Color(0xFFFFE5EC), Color(0xFFFFF8F3)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cake_rounded, size: 110, color: Color(0xFFD66B88)),
            SizedBox(height: 24),
            Text(
              'Make your own dessert',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8C4358),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Sweet moments start here',
              style: TextStyle(fontSize: 15, color: Color(0xFF9B7480)),
            ),
            SizedBox(height: 30),
            CircularProgressIndicator(color: Color(0xFFD66B88)),
          ],
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedIndex = 0;

  final List<Widget> screens = const [
    HomeScreen(),
    ProfileScreen(),
    ContactScreen(),
    AdminScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.contact_mail_outlined),
            selectedIcon: Icon(Icons.contact_mail),
            label: 'Contact',
          ),
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings),
            label: 'Admin',
          ),
        ],
      ),
    );
  }
}

// ADMIN SCREEN
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _hidePassword = true;
  String? _adminToken;

  static const String baseUrl = 'http://10.0.2.2:3000';

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _adminLogin() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      _showMessage('Enter your admin username and password.');
      return;
    }

    setState(() => _loading = true);

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/admin/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['token'] != null) {
        if (!mounted) return;

        setState(() {
          _adminToken = data['token'];
          _passwordController.clear();
        });
      } else {
        _showMessage(
          data['message']?.toString() ?? 'Admin login failed.',
        );
      }
    } catch (e) {
      _showMessage(
        'Cannot connect to backend. Make sure server.js is running.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_adminToken != null) {
      return AdminUsersScreen(
        token: _adminToken!,
        onLogout: () {
          setState(() => _adminToken = null);
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Login'),
        backgroundColor: Colors.pink.shade100,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: 90,
                  color: Colors.pink.shade300,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Dessert Recipe Administration',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _usernameController,
                  decoration: const InputDecoration(
                    labelText: 'Admin Username',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _passwordController,
                  obscureText: _hidePassword,
                  decoration: InputDecoration(
                    labelText: 'Admin Password',
                    prefixIcon: const Icon(Icons.lock),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => _hidePassword = !_hidePassword);
                      },
                    ),
                  ),
                  onSubmitted: (_) => _adminLogin(),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _adminLogin,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _loading
                          ? const CircularProgressIndicator()
                          : const Text('Log In as Admin'),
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

class AdminUsersScreen extends StatefulWidget {
  final String token;
  final VoidCallback onLogout;

  const AdminUsersScreen({
    super.key,
    required this.token,
    required this.onLogout,
  });

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  static const String baseUrl = 'http://10.0.2.2:3000';

  List<Map<String, dynamic>> _users = [];
  bool _loading = true;
  String? _error;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${widget.token}',
      };

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    if (!mounted) return;
    setState(() {
       _loading = true;
       _error = null;
        });

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/users'),
        headers: _headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final list = data is Map ? data['users'] : null;

        if (list is! List) {
          throw Exception('Unexpected users response.');
        }

        if (!mounted) return;

        setState(() {
          _users = list
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        });
      } else {
        throw Exception(
          data is Map
              ? data['message'] ?? 'Could not load users.'
              : 'Could not load users.',
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } 
    finally {
      if (mounted) {
        setState (() {
          _loading = false;
        });
      }
    } 
  } //close _loadusers 



  void message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
  //////////replace 
   Future<Map<String, String>?> showUserDialog({
    Map<String, dynamic>? user,
  }) async {
    final isEditing = user != null;

    final nameController = TextEditingController(
      text: user?['name']?.toString() ?? '',
    );
    final emailController = TextEditingController(
      text: user?['email']?.toString() ?? '',
    );
    final passwordController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isEditing ? 'Edit User' : 'Create User'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isEditing)
                  Text(
                    'User ID: ${user['id']}',
                    style: const TextStyle(color: Colors.grey),
                  )
                else
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                    ),
                  ),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                  ),
                ),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: isEditing
                        ? 'New Password (optional)'
                        : 'Password (min. 8 characters)',
                  ),
                ),
                if (isEditing)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Leave password blank to keep the current password.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final email = emailController.text.trim();
                final password = passwordController.text;

                if (!isEditing && name.isEmpty) {
                  message('Enter the user name.');
                  return;
                }

                if (email.isEmpty || !email.contains('@')) {
                  message('Enter a valid email.');
                  return;
                }

                if (!isEditing && password.length < 8) {
                  message('Password must be at least 8 characters.');
                  return;
                }

                if (isEditing &&
                    password.isNotEmpty &&
                    password.length < 8) {
                  message('New password must be at least 8 characters.');
                  return;
                }

                Navigator.pop(dialogContext, {
                  if (!isEditing) 'name': name,
                  'email': email,
                  if (password.isNotEmpty) 'password': password,
                });
              },
              child: Text(isEditing ? 'Save' : 'Create'),
            ),
          ],
        );
      },
    );
   WidgetsBinding.instance.addPostFrameCallback((_) { 
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
   });
    return result;
  }

 
////////////replace
  
  Future<void> createUser() async {
  final fields = await showUserDialog();
  if (fields == null || !mounted) return;

  try {
    final response = await http.post(
      Uri.parse('$baseUrl/api/users'),
      headers: _headers,
      body: jsonEncode(fields),
    );

    final data = jsonDecode(response.body);

    if (!mounted) return;

    if (response.statusCode == 201) {
      message('User created successfully.');
      await _loadUsers();
    } else {
      message(
        data is Map
            ? data['message']?.toString() ?? 'Could not create user.'
            : 'Could not create user.',
      );
    }
  } catch (e) {
    if (!mounted) return;
    message('Create failed: $e');
  }
}


//////////
  Future<void> editUser(Map<String, dynamic> user) async {
    final fields = await showUserDialog(user: user);
    if (fields == null) return;

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/api/users/${user['id']}'),
        headers: _headers,
        body: jsonEncode(fields),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        message('User updated successfully.');
        await _loadUsers();
      } else {
        message(data['message']?.toString() ?? 'Could not update user.');
      }
    } catch (e) {
      message('Update failed. Check your backend connection.');
    }
  }
////
  Future<void> deleteUser(Map<String, dynamic> user) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete User?'),
      content: Text(
        'Delete ${user['name'] ?? user['email']}? '
        'This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text(
            'Delete',
            style: TextStyle(color: Colors.red),
          ),
        ),
      ],
    ),
  );

  if (confirmed != true) return;

  try {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/users/${user['id']}'),
      headers: _headers,
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      message('User deleted successfully.');
      await _loadUsers();
    } else {
      message(
        data is Map
            ? data['message']?.toString() ?? 'Could not delete user.'
            : 'Could not delete user.',
      );
    }
  } catch (e) {
    message('Delete failed. Check your backend connection.');
  }
}
 //////
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.pink.shade100,
        actions: [
          IconButton(
            tooltip: 'Refresh users',
            onPressed: _loadUsers,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Admin logout',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: createUser,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadUsers,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : _users.isEmpty
                  ? const Center(child: Text('No registered users found.'))
                  : RefreshIndicator(
                      onRefresh: _loadUsers,
                      child: ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 12,
                          right: 12,
                          top: 12,
                          bottom: 90,
                        ),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.pink.shade100,
                                child: const Icon(
                                  Icons.person,
                                  color: Colors.pink,
                                ),
                              ),
                              title: Text(
                                user['name']?.toString() ?? 'Unnamed User',
                              ),
                              subtitle: Text(
                                'ID: ${user['id']}\n'
                                '${user['email'] ?? ''}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    editUser(user);
                                  } else if (value == 'delete') {
                                    deleteUser(user);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit email/password'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete user'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}







///// PROFILE SCREEN

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool rememberMe = false;
  bool createAccount = false;
  bool hidePassword = true;
  bool loading = false;

  String? _token;
  String? _userName;
  String? _userEmail;

  static const String apiUrl = 'http://10.0.2.2:3000';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);

    try {
      final endpoint = createAccount
          ? '$apiUrl/api/auth/register'
          : '$apiUrl/api/auth/login';

      final body = createAccount
          ? {
              'name': _nameController.text.trim(),
              'email': _emailController.text.trim(),
              'password': _passwordController.text,
            }
          : {
              'email': _emailController.text.trim(),
              'password': _passwordController.text,
            };

      final response = await http
          .post(
            Uri.parse(endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (createAccount) {
          setState(() {
            createAccount = false;
            _passwordController.clear();
          });
          showMessage('Account created! Please log in.');
        } else {
          final token = data['token']?.toString();
          if (token == null || token.isEmpty) {
            showMessage('Login succeeded, but no token was returned.');
            return;
          }

          final prefs = await SharedPreferences.getInstance();
          if (rememberMe) {
            await prefs.setString('auth_token', token);
            await prefs.setString(
              'user_name',
              data['user']?['name']?.toString() ?? '',
            );
            await prefs.setString(
              'user_email',
              data['user']?['email']?.toString() ?? '',
            );
            await prefs.setInt(
              'user_id',
              (data['user']['id'] as num).toInt(),
            );
          } else {
            await prefs.remove('auth_token');
            await prefs.remove('user_name');
            await prefs.remove('user_email');
            await prefs.remove('user_id');
          }

          if (!mounted) return;
          setState(() {
            _token = token;
            _userName = data['user']?['name']?.toString();
            _userEmail = data['user']?['email']?.toString();
          });
          showMessage('Login successful!');
        }
      } else {
        showMessage(
          data['message']?.toString() ??
              data['error']?.toString() ??
              'Request failed (${response.statusCode}).',
        );
      }
    } catch (e) {
      showMessage(
        'Could not connect to the backend. Check that the server is running.',
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const pink = Color(0xFFD66B88);

    if (_token != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          backgroundColor: const Color(0xFFFFE5EC),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 45,
                  backgroundColor: Color(0xFFFFE5EC),
                  child: Icon(Icons.cake_rounded, size: 50, color: pink),
                ),
                const SizedBox(height: 16),
                Text(
                  'Welcome, ${_userName ?? 'User'}!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(_userEmail ?? ''),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('auth_token');
                    await prefs.remove('user_name');
                    await prefs.remove('user_email');
                    await prefs.remove('user_id');
                    if (!mounted) return;
                    setState(() {
                      _token = null;
                      _userName = null;
                      _userEmail = null;
                      _passwordController.clear();
                    });
                  },
                  child: const Text('LOG OUT'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFFFFE5EC),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.cake_rounded, size: 75, color: pink),
                  const SizedBox(height: 12),
                  Text(
                    createAccount ? 'Create Account' : 'Welcome Back!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF8C4358),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    createAccount
                        ? 'Join our sweet dessert community'
                        : 'Log in to your dessert account',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 28),
                  if (createAccount) ...[
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Please enter your name'
                              : null,
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null ||
                          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(value.trim())) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () =>
                            setState(() => hidePassword = !hidePassword),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      if (createAccount && value.length < 8) {
                        return 'Use at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  if (!createAccount) ...[
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Remember Me'),
                      value: rememberMe,
                      activeColor: pink,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (value) =>
                          setState(() => rememberMe = value ?? false),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pink,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: loading ? null : submitForm,
                    child: loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            createAccount ? 'CREATE ACCOUNT' : 'LOGIN',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() {
                              createAccount = !createAccount;
                            }),
                    child: Text(
                      createAccount
                          ? 'Already have an account? Log in'
                          : 'New here? Create an account',
                      style: const TextStyle(color: pink),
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

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact'),
        backgroundColor: const Color(0xFFFFE5EC),
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.email_rounded, size: 65, color: Color(0xFFD66B88)),
              SizedBox(height: 20),
              Text(
                'Contact Us',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 16),
              Text('Call: 48473361', style: TextStyle(fontSize: 18)),
              SizedBox(height: 10),
              Text('Email: dessert@gmail.com',
                  style: TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ),
    );
  }
}








