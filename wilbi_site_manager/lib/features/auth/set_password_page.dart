import 'package:flutter/material.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SetPasswordPage extends StatefulWidget {
  final VoidCallback onSetupComplete;

  const SetPasswordPage({super.key, required this.onSetupComplete});

  @override
  State<SetPasswordPage> createState() => _SetPasswordPageState();
}

class _SetPasswordPageState extends State<SetPasswordPage> {
  final supabase = Supabase.instance.client;

  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmation = true;

  String? errorMessage;

  Future<void> submit() async {
    final password = passwordController.text;
    final confirmation = confirmPasswordController.text;

    if (password.length < 8) {
      setState(() {
        errorMessage = 'Password must be at least 8 characters long.';
      });
      return;
    }

    if (password != confirmation) {
      setState(() {
        errorMessage = 'The passwords do not match.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await supabase.auth.updateUser(UserAttributes(password: password));

      await supabase.rpc('complete_initial_password_setup');

      if (!mounted) return;

      widget.onSetupComplete();
    } on AuthException {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Unable to update your password. Please try again.';
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        errorMessage = 'Password was updated, but setup could not be completed. Please try again.';
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AutofillGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.lock_outline, size: 48),
                  const SizedBox(height: 24),
                  Text(
                    'Set Your Password',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Before continuing, please create a new password for your account.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      labelText: 'New password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: confirmPasswordController,
                    obscureText: obscureConfirmation,
                    autofillHints: const [AutofillHints.newPassword],
                    enabled: !isLoading,
                    decoration: InputDecoration(
                      labelText: 'Confirm password',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscureConfirmation = !obscureConfirmation;
                          });
                        },
                        icon: Icon(
                          obscureConfirmation
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                    onSubmitted: (_) {
                      if (!isLoading) submit();
                    },
                  ),

                  if (errorMessage != null) ...[
                    const SizedBox(height: 16),
                    AppAlert(
                      message: errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                  ],

                  const SizedBox(height: 24),

                  FilledButton(
                    onPressed: isLoading ? null : submit,
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Set Password'),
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
