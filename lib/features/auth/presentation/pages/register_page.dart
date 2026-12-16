import 'package:attendance/core/l10n/app_text.dart';
import 'package:attendance/core/utils/app_images.dart';
import 'package:attendance/core/utils/phone.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _displayName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _displayName.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == AuthStatus.authenticated,
      listener: (context, state) => Navigator.of(context).pop(),
      child: Scaffold(
        appBar: AppBar(
          title: const AppText('Create account'),
          actions: const [LanguagePickerButton()],
        ),
        body: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Image.asset(Assets.imageLogo, height: 250),
                    const SizedBox(height: 50),
                    TextFormField(
                      controller: _displayName,
                      keyboardType: TextInputType.name,
                      decoration: const InputDecoration(label: AppText('Name')),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? AppText.translate(context, 'Enter a valid Name')
                          : null,
                    ),

                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        label: AppText('Phone number'),
                      ),
                      validator: (v) => v == null || !isValidPhone(v)
                          ? AppText.translate(context, 'Enter a valid phone number')
                          : null,
                    ),
                    const SizedBox(height: 16),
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
                    const SizedBox(height: 30),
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
                                    context.read<AuthCubit>().signUp(
                                      email: _email.text,
                                      password: _password.text,
                                      displayName: _displayName.text,
                                      phone: _phone.text,
                                    );
                                  }
                                },
                          child: state.isLoading
                              ? const CircularProgressIndicator()
                              : const AppText('Register'),
                        ),
                      ),
                    ),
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
