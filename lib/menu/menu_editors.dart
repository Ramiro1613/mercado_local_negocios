import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/catalog_photo.dart';
import '../core/editor_page.dart';
import 'menu_repository.dart';

class CategoryEditor extends StatelessWidget {
  const CategoryEditor({super.key, required this.repository, this.document});

  final MenuRepository repository;
  final MenuDocument? document;

  @override
  Widget build(BuildContext context) {
    var name = document?.data()['name'] as String? ?? '';
    return EditorPage(
      title: document == null ? 'Nueva categoría' : 'Editar categoría',
      save: () => repository.saveCategory(document?.id, name.trim()),
      delete: document == null
          ? null
          : () => repository.deleteCategory(document!.id),
      children: [_nameField(name, (value) => name = value)],
    );
  }
}

class ItemEditor extends StatefulWidget {
  const ItemEditor({super.key, required this.repository, this.document});

  final MenuRepository repository;
  final MenuDocument? document;

  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> {
  late final _data = widget.document?.data() ?? <String, dynamic>{};
  late final _id = widget.document?.id ?? widget.repository.newItemId();
  late bool _created = widget.document != null;
  late String _name = _data['name'] as String? ?? '';
  late String _description = _data['description'] as String? ?? '';
  late String _price = (_data['price'] as num?)?.toStringAsFixed(2) ?? '';
  late String? _category = _data['categoryId'] as String?;
  late final _selected = ((_data['optionGroupIds'] as List?) ?? [])
      .whereType<String>()
      .toSet()
      .toList();
  late final _categories = widget.repository.categories.snapshots();
  late final _groups = widget.repository.groups.snapshots();
  late final _photoUrl = _data['imagePath'] is String
      ? widget.repository.imageUrl(_data['imagePath'] as String)
      : null;
  CatalogPhoto? _photo;
  bool _removePhoto = false;

  Future<void> _pickPhoto() async {
    try {
      final photo = await CatalogPhoto.pick();
      if (photo == null || !mounted) return;
      setState(() {
        _photo = photo;
        _removePhoto = false;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message
                : 'No se pudo abrir la galería.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _categories,
    builder: (context, categories) => StreamBuilder(
      stream: _groups,
      builder: (context, groups) {
        if (categories.hasError || groups.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Producto')),
            body: const Center(
              child: Text('No se pudieron cargar las categorías y opciones.'),
            ),
          );
        }
        if (!categories.hasData || !groups.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Producto')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final categoryDocs = categories.data!.docs;
        final groupDocs = {for (final doc in groups.data!.docs) doc.id: doc};
        final selected = _selected.where(groupDocs.containsKey).toList();
        final categoryExists = categoryDocs.any((doc) => doc.id == _category);
        return EditorPage(
          title: widget.document == null ? 'Nuevo producto' : 'Editar producto',
          save: () async {
            await widget.repository.saveItem(
              id: _id,
              create: !_created,
              name: _name.trim(),
              description: _description.trim(),
              price: double.parse(_price.trim().replaceAll(',', '.')),
              categoryId: _category!,
              groupIds: selected,
            );
            _created = true;
            if (_photo != null || _removePhoto) {
              try {
                await widget.repository.updatePhoto(_id, _photo);
              } catch (_) {
                throw StateError(
                  'El producto se guardó. Reintenta para actualizar la foto.',
                );
              }
            }
          },
          delete: widget.document == null
              ? null
              : () => widget.repository.deleteItem(_id),
          children: [
            _nameField(_name, (value) => _name = value),
            TextFormField(
              initialValue: _description,
              onChanged: (value) => _description = value,
              decoration: const InputDecoration(labelText: 'Descripción'),
              maxLength: 2000,
              minLines: 2,
              maxLines: 4,
            ),
            TextFormField(
              initialValue: _price,
              onChanged: (value) => _price = value,
              decoration: const InputDecoration(labelText: 'Precio (MXN)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (value) {
                final input = value?.trim() ?? '';
                final price = double.tryParse(input.replaceAll(',', '.'));
                return RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(input) &&
                        price != null &&
                        price <= 1000000
                    ? null
                    : 'Ingresa un precio de hasta 1,000,000 MXN con dos decimales.';
              },
            ),
            DropdownButtonFormField<String>(
              key: ValueKey(categoryExists ? 'category' : 'missing-category'),
              initialValue: categoryExists ? _category : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoría'),
              items: [
                for (final doc in categoryDocs)
                  DropdownMenuItem(
                    value: doc.id,
                    child: Text(doc.data()['name'].toString()),
                  ),
              ],
              onChanged: (value) => _category = value,
              validator: (value) => value == null
                  ? categoryDocs.isEmpty
                        ? 'Crea primero una categoría en el menú.'
                        : 'Selecciona una categoría.'
                  : null,
            ),
            if (_photo != null)
              Image.memory(_photo!.bytes, height: 144, fit: BoxFit.contain)
            else if (!_removePhoto && _photoUrl != null)
              FutureBuilder(
                future: _photoUrl,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Text('Vista previa de foto no disponible.');
                  }
                  if (!snapshot.hasData) return const LinearProgressIndicator();
                  return Image.network(
                    snapshot.data!,
                    height: 144,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) =>
                        const Text('Vista previa de foto no disponible.'),
                  );
                },
              ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_outlined),
                  label: const Text('Elegir foto'),
                ),
                if (_photo != null || (!_removePhoto && _photoUrl != null))
                  TextButton(
                    onPressed: () => setState(() {
                      _photo = null;
                      _removePhoto = _data['imagePath'] != null;
                    }),
                    child: const Text('Quitar foto'),
                  ),
              ],
            ),
            if (groupDocs.isNotEmpty) ...[
              Text(
                'Grupos de opciones',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final id in [
                ...selected,
                ...groupDocs.keys.where((id) => !selected.contains(id)),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(groupDocs[id]!.data()['name'].toString()),
                  subtitle: groupDocs[id]!.data()['active'] == true
                      ? null
                      : const Text('Inactivo'),
                  leading: Checkbox(
                    value: selected.contains(id),
                    semanticLabel: 'Asignar ${groupDocs[id]!.data()['name']}',
                    onChanged: (checked) {
                      if (checked == true && selected.length >= 30) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Puedes asignar hasta 30 grupos.'),
                          ),
                        );
                        return;
                      }
                      setState(() {
                        if (checked == true) {
                          _selected.add(id);
                        } else {
                          _selected.remove(id);
                        }
                      });
                    },
                  ),
                  trailing: selected.contains(id) && selected.length > 1
                      ? _OrderMenu(
                          index: selected.indexOf(id),
                          count: selected.length,
                          onMove: (direction) => setState(() {
                            final index = selected.indexOf(id);
                            selected.insert(
                              index + direction,
                              selected.removeAt(index),
                            );
                            _selected
                              ..clear()
                              ..addAll(selected);
                          }),
                        )
                      : null,
                ),
            ],
          ],
        );
      },
    ),
  );
}

