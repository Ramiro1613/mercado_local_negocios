import 'package:flutter/material.dart';

import '../core/editor_page.dart';
import '../services/business_user_repository.dart';

class BusinessMembersPage extends StatefulWidget {
  const BusinessMembersPage({
    super.key,
    required this.businessId,
    required this.users,
  });
  final String businessId;
  final BusinessUserRepository users;

  @override
  State<BusinessMembersPage> createState() => _BusinessMembersPageState();
}

class _BusinessMembersPageState extends State<BusinessMembersPage> {
  late Stream<List<BusinessMember>> _members = widget.users.watchMembers(
    widget.businessId,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Usuarios del negocio')),
    body: StreamBuilder(
      stream: _members,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() {
                _members = widget.users.watchMembers(widget.businessId);
              }),
              child: const Text(
                'No se pudieron cargar los usuarios. Reintentar',
              ),
            ),
          );
        }
        final members = snapshot.data;
        if (members == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: members.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: const Text('Agregar usuario'),
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => _MemberForm(
                          users: widget.users,
                          businessId: widget.businessId,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }
            final member = members[index - 1];
            return ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(member.name),
              subtitle: Text(member.phone),
            );
          },
        );
      },
    ),
  );
}

class _MemberForm extends StatefulWidget {
  const _MemberForm({required this.users, required this.businessId});
  final BusinessUserRepository users;
  final String businessId;

  @override
  State<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<_MemberForm> {
  String firstName = '', lastName = '', phone = '';

  String _normalize(String phone) => phone.replaceAll(RegExp(r'[\s()-]'), '');

  @override
  Widget build(BuildContext context) {
    return EditorPage(
      title: 'Agregar usuario',
      saveLabel: 'Agregar usuario',
      save: () => widget.users.addMember(
        widget.businessId,
        phone: _normalize(phone),
        firstName: firstName.trim(),
        lastName: lastName.trim(),
      ),
      children: [
        const Text(
          'La persona podrá iniciar sesión por SMS y administrar el menú, los pedidos y la configuración de este negocio.',
        ),
        TextFormField(
          decoration: const InputDecoration(labelText: 'Nombre'),
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          onChanged: (value) => firstName = value,
          validator: (value) => (value ?? '').trim().length < 2
              ? 'Ingresa al menos dos caracteres.'
              : null,
        ),
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'Apellidos (opcionales)',
          ),
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          onChanged: (value) => lastName = value,
        ),
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'Teléfono con lada internacional',
            hintText: '+52 55 1234 5678',
          ),
          keyboardType: TextInputType.phone,
          onChanged: (value) => phone = value,
          validator: (value) =>
              RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(_normalize(value ?? ''))
              ? null
              : 'Ingresa el teléfono con lada internacional.',
        ),
      ],
    );
  }
}
