import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/catalog_photo.dart';
import '../core/editor_page.dart';
import 'business_repository.dart';

const _days = {
  'monday': 'Lunes',
  'tuesday': 'Martes',
  'wednesday': 'Miércoles',
  'thursday': 'Jueves',
  'friday': 'Viernes',
  'saturday': 'Sábado',
  'sunday': 'Domingo',
};
const _categories = {
  'mexicana': 'Mexicana',
  'comida-rapida': 'Comida rápida',
  'pizzas': 'Pizzas',
  'asiatica': 'Asiática',
  'mariscos': 'Mariscos',
  'desayunos': 'Desayunos',
  'postres': 'Postres',
  'bebidas': 'Bebidas',
};
typedef _Hours = ({TimeOfDay opens, TimeOfDay closes});

class BusinessProfilePage extends StatefulWidget {
  const BusinessProfilePage({
    super.key,
    required this.business,
    required this.repository,
    required this.onSaved,
  });

  final ActiveBusiness business;
  final BusinessRepository repository;
  final ValueChanged<String> onSaved;

  @override
  State<BusinessProfilePage> createState() => _BusinessProfilePageState();
}

class _BusinessProfilePageState extends State<BusinessProfilePage> {
  late Future<Map<String, dynamic>?> _profile = widget.repository.loadProfile(
    widget.business.id,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _profile,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          snapshot.hasData) {
        return _ProfileForm(
          repository: widget.repository,
          id: widget.business.id,
          data: snapshot.data!,
          onSaved: widget.onSaved,
        );
      }
      return Scaffold(
        appBar: AppBar(title: const Text('Información del negocio')),
        body: Center(
          child: snapshot.connectionState != ConnectionState.done
              ? const CircularProgressIndicator()
              : TextButton(
                  onPressed: () => setState(() {
                    _profile = widget.repository.loadProfile(
                      widget.business.id,
                    );
                  }),
                  child: const Text('No se pudo cargar el negocio. Reintentar'),
                ),
        ),
      );
    },
  );
}

class _ProfileForm extends StatefulWidget {
  const _ProfileForm({
    required this.repository,
    required this.id,
    required this.data,
    required this.onSaved,
  });
  final BusinessRepository repository;
  final String id;
  final Map<String, dynamic> data;
  final ValueChanged<String> onSaved;

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  Map<String, dynamic> get _data => widget.data;
  late final _fields = <String, String>{
    for (final key in ['name', 'ownerName', 'description', 'phone', 'email'])
      key: _data[key]?.toString() ?? '',
  };
  late final _categoriesSelected = {
    for (final category in (_data['categories'] as List? ?? []))
      if (_categories.containsKey(category)) category as String,
  };
  late final _schedule = _readSchedule(_data['availability']);
  late final _location = _data['location'] as Map? ?? {};
  late final _point = _location['point'] as Map? ?? {};
  late bool _hasLocation = _location.isNotEmpty;
  late String _address = _location['address']?.toString() ?? '';
  late String _latitude = _point['lat']?.toString() ?? '';
  late String _longitude = _point['lng']?.toString() ?? '';
  late final _existingLogo = _data['logoPath'] as String?;
  late final _logoUrl = _existingLogo == null || _existingLogo.isEmpty
      ? null
      : widget.repository.logoUrl(_existingLogo);
  CatalogPhoto? _logo;
  bool _removeLogo = false;

  Map<String, _Hours> _readSchedule(Object? data) {
    if (data is! Map) return {};
    final result = <String, _Hours>{};
    for (final day in _days.keys) {
      final hours = data[day];
      if (hours is! Map) continue;
      final opens = _parseTime(hours['opensAt']);
      final closes = _parseTime(hours['closesAt']);
      if (opens != null && closes != null) {
        result[day] = (opens: opens, closes: closes);
      }
    }
    return result;
  }

  TimeOfDay? _parseTime(Object? value) {
    if (value is! String ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) {
      return null;
    }
    return TimeOfDay(
      hour: int.parse(value.substring(0, 2)),
      minute: int.parse(value.substring(3)),
    );
  }