class GroupEditor extends StatefulWidget {
  const GroupEditor({super.key, required this.repository, this.document});
  final MenuRepository repository;
  final MenuDocument? document;

  @override
  State<GroupEditor> createState() => _GroupEditorState();
}

class _GroupEditorState extends State<GroupEditor> {
  late final _data = widget.document?.data() ?? <String, dynamic>{};
  late String _name = _data['name'] as String? ?? '';
  late String _min = (_data['minSelect'] ?? 0).toString();
  late String _max = (_data['maxSelect'] ?? 1).toString();
  late String _order = (_data['sortOrder'] ?? 0).toString();
  late bool _active = _data['active'] as bool? ?? true;
  late final _options = [
    for (final option in (_data['options'] as List? ?? []).whereType<Map>())
      _OptionDraft(option),
    if ((_data['options'] as List?)?.isNotEmpty != true) _OptionDraft({}),
  ];

  Future<void> _save() async {
    final minimum = int.parse(_min);
    final maximum = int.parse(_max);
    final available = _options.where((option) => option.available).length;
    final defaults = _options.where((option) => option.isDefault).length;
    if (minimum > maximum || maximum > available || defaults > maximum) {
      throw StateError(
        'Revisa el mínimo, el máximo, las opciones disponibles y las predeterminadas.',
      );
    }
    if (_options
            .map((option) => option.name.trim().toLowerCase())
            .toSet()
            .length !=
        _options.length) {
      throw StateError('Los nombres de las opciones deben ser distintos.');
    }
    await widget.repository.saveGroup(widget.document?.id, {
      'name': _name.trim(),
      'minSelect': minimum,
      'maxSelect': maximum,
      'sortOrder': num.parse(_order),
      'active': _active,
      'options': [for (final option in _options) option.toFields()],
    });
  }

