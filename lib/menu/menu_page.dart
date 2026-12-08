import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'menu_editors.dart';
import 'menu_repository.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  final String businessId;
  final String businessName;

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  late final _repository = MenuRepository(widget.businessId);
  late final _items = _repository.items.snapshots();
  late final _categories = _repository.categories.snapshots();
  late final _groups = _repository.groups.snapshots();

  Future<void> _open(Widget editor) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => editor));

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Menú'),
        bottom: const TabBar(
          tabs: [
            Tab(text: 'Productos'),
            Tab(text: 'Categorías'),
            Tab(text: 'Opciones'),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text(
              widget.businessName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _CatalogList(
                  stream: _items,
                  addLabel: 'Agregar producto',
                  empty: 'Aún no hay productos en el menú.',
                  icon: Icons.restaurant_menu_outlined,
                  subtitle: (doc) =>
                      '\$${(doc.data()['price'] as num?)?.toStringAsFixed(2) ?? '—'} MXN',
                  open: (doc) =>
                      _open(ItemEditor(repository: _repository, document: doc)),
                ),
                _CatalogList(
                  stream: _categories,
                  addLabel: 'Agregar categoría',
                  empty: 'Crea una categoría para organizar tus productos.',
                  icon: Icons.category_outlined,
                  open: (doc) => _open(
                    CategoryEditor(repository: _repository, document: doc),
                  ),
                ),
                _CatalogList(
                  stream: _groups,
                  addLabel: 'Agregar grupo',
                  empty: 'Crea grupos para agregar tamaños, extras u otras opciones.',
                  icon: Icons.tune,
                  subtitle: (doc) =>
                      doc.data()['active'] == true ? 'Activo' : 'Inactivo',
                  open: (doc) => _open(
                    GroupEditor(repository: _repository, document: doc),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _CatalogList extends StatelessWidget {
  const _CatalogList({
    required this.stream,
    required this.addLabel,
    required this.empty,
    required this.icon,
    required this.open,
    this.subtitle,
  });

  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  final String addLabel, empty;
  final IconData icon;
  final void Function(MenuDocument?) open;
  final String Function(MenuDocument)? subtitle;

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No se pudo cargar el catálogo. Revisa tu conexión y los permisos del negocio.',
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final documents = [...snapshot.data!.docs]
        ..sort(
          (a, b) => (a.data()['name'] ?? '').toString().toLowerCase().compareTo(
            (b.data()['name'] ?? '').toString().toLowerCase(),
          ),
        );
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              onPressed: () => open(null),
              icon: const Icon(Icons.add),
              label: Text(addLabel),
            ),
          ),
          const SizedBox(height: 12),
          if (documents.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(empty),
            ),
          for (final doc in documents)
            ListTile(
              leading: Icon(icon),
              title: Text(doc.data()['name']?.toString() ?? 'Sin nombre'),
              subtitle: subtitle == null ? null : Text(subtitle!(doc)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => open(doc),
            ),
        ],
      );
    },
  );
}
