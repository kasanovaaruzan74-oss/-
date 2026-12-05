import 'package:flutter/material.dart';

import '../data/repository.dart';
import 'components.dart';
import 'document_rules.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    super.key,
    required this.repository,
    required this.onSignedIn,
    this.initialMessage,
  });

  final DeanFlowRepository repository;
  final ValueChanged<UserSession> onSignedIn;
  final String? initialMessage;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.initialMessage;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit({String? demoEmail}) async {
    if (_busy) return;
    if (demoEmail == null && !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await widget.repository.signIn(
        demoEmail ?? _email.text.trim(),
        demoEmail == null ? _password.text : demoPassword,
      );
      if (mounted) widget.onSignedIn(session);
    } on DeanFlowException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: PageContent(
          maxWidth: 490,
          children: [
            SizedBox(height: compact ? 39 : 14),
            const Center(child: DeanFlowBrand(size: 50)),
            SizedBox(height: compact ? 29 : 23),
            if (!compact)
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF302657), brandColor],
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                  ),
                  borderRadius: BorderRadius.circular(19),
                ),
                child: Stack(
                  children: [
                    PositionedDirectional(
                      end: -30,
                      bottom: -34,
                      child: Icon(
                        Icons.description_outlined,
                        size: 164,
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Құжат айналымы енді айқын.',
                            style: text.headlineMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Әр құжаттың қозғалысын бір жерден бақылаңыз.',
                            style: TextStyle(
                              color: Color(0xFFF1ECFC),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (!compact) const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Жұмыс кеңістігіне кіру',
                        style: text.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Жалғастыру үшін жұмыс тіркелгіңізбен кіріңіз.',
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 23),
                      TextFormField(
                        key: const ValueKey('login-email'),
                        controller: _email,
                        validator: validateEmail,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [
                          AutofillHints.username,
                          AutofillHints.email,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Электрондық пошта',
                          prefixIcon: Icon(Icons.alternate_email),
                        ),
                      ),
                      const SizedBox(height: 13),
                      TextFormField(
                        key: const ValueKey('login-password'),
                        controller: _password,
                        enabled: !_busy,
                        validator: validatePassword,
                        obscureText: _obscure,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Құпиясөз',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Құпиясөзді көрсету'
                                : 'Құпиясөзді жасыру',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 13),
                        ErrorMessage(_error!),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        key: const ValueKey('login-submit'),
                        onPressed: _busy ? null : _submit,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Жүйеге кіру'),
                            if (_busy)
                              const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              const Icon(Icons.arrow_forward, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.repository.isDemo) ...[
              const SizedBox(height: 14),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Демонстрациялық тіркелгілер',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Деректер осы құрылғыда сақталады.',
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 11),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          key: const ValueKey('demo-admin'),
                          onPressed: _busy
                              ? null
                              : () => _submit(demoEmail: demoAdminEmail),
                          child: const Text('Әкімші'),
                        ),
                        OutlinedButton(
                          key: const ValueKey('demo-executor'),
                          onPressed: _busy
                              ? null
                              : () => _submit(demoEmail: demoExecutorEmail),
                          child: const Text('Орындаушы'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
