import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_controller.dart';
import '../../utils/action_feedback.dart';
import '../widgets/food_item_card.dart';
import 'food_detail_screen.dart';
import 'food_form_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _search = TextEditingController();
  String? _category;
  bool _favoritesOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _applySearch() async {
    await context.read<AppController>().searchOnServer(
      search: _search.text,
      category: _category ?? '',
      favoritesOnly: _favoritesOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final filtered = controller.activeItems.where((item) {
      final term = _search.text.trim().toLowerCase();
      final textMatches = term.isEmpty || item.name.toLowerCase().contains(term) || item.category.toLowerCase().contains(term) || (item.description ?? '').toLowerCase().contains(term);
      final categoryMatches = _category == null || item.category.toLowerCase() == _category!.toLowerCase();
      final favoriteMatches = !_favoritesOnly || item.isFavorite;
      return textMatches && categoryMatches && favoriteMatches;
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FoodFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applySearch(),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search name, category or notes',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(onPressed: _applySearch, icon: const Icon(Icons.arrow_forward)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  value: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category', prefixIcon: Icon(Icons.category_outlined)),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('All categories')),
                    ...controller.categories.map((category) => DropdownMenuItem<String?>(value: category, child: Text(category))),
                  ],
                  onChanged: (value) {
                    setState(() => _category = value);
                    _applySearch();
                  },
                ),
              ),
              const SizedBox(width: 10),
              FilterChip(
                label: const Text('Favourites'),
                avatar: const Icon(Icons.favorite_border, size: 17),
                selected: _favoritesOnly,
                onSelected: (value) {
                  setState(() => _favoritesOnly = value);
                  _applySearch();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${filtered.length} item${filtered.length == 1 ? '' : 's'}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              TextButton.icon(onPressed: () => controller.refreshData(), icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
            ],
          ),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(Icons.search_off_rounded, size: 42),
                    const SizedBox(height: 10),
                    Text('No matching items', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text('Try another search or add a new food record.', textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          else
            ...filtered.map((item) => FoodItemCard(
                  item: item,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FoodDetailScreen(item: item))),
                  onFavorite: () => runWithFeedback(context, () => controller.toggleFavorite(item)),
                )),
        ],
      ),
    );
  }
}
