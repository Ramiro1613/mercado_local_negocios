import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'phone_auth_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.controller});
  final PhoneAuthController controller;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final c = widget.controller;
    if (c.hasCode) {
      c.verify(_code.text);
    } else {
      c.send(_phone.text);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      return Scaffold(
        appBar: AppBar(title: const Text('Negocios')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      c.hasCode
                          ? 'Verifica tu teléfono'
                          : 'Accede a tu negocio',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    if (c.hasCode) ...[
                      Text(
                        'Escribe el código de 6 dígitos enviado a ${c.number}.',
                      ),
                      TextFormField(
                        key: const ValueKey('code'),
                        controller: _code,
                        enabled: !c.busy,
                        keyboardType: TextInputType.number,
                        autofillHints: const [AutofillHints.oneTimeCode],
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        maxLength: 6,
                        decoration: const InputDecoration(
                          labelText: 'Código de verificación',
                        ),
                        validator: (v) => v?.length == 6
                            ? null
                            : 'Ingresa el código de 6 dígitos.',
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ] else ...[
                      const Text(
                        'Usa el teléfono que el administrador vinculó a tu negocio.',
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const ValueKey('phone'),
                        controller: _phone,
                        enabled: !c.busy,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        decoration: const InputDecoration(
                          labelText: 'Teléfono',
                          hintText: '+52 55 1234 5678',
                        ),
                        validator: (v) =>
                            RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(
                              (v ?? '').replaceAll(RegExp(r'[\s()-]'), ''),
                            )
                            ? null
                            : 'Ingresa el número con lada internacional.',
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (c.error != null)
                      Text(
                        c.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    FilledButton(
                      onPressed: c.busy ? null : _submit,
                      child: Text(
                        c.hasCode ? 'Validar código' : 'Enviar código',
                      ),
                    ),
                    if (c.busy) const LinearProgressIndicator(),
                    if (c.hasCode) ...[
                      TextButton(
                        onPressed: c.busy
                            ? null
                            : () {
                                _code.clear();
                                c.send(c.number, resend: true);
                              },
                        child: const Text('¿No recibiste el código? Reenviar'),
                      ),
                      TextButton(
                        onPressed: c.busy
                            ? null
                            : () {
                                _code.clear();
                                c.changeNumber();
                              },
                        child: const Text('Cambiar número'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