  @override
  Widget build(BuildContext context) => EditorPage(
    title: widget.document == null ? 'Nuevo grupo' : 'Editar grupo',
    save: _save,
    delete: widget.document == null
        ? null
        : () => widget.repository.deleteGroup(widget.document!.id),
    children: [
      _nameField(_name, (value) => _name = value),
      _numberField('Selección mínima', _min, (value) => _min = value),
      _numberField(
        'Selección máxima',
        _max,
        (value) => _max = value,
        minimum: 1,
      ),
      TextFormField(
        initialValue: _order,
        onChanged: (value) => _order = value,
        decoration: const InputDecoration(labelText: 'Orden de aparición'),
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        validator: (value) => num.tryParse(value ?? '')?.isFinite == true
            ? null
            : 'Ingresa un número.',
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Grupo activo'),
        value: _active,
        onChanged: (value) => setState(() => _active = value),
      ),
      for (final option in _options)
        Column(
          key: ValueKey(option.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(),
            _nameField(
              option.name,
              (value) => option.name = value,
              label: 'Nombre de la opción',
            ),
            _numberField(
              'Costo extra (centavos MXN)',
              option.price,
              (value) => option.price = value,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Disponible'),
              value: option.available,
              onChanged: (value) => setState(() {
                option.available = value;
                if (!value) option.isDefault = false;
              }),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Predeterminada'),
              value: option.isDefault,
              onChanged: option.available
                  ? (value) => setState(() => option.isDefault = value!)
                  : null,
            ),
            if (_options.length > 1)
              Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() => _options.remove(option)),
                    child: const Text('Quitar opción'),
                  ),
                  _OrderMenu(
                    index: _options.indexOf(option),
                    count: _options.length,
                    onMove: (direction) => setState(() {
                      final index = _options.indexOf(option);
                      _options.insert(
                        index + direction,
                        _options.removeAt(index),
                      );
                    }),
                  ),
                ],
              ),
          ],
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: () => setState(() => _options.add(_OptionDraft({}))),
          icon: const Icon(Icons.add),
          label: const Text('Agregar opción'),
        ),
      ),
    ],
  );
}

class _OrderMenu extends StatelessWidget {
  const _OrderMenu({
    required this.index,
    required this.count,
    required this.onMove,
  });

  final int index, count;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) => PopupMenuButton<int>(
    tooltip: 'Cambiar orden',
    onSelected: onMove,
    itemBuilder: (_) => [
      PopupMenuItem(value: -1, enabled: index > 0, child: const Text('Subir')),
      PopupMenuItem(
        value: 1,
        enabled: index + 1 < count,
        child: const Text('Bajar'),
      ),
    ],
  );
}

class _OptionDraft {
  _OptionDraft(Map data)
    : id = data['id'] as String? ?? const Uuid().v4(),
      name = data['name'] as String? ?? '',
      price = (data['extraPrice'] ?? 0).toString(),
      available = data['available'] as bool? ?? true,
      isDefault = data['isDefault'] as bool? ?? false;

  final String id;
  String name, price;
  bool available, isDefault;

  Map<String, dynamic> toFields() => {
    'id': id,
    'name': name.trim(),
    'extraPrice': int.parse(price),
    'available': available,
    'isDefault': isDefault,
  };
}

Widget _nameField(
  String value,
  ValueChanged<String> change, {
  String label = 'Nombre',
}) => TextFormField(
  initialValue: value,
  onChanged: change,
  decoration: InputDecoration(labelText: label),
  maxLength: 120,
  validator: (input) =>
      input == null || input.trim().isEmpty ? 'Escribe un nombre.' : null,
);

Widget _numberField(
  String label,
  String value,
  ValueChanged<String> change, {
  int minimum = 0,
}) => TextFormField(
  initialValue: value,
  onChanged: change,
  decoration: InputDecoration(labelText: label),
  keyboardType: TextInputType.number,
  validator: (input) {
    final number = int.tryParse(input ?? '');
    return number == null || number < minimum || number > 9007199254740991
        ? 'Ingresa un entero mayor o igual a $minimum.'
        : null;
  },
);
