import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'menu_service.dart';

class AdminMenuScreen extends StatefulWidget {
  const AdminMenuScreen({super.key});

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
  late final Stream<QuerySnap> menuStream;
  late final Stream<QuerySnap> stockStream;

  @override
  void initState() {
    super.initState();
    final db = FirebaseFirestore.instance;
    menuStream = db.collection('menu').snapshots();
    stockStream = db.collection('daily_stock').where('date', isEqualTo: AppDate.today()).snapshots();
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (mounted) showAppSnack(context, cleanError(e), error: true);
    }
  }

  void _showForm({DocSnap? doc}) {
    final data = doc?.data();
    final nameController = TextEditingController(text: (data?['name'] as String?) ?? '');
    final priceController = TextEditingController(text: data == null ? '' : '${asInt(data['price'])}');
    final limitController = TextEditingController(
      text: data == null
          ? '${AppConfig.defaultDailyLimit}'
          : '${data['dailyLimit'] == null ? AppConfig.defaultDailyLimit : asInt(data['dailyLimit'])}',
    );
    String category = (data?['category'] as String?) ?? 'breakfast';
    String error = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        doc == null ? 'Add Menu Item' : 'Edit Menu Item',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: AppTheme.input('Item name', Icons.fastfood_outlined),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: priceController,
                              keyboardType: TextInputType.number,
                              decoration: AppTheme.input('Price (Tk)', Icons.sell_outlined),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: limitController,
                              keyboardType: TextInputType.number,
                              decoration: AppTheme.input('Daily limit', Icons.inventory_2_outlined),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text('Category', style: TextStyle(color: AppTheme.muted)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: AppConfig.categories.map((c) {
                          final selected = category == c;
                          return ChoiceChip(
                            label: Text(AppConfig.categoryLabels[c]!),
                            selected: selected,
                            selectedColor: AppTheme.primary,
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : AppTheme.ink,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) => setSheet(() => category = c),
                          );
                        }).toList(),
                      ),
                      if (error.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(error, style: const TextStyle(color: AppTheme.danger)),
                      ],
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          final price = int.tryParse(priceController.text.trim());
                          final limit = int.tryParse(limitController.text.trim());
                          if (name.isEmpty || price == null || price <= 0 || limit == null || limit < 0) {
                            setSheet(() => error = 'Enter a valid name, price and limit');
                            return;
                          }
                          Navigator.pop(ctx);
                          await _guard(() async {
                            if (doc == null) {
                              await MenuService.addItem(
                                name: name,
                                price: price,
                                category: category,
                                dailyLimit: limit,
                              );
                            } else {
                              await MenuService.updateItem(
                                doc.id,
                                name: name,
                                price: price,
                                category: category,
                                dailyLimit: limit,
                              );
                            }
                          });
                        },
                        style: AppTheme.primaryButton(),
                        child: Text(doc == null ? 'ADD ITEM' : 'SAVE CHANGES'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(DocSnap doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text('"${doc.data()['name']}" will be removed from the menu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
    if (ok == true) await _guard(() => MenuService.deleteItem(doc.id));
  }

  Widget _itemTile(DocSnap doc, Map<String, int> sold) {
    final m = doc.data();
    final price = asInt(m['price']);
    final limit = m['dailyLimit'] == null ? AppConfig.defaultDailyLimit : asInt(m['dailyLimit']);
    final available = m['available'] != false;
    final soldToday = sold[doc.id] ?? 0;
    final category = (m['category'] as String?) ?? 'snacks';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: AppTheme.card(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(AppTheme.categoryIcon(category), color: AppTheme.primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m['name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tk $price  •  Sold today: $soldToday / $limit',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: available,
            activeThumbColor: AppTheme.success,
            onChanged: (v) => _guard(() => MenuService.setAvailable(doc.id, v)),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'edit') _showForm(doc: doc);
              if (v == 'delete') _confirmDelete(doc);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
      body: StreamBuilder<QuerySnap>(
        stream: menuStream,
        builder: (context, menuSnap) {
          if (menuSnap.hasError) return Center(child: Text('Error: ${menuSnap.error}'));
          if (!menuSnap.hasData) return const Center(child: CircularProgressIndicator());

          final docs = menuSnap.data!.docs.where((d) => d.data()['name'] != null).toList();
          if (docs.isEmpty) {
            return EmptyState(
              icon: Icons.restaurant_menu,
              title: 'Menu is empty',
              subtitle: 'Add items one by one or load a sample menu to start quickly.',
              action: ElevatedButton(
                onPressed: () => _guard(() => MenuService.seedSample()),
                style: AppTheme.primaryButton().copyWith(
                  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24, vertical: 12)),
                ),
                child: const Text('Add Sample Menu'),
              ),
            );
          }

          return StreamBuilder<QuerySnap>(
            stream: stockStream,
            builder: (context, stockSnap) {
              final sold = <String, int>{};
              if (stockSnap.hasData) {
                for (final d in stockSnap.data!.docs) {
                  sold[d.data()['itemId'] as String] = asInt(d.data()['ordered']);
                }
              }

              final children = <Widget>[];
              for (final cat in AppConfig.categories) {
                final list = docs.where((d) => ((d.data()['category'] as String?) ?? 'snacks') == cat).toList();
                if (list.isEmpty) continue;
                list.sort((a, b) => (a.data()['name'] as String).compareTo(b.data()['name'] as String));

                children.add(
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 10),
                    child: Row(
                      children: [
                        Icon(AppTheme.categoryIcon(cat), color: AppTheme.primaryDark, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          AppConfig.categoryLabels[cat]!,
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.ink),
                        ),
                      ],
                    ),
                  ),
                );
                for (final d in list) {
                  children.add(_itemTile(d, sold));
                }
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                children: children,
              );
            },
          );
        },
      ),
    );
  }
}