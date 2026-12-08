import 'package:flutter/material.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({
    super.key,
    required this.title,
    required this.save,
    this.saveLabel = 'Guardar',
    this.delete,
    required this.children,
  });
  final String title, saveLabel;
  final Future<void> Function() save;
  final Future<void> Function()? delete;
  final List<Widget> children;

  @override
  State<EditorPage> createState() => EditorPageState();
}

class EditorPageState extends State<EditorPage> {
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await action();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is StateError ? error.message : 'No se pudo completar el cambio. Revisa tu conexión y los permisos del negocio.';
      });
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar del menú?'),
        content: const Text(
          'El cambio se reflejará en el catálogo del negocio.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) await _run(widget.delete!);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: AbsorbPointer(
      absorbing: _busy,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (final child in widget.children)
                  Padding(
                    key: child.key,
                    padding: const EdgeInsets.only(bottom: 12),
                    child: child,
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                if (_busy) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                          if (_form.currentState!.validate()) _run(widget.save);
                        },
                  child: Text(widget.saveLabel),
                ),
                if (widget.delete != null)
                  TextButton(
                    onPressed: _busy ? null : _confirmDelete,
                    child: const Text('Eliminar'),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
