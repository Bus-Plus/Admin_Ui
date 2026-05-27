import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../screens/login_screen.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class CreateConductorScreen extends StatefulWidget {
  const CreateConductorScreen({super.key});

  @override
  State<CreateConductorScreen> createState() => _CreateConductorScreenState();
}

class _CreateConductorScreenState extends State<CreateConductorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _busNumberController = TextEditingController();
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
    _busNumberController.dispose();
    super.dispose();
  }

  Future<bool> _showCreateSuccessDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Conductor Created'),
          content: const Text(
            'The conductor was registered successfully. Would you like to add another one?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Back Home'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Add another'),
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

    setState(() {
      _isLoading = true;
      _message = null;
    });

    try {
      await UserService.instance.createConductor(
        _busNumberController.text.trim(),
      );
      if (!mounted) return;

      final createAnother = await _showCreateSuccessDialog();
      if (!mounted) return;

      if (createAnother) {
        _formKey.currentState?.reset();
        _busNumberController.clear();
        return;
      }

      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      setState(() {
        _message = 'Failed to create conductor: ${error.toString()}';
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
      appBar: AppBar(title: const Text('Create Conductor')),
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
                  'Register new conductor',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter the conductor bus number as exactly four digits.',
                ),
                const SizedBox(height: 24),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _busNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Bus Number',
                          hintText: '1234',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Enter a bus number';
                          }
                          if (!RegExp(r'^\d{4}$').hasMatch(trimmed)) {
                            return 'Bus number must be exactly 4 digits';
                          }
                          return null;
                        },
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
                      : const Text('Create Conductor'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
