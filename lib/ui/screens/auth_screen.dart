import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/remote/api_service.dart';
import '../../state/app_controller.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _showPassword = false;
  bool _testingBackend = false;
  bool _savingBackend = false;
  late final TextEditingController _apiUrl;

  @override
  void initState() {
    super.initState();
    _apiUrl = TextEditingController(
      text: context.read<AppController>().apiBaseUrl,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _apiUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = context.read<AppController>();
    try {
      // Save the address first so the first sign-in works on a physical phone.
      await controller.saveApiBaseUrl(_apiUrl.text);
      if (_register) {
        await controller.register(fullName: _name.text, email: _email.text, password: _password.text);
      } else {
        await controller.signIn(email: _email.text, password: _password.text);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } on NetworkException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _saveBackendAddress() async {
    setState(() => _savingBackend = true);
    try {
      await context.read<AppController>().saveApiBaseUrl(_apiUrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backend address saved.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _savingBackend = false);
    }
  }

  Future<void> _testBackendConnection() async {
    setState(() => _testingBackend = true);
    try {
      final controller = context.read<AppController>();
      await controller.saveApiBaseUrl(_apiUrl.text);
      final connected = await controller.testConnection();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            connected
                ? 'Backend connection successful.'
                : 'Cannot connect. Check the address and start the backend.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _testingBackend = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(24)),
                    child: const Icon(Icons.restaurant_menu_rounded, color: Colors.white, size: 38),
                  ),
                  const SizedBox(height: 22),
                  Text('FoodLedger', style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Keep your food records organised, online or offline.',
                      style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 30),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(_register ? 'Create your account' : 'Welcome back', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 18),
                            if (_register) ...[
                              TextFormField(
                                controller: _name,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
                                validator: (value) {
                                  final text = value?.trim() ?? '';
                                  if (text.length < 2) return 'Enter your full name';
                                  if (text.length > 100) return 'Full name must be 100 characters or fewer';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 13),
                            ],
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined)),
                              validator: (value) {
                                final text = value?.trim() ?? '';
                                final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                                if (!emailPattern.hasMatch(text)) return 'Enter a valid email address';
                                if (text.length > 150) return 'Email must be 150 characters or fewer';
                                return null;
                              },
                            ),
                            const SizedBox(height: 13),
                            TextFormField(
                              controller: _password,
                              obscureText: !_showPassword,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(() => _showPassword = !_showPassword),
                                  icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                                ),
                              ),
                              validator: (value) {
                                final text = value ?? '';
                                if (text.length < 6) return 'Use at least 6 characters';
                                if (text.length > 72) return 'Password must be 72 characters or fewer';
                                return null;
                              },
                            ),
                            const SizedBox(height: 22),
                            Consumer<AppController>(
                              builder: (context, controller, _) => FilledButton(
                                onPressed: controller.loading ? null : _submit,
                                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                                child: controller.loading
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                    : Text(_register ? 'Create account' : 'Sign in'),
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextButton(
                              onPressed: () => setState(() => _register = !_register),
                              child: Text(_register ? 'Already have an account? Sign in' : 'New to FoodLedger? Create account'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: ExpansionTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: const Text('Backend connection'),
                      subtitle: const Text('Set the server address before signing in.'),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Emulator: http://10.53.13.160:8080\n'
                            'Phone: use your computer’s Wi-Fi IPv4 address. '
                            'Keep both devices on the same Wi-Fi network.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _apiUrl,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: 'Backend base URL',
                            hintText: 'http://192.168.1.5:8080',
                            prefixIcon: Icon(Icons.link),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _savingBackend ? null : _saveBackendAddress,
                                child: Text(_savingBackend ? 'Saving...' : 'Save address'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: _testingBackend ? null : _testBackendConnection,
                                child: Text(_testingBackend ? 'Testing...' : 'Test connection'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Your records are stored on this device and synchronised with your account when the backend is available.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
