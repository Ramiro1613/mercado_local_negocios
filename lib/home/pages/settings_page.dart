import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/session_controller.dart';
import '../../business/business_members_page.dart';
import '../../business/business_profile_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final business = session.activeBusiness;
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: business == null
          ? null
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Text(
                    business.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Información del negocio'),
                  subtitle: const Text(
                    'Contacto, horarios, ubicación y logotipo',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => BusinessProfilePage(
                        business: business,
                        repository: session.businesses,
                        onSaved: (name) =>
                            session.updateBusinessName(business.id, name),
                      ),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.group_outlined),
                  title: const Text('Usuarios del negocio'),
                  subtitle: const Text('Consulta y agrega personas con acceso'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => BusinessMembersPage(
                        businessId: business.id,
                        users: session.users,
                      ),
                    ),
                  ),
                ),
                const Divider(height: 32),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: session.busy ? null : session.signOut,
                    icon: const Icon(Icons.logout),
                    label: const Text('Cerrar sesión'),
                  ),
                ),
              ],
            ),
    );
  }
}
