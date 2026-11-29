import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/locale_controller.dart';
import '../../core/i18n/translations.dart';
import '../../core/theme/brand.dart';
import 'auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      await ref.read(authControllerProvider.notifier).signIn(_email.text, _password.text);
      // Navigation is the router's job, driven by auth state. Pushing a route
      // here as well would race it and could leave two home screens stacked.
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() {
        _error = switch (err.code) {
          'BAD_CREDENTIALS' => context.t('auth.badCredentials'),
          'NETWORK' => context.t('errors.network'),
          _ => err.message,
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = ref.watch(authControllerProvider).expired;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              // Phones are narrow and tablets are not. Without a ceiling the
              // form stretches to a 10-inch line length that is unpleasant to
              // read and absurd to tap through.
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset('assets/images/logo.png', height: 64),
                    const SizedBox(height: 28),
                    Text(context.t('auth.welcome'),
                        style: text.headlineMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text(context.t('auth.welcomeSub'),
                        style: text.bodySmall, textAlign: TextAlign.center),
                    const SizedBox(height: 28),

                    if (expired) ...[
                      _Banner(
                        text: context.t('auth.sessionExpired'),
                        background: Brand.warningBg,
                        foreground: Brand.warning,
                      ),
                      const SizedBox(height: 14),
                    ],

                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      // An address is Latin even in an Arabic interface, and
                      // left-to-right so the cursor behaves while typing it.
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        labelText: context.t('auth.email'),
                        hintText: 'name@tamkentrainingcrm.com',
                        prefixIcon: const Icon(Icons.alternate_email, size: 20),
                      ),
                      validator: (v) =>
                          (v == null || !v.contains('@')) ? context.t('auth.emailInvalid') : null,
                    ),
                    const SizedBox(height: 14),

                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      textDirection: TextDirection.ltr,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: context.t('auth.password'),
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              size: 20),
                          onPressed: () => setState(() => _obscure = !_obscure),
                          tooltip: context.t(_obscure ? 'auth.showPassword' : 'auth.hidePassword'),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? context.t('common.required') : null,
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      _Banner(
                        text: _error!,
                        background: Brand.dangerBg,
                        foreground: Brand.danger,
                      ),
                    ],

                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(context.t('auth.signIn')),
                    ),

                    const SizedBox(height: 18),
                    const _LanguageToggle(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.background, required this.foreground});

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: foreground),
      ),
    );
  }
}

class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeControllerProvider);
    final other = current.languageCode == 'ar' ? const Locale('en') : const Locale('ar');

    return TextButton.icon(
      onPressed: () => ref.read(localeControllerProvider.notifier).set(other),
      icon: const Icon(Icons.language, size: 18),
      label: Text(other.languageCode == 'ar' ? 'العربية' : 'English'),
    );
  }
}
