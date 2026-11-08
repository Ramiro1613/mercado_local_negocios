import 'package:flutter/material.dart';

class NamePage extends StatefulWidget {
  const NamePage({super.key, required this.onSave, required this.onSignOut});
  final Future<void> Function(String) onSave;
  final Future<void> Function() onSignOut;
  @override
  State<NamePage> createState() => _NamePageState();
}

class _NamePageState extends State<NamePage> {
  final _name = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(_name.text.trim());
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No se pudo guardar tu nombre. Revisa tu conexión y reintenta.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tu nombre')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) => (v ?? '').trim().length >= 2
                  ? null
                  : 'Escribe al menos 2 caracteres.',
            ),
            if (_error != null) Text(_error!),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: const Text('Continuar'),
            ),
            if (_busy) const LinearProgressIndicator(),
            TextButton(
              onPressed: _busy ? null : widget.onSignOut,
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    ),
  );
}
