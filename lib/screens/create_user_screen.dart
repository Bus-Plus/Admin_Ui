import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class CreateUserScreen extends StatefulWidget {
  const CreateUserScreen({super.key});

  @override
  State<CreateUserScreen> createState() => _CreateUserScreenState();
}

class _CreateUserScreenState extends State<CreateUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _dobController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isCheckingSession = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _validateSession();
  }

  Future<void> _validateSession() async {
    final isValid = await AuthService.instance.validateSession();
    if (!mounted) return;
    if (!isValid) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
      return;
    }
    setState(() {
      _isCheckingSession = false;
    });
  }

  @override
  void dispose() {
    _userIdController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _dobController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      _dobController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  String _generateStrongPassword() {
    const letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
    const digits = '0123456789';
    const symbols = '!@#\$%^&*()-_=+[]{}|;:,.<>?';
    final chars = <String>[];

    chars.addAll(
      List.generate(
        3,
        (index) =>
            letters[(DateTime.now().microsecondsSinceEpoch + index).hashCode %
                letters.length],
      ),
    );
    chars.addAll(
      List.generate(
        2,
        (index) =>
            digits[(DateTime.now().microsecondsSinceEpoch + index * 3)
                    .hashCode %
                digits.length],
      ),
    );
    chars.addAll(
      List.generate(
        2,
        (index) =>
            symbols[(DateTime.now().microsecondsSinceEpoch + index * 7)
                    .hashCode %
                symbols.length],
      ),
    );
    chars.addAll(
      List.generate(
        3,
        (index) =>
            letters[(DateTime.now().microsecondsSinceEpoch + index * 11)
                    .hashCode %
                letters.length],
      ),
    );
    chars.shuffle();
    return chars.join();
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    if (value.length < 8) {
      return 'Password should be at least 8 characters.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Include at least one uppercase letter.';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Include at least one lowercase letter.';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Include at least one number.';
    }
    if (!RegExp(r'[!@#\$%^&*()\-_=+\[\]{}|;:,.<>?]').hasMatch(value)) {
      return 'Include at least one symbol.';
    }
    return null;
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _userIdController.clear();
    _nameController.clear();
    _mobileController.clear();
    _dobController.clear();
    _emailController.clear();
    _passwordController.clear();
    setState(() {
      _message = null;
    });
  }

  Future<bool> _showCreateSuccessDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('User Created'),
          content: const Text(
            'The user was created successfully. What would you like to do next?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Exit'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Create another user'),
            ),
          ],
        );
      },
    );

    return result ?? false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final dto = UserRequestDto(
      userId: _userIdController.text.trim(),
      name: _nameController.text.trim(),
      mobile: _mobileController.text.trim(),
      dob: _dobController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      password: _passwordController.text.trim().isEmpty
          ? null
          : _passwordController.text.trim(),
    );

    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      await UserService.instance.createUser(dto);
      if (!mounted) return;

      final createAnother = await _showCreateSuccessDialog();
      if (!mounted) return;

      if (createAnother) {
        _resetForm();
        return;
      }

      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    } catch (error) {
      setState(() {
        _message = 'Failed to create user: ${error.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingSession) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Create User')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add new user',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'User password is optional. Leave blank to let the backend derive it.',
                ),
                const SizedBox(height: 24),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _userIdController,
                        decoration: const InputDecoration(
                          labelText: 'User ID',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a user ID';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter a name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _mobileController,
                        decoration: const InputDecoration(
                          labelText: 'Mobile',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Enter a mobile number';
                          }
                          if (!RegExp(r'^[0-9]{10}$').hasMatch(trimmed)) {
                            return 'Enter a valid 10-digit mobile number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _dobController,
                        decoration: const InputDecoration(
                          labelText: 'Date of Birth',
                          hintText: 'yyyy-MM-dd',
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        readOnly: true,
                        onTap: _pickDob,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Choose a date of birth';
                          }
                          if (!RegExp(
                            r'^\d{4}-\d{2}-\d{2}$',
                          ).hasMatch(value.trim())) {
                            return 'Use yyyy-MM-dd format';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email (optional)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value != null && value.trim().isNotEmpty) {
                            if (!RegExp(
                              r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                            ).hasMatch(value)) {
                              return 'Enter a valid email';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _passwordController,
                              decoration: const InputDecoration(
                                labelText: 'Password (optional)',
                                border: OutlineInputBorder(),
                              ),
                              obscureText: true,
                              validator: _validatePassword,
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () {
                              final generated = _generateStrongPassword();
                              _passwordController.text = generated;
                            },
                            child: const Text('Generate'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (_message != null) ...[
                  Text(
                    _message!,
                    style: TextStyle(
                      color: _message!.startsWith('Failed')
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Create User'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
