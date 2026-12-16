import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/utils/app_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routes/app_routes.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppText('Sign in'),
        actions: const [LanguagePickerButton()],
      ),
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(Assets.imageLogo),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(label: AppText('Email')),
                    validator: (v) => v == null || !v.contains('@')
                        ? AppText.translate(context, 'Enter a valid email')
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      label: AppText('Password'),
                    ),
                    validator: (v) => v == null || v.length < 6
                        ? AppText.translate(context, 'Minimum 6 characters')
                        : null,
                  ),
                  const SizedBox(height: 20),
                  BlocBuilder<AuthCubit, AuthState>(
                    buildWhen: (previous, current) =>
                        previous.isLoading != current.isLoading,
                    builder: (context, state) => SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: state.isLoading
                            ? null
                            : () {
                                if (_formKey.currentState!.validate()) {
                                  context.read<AuthCubit>().signIn(
                                    _email.text,
                                    _password.text,
                                  );
                                }
                              },
                        child: state.isLoading
                            ? const CircularProgressIndicator()
                            : const AppText('Sign in'),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        GoRouter.of(context).push(AppRouter.kRegisterPage),
                    child: const AppText('Create account'),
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