  String _time(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _chooseTime(String day, {required bool opening}) async {
    final hours = _schedule[day]!;
    final time = await showTimePicker(
      context: context,
      initialTime: opening ? hours.opens : hours.closes,
    );
    if (time == null || !mounted) return;
    setState(
      () => _schedule[day] = (
        opens: opening ? time : hours.opens,
        closes: opening ? hours.closes : time,
      ),
    );
  }

  Future<void> _chooseLogo() async {
    try {
      final photo = await CatalogPhoto.pick();
      if (photo == null || !mounted) return;
      setState(() {
        _logo = photo;
        _removeLogo = false;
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

  double? _coordinate(String value) =>
      double.tryParse(value.trim().replaceAll(',', '.'));

  String? _validateCoordinate(String? value, int bound) {
    final number = _coordinate(value ?? '');
    return number == null || !number.isFinite || number.abs() > bound
        ? 'Ingresa un valor entre -$bound y $bound.'
        : null;
  }

  Future<void> _save() async {
    if (_schedule.values.any((hours) => hours.opens == hours.closes)) {
      throw StateError('La apertura y el cierre deben ser distintos.');
    }
    final profile = {
      for (final entry in _fields.entries) entry.key: entry.value.trim(),
      'categories': _categoriesSelected.toList(),
      'availability': {
        for (final entry in _schedule.entries)
          entry.key: {
            'opensAt': _time(entry.value.opens),
            'closesAt': _time(entry.value.closes),
          },
      },
      'location': _hasLocation
          ? {
              'address': _address.trim(),
              'point': {
                'lat': _coordinate(_latitude),
                'lng': _coordinate(_longitude),
              },
            }
          : FieldValue.delete(),
    };
    await widget.repository.saveProfile(
      widget.id,
      fields: profile,
      logo: _logo,
      removeLogo: _removeLogo,
    );
    if (mounted) widget.onSaved(_fields['name']!.trim());
  }

  Widget _field(
    String key,
    String label,
    int maxLength, {
    TextInputType? inputType,
    int maxLines = 1,
    String? Function(String)? validate,
  }) => TextFormField(
    initialValue: _fields[key],
    maxLength: maxLength,
    maxLines: maxLines,
    keyboardType: inputType,
    decoration: InputDecoration(labelText: label),
    onChanged: (value) => _fields[key] = value,
    validator: (value) => validate?.call(value?.trim() ?? ''),
  );

  String? _required(String value) =>
      value.isEmpty ? 'Completa este campo.' : null;

  @override
  Widget build(BuildContext context) => EditorPage(
    title: 'Información del negocio',
    save: _save,
    children: [
      _field('name', 'Nombre del negocio', 200, validate: _required),
      _field('ownerName', 'Nombre del responsable', 200, validate: _required),
      _field('description', 'Descripción', 2000, maxLines: 3),
      _field(
        'phone',
        'Teléfono del negocio',
        25,
        inputType: TextInputType.phone,
        validate: (value) =>
            RegExp(r'^\+?[0-9 ()-]{7,25}$').hasMatch(value) &&
                RegExp(r'^\d{7,15}$')
                    .hasMatch(value.replaceAll(RegExp(r'\D'), ''))
            ? null
            : 'Ingresa un teléfono válido.',
      ),
      _field(
        'email',
        'Correo electrónico',
        254,
        inputType: TextInputType.emailAddress,
        validate: (value) =>
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
            ? null
            : 'Ingresa un correo válido.',
      ),
      Text('Logotipo', style: Theme.of(context).textTheme.titleMedium),
      if (_logo != null)
        Image.memory(
          _logo!.bytes,
          height: 112,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Text('Vista previa no disponible.'),
        )
      else if (!_removeLogo && _logoUrl != null)
        FutureBuilder(
          future: _logoUrl,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Vista previa no disponible.');
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            return Image.network(
              snapshot.data!,
              height: 112,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Text('Vista previa no disponible.'),
            );
          },
        ),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _chooseLogo,
            icon: const Icon(Icons.photo_outlined),
            label: const Text('Elegir logotipo'),
          ),
          if (_logo != null || (!_removeLogo && _logoUrl != null))
            TextButton(
              onPressed: () => setState(() {
                _logo = null;
                _removeLogo = _logoUrl != null;
              }),
              child: const Text('Quitar logotipo'),
            ),
        ],
      ),
      Text('Tipos de cocina', style: Theme.of(context).textTheme.titleMedium),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final category in _categories.entries)
            FilterChip(
              label: Text(category.value),
              selected: _categoriesSelected.contains(category.key),
              onSelected: (checked) => setState(() {
                if (checked) {
                  _categoriesSelected.add(category.key);
                } else {
                  _categoriesSelected.remove(category.key);
                }
              }),
            ),
        ],
      ),
      Text('Horarios', style: Theme.of(context).textTheme.titleMedium),
      for (final day in _days.entries)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(day.value),
              subtitle: _schedule.containsKey(day.key)
                  ? null
                  : const Text('Cerrado'),
              value: _schedule.containsKey(day.key),
              onChanged: (enabled) => setState(() {
                if (enabled) {
                  _schedule[day.key] = (
                    opens: const TimeOfDay(hour: 9, minute: 0),
                    closes: const TimeOfDay(hour: 18, minute: 0),
                  );
                } else {
                  _schedule.remove(day.key);
                }
              }),
            ),
            if (_schedule[day.key] case final hours?)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _chooseTime(day.key, opening: true),
                    child: Text('Abre ${_time(hours.opens)}'),
                  ),
                  OutlinedButton(
                    onPressed: () => _chooseTime(day.key, opening: false),
                    child: Text('Cierra ${_time(hours.closes)}'),
                  ),
                ],
              ),
          ],
        ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Ubicación del negocio'),
        value: _hasLocation,
        onChanged: (value) => setState(() => _hasLocation = value),
      ),
      if (_hasLocation) ...[
        TextFormField(
          initialValue: _address,
          decoration: const InputDecoration(labelText: 'Dirección'),
          maxLength: 1500,
          onChanged: (value) => _address = value,
        ),
        TextFormField(
          initialValue: _latitude,
          decoration: const InputDecoration(labelText: 'Latitud'),
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          onChanged: (value) => _latitude = value,
          validator: (value) => _validateCoordinate(value, 90),
        ),
        TextFormField(
          initialValue: _longitude,
          decoration: const InputDecoration(labelText: 'Longitud'),
          keyboardType: const TextInputType.numberWithOptions(
            decimal: true,
            signed: true,
          ),
          onChanged: (value) => _longitude = value,
          validator: (value) => _validateCoordinate(value, 180),
        ),
      ],
    ],
  );
}
