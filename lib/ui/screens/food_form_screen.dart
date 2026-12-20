import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/remote/api_service.dart';
import '../../models/food_item.dart';
import '../../state/app_controller.dart';

class FoodFormScreen extends StatefulWidget {
  const FoodFormScreen({super.key, this.item});
  final FoodItem? item;

  @override
  State<FoodFormScreen> createState() => _FoodFormScreenState();
}

class _FoodFormScreenState extends State<FoodFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _quantity;
  late final TextEditingController _calories;
  late final TextEditingController _unit;
  bool _favorite = false;
  bool _saving = false;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name ?? '');
    _category = TextEditingController(text: item?.category ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _price = TextEditingController(text: item == null ? '' : item.price.toStringAsFixed(2));
    _quantity = TextEditingController(text: item?.quantity.toString() ?? '');
    _calories = TextEditingController(text: item?.calories?.toString() ?? '');
    _unit = TextEditingController(text: item?.unit ?? '');
    _favorite = item?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _calories.dispose();
    _unit.dispose();
    super.dispose();
  }

  String? _requiredText(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label is required';
    if (text.length > maxLength) return '$label must be $maxLength characters or fewer';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final controller = context.read<AppController>();
    try {
      final caloriesText = _calories.text.trim();
      final values = {
        'name': _name.text.trim(),
        'category': _category.text.trim(),
        'price': double.parse(_price.text.trim()),
        'quantity': int.parse(_quantity.text.trim()),
        'description': _description.text,
        'calories': caloriesText.isEmpty ? null : int.parse(caloriesText),
        'unit': _unit.text,
        'isFavorite': _favorite,
      };
      if (_editing) {
        await controller.updateItem(
          existing: widget.item!,
          name: values['name']! as String,
          category: values['category']! as String,
          price: values['price']! as double,
          quantity: values['quantity']! as int,
          description: values['description']! as String,
          calories: values['calories'] as int?,
          unit: values['unit']! as String,
          isFavorite: values['isFavorite']! as bool,
        );
      } else {
        await controller.createItem(
          name: values['name']! as String,
          category: values['category']! as String,
          price: values['price']! as double,
          quantity: values['quantity']! as int,
          description: values['description']! as String,
          calories: values['calories'] as int?,
          unit: values['unit']! as String,
          isFavorite: values['isFavorite']! as bool,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_editing ? 'Food item updated.' : 'Food item saved.')));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit food item' : 'Add food item')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Food details', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _name,
                      maxLength: 120,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Food name *', prefixIcon: Icon(Icons.restaurant_outlined)),
                      validator: (value) => _requiredText(value, 'Name', 120),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _category,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Category *', prefixIcon: Icon(Icons.category_outlined), hintText: 'Enter a category'),
                      validator: (value) => _requiredText(value, 'Category', 60),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _description,
                      maxLength: 500,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true, prefixIcon: Icon(Icons.notes_outlined)),
                      validator: (value) => (value != null && value.length > 500) ? 'Description must be 500 characters or fewer' : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quantity and nutrition', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _price,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Unit price (Rs.) *', prefixIcon: Icon(Icons.payments_outlined)),
                            validator: (value) {
                              final number = double.tryParse((value ?? '').trim());
                              if (number == null) return 'Enter a valid price';
                              if (number < 0) return 'Price cannot be negative';
                              if (number > 9999999999.99) return 'Price is too large';
                              final decimalPlaces = (value!.trim().split('.').last.length);
                              if (value.contains('.') && decimalPlaces > 2) return 'Use up to 2 decimal places';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _quantity,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Quantity *', prefixIcon: Icon(Icons.numbers)),
                            validator: (value) {
                              final number = int.tryParse((value ?? '').trim());
                              if (number == null) return 'Enter a whole number';
                              if (number < 0) return 'Quantity cannot be negative';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _calories,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Calories / unit', prefixIcon: Icon(Icons.local_fire_department_outlined)),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return null;
                              final number = int.tryParse(value.trim());
                              if (number == null) return 'Enter a whole number';
                              if (number < 0) return 'Cannot be negative';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _unit,
                            maxLength: 50,
                            decoration: const InputDecoration(labelText: 'Unit', prefixIcon: Icon(Icons.straighten)),
                            validator: (value) => (value != null && value.length > 50) ? 'Maximum 50 characters' : null,
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Add to favourites'),
                      subtitle: const Text('Save this item in your favourites list.'),
                      value: _favorite,
                      onChanged: (value) => setState(() => _favorite = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save food item'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
            ),
            const SizedBox(height: 8),
            Text('* Required fields', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
