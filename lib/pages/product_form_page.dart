import 'package:hef_mobile/models/product.dart';
import 'package:hef_mobile/services/api_client.dart';
import 'package:hef_mobile/services/product_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _quantityCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _imageUrlCtrl;
  late final TextEditingController _labelsCtrl;
  late final TextEditingController _caloriesCtrl;
  late final TextEditingController _sugarsCtrl;
  late final TextEditingController _saltCtrl;
  late final TextEditingController _fatCtrl;
  late final TextEditingController _fiberCtrl;
  late final TextEditingController _co2Ctrl;
  late final TextEditingController _originCtrl;
  late final TextEditingController _packagingCtrl;
  late final TextEditingController _ingredientsCtrl;
  late final TextEditingController _allergensCtrl;

  late String _category;
  late String _ecoGrade;
  late String _nutriGrade;
  int? _novaGroup;
  late String _sugarsLevel;
  late String _saltLevel;
  late String _fatLevel;
  bool _submitting = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _brandCtrl = TextEditingController(text: p?.brand ?? '');
    _quantityCtrl = TextEditingController(text: p?.quantity ?? '');
    _descriptionCtrl = TextEditingController(text: p?.description ?? '');
    _imageUrlCtrl = TextEditingController(text: p?.imageUrl ?? '');
    _labelsCtrl = TextEditingController(text: p?.labels.join(', ') ?? '');
    _caloriesCtrl = TextEditingController(text: _numText(p?.calories100g));
    _sugarsCtrl = TextEditingController(text: _numText(p?.sugars100g));
    _saltCtrl = TextEditingController(text: _numText(p?.salt100g));
    _fatCtrl = TextEditingController(text: _numText(p?.fat100g));
    _fiberCtrl = TextEditingController(text: _numText(p?.fiber100g));
    _co2Ctrl = TextEditingController(text: _numText(p?.co2Kg));
    _originCtrl = TextEditingController(text: p?.origin ?? '');
    _packagingCtrl = TextEditingController(text: p?.packaging ?? '');
    _ingredientsCtrl = TextEditingController(text: p?.ingredients ?? '');
    _allergensCtrl = TextEditingController(text: p?.allergens ?? '');

    _category = (p != null && ProductCategories.all.contains(p.category))
        ? p.category
        : 'Other';
    _ecoGrade = p?.ecoGrade ?? '';
    _nutriGrade = p?.nutriGrade ?? '';
    _novaGroup = p?.novaGroup;
    _sugarsLevel = p?.sugarsLevel ?? '';
    _saltLevel = p?.saltLevel ?? '';
    _fatLevel = p?.fatLevel ?? '';
  }

  @override
  void dispose() {
    _barcodeCtrl.dispose();
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _quantityCtrl.dispose();
    _descriptionCtrl.dispose();
    _imageUrlCtrl.dispose();
    _labelsCtrl.dispose();
    _caloriesCtrl.dispose();
    _sugarsCtrl.dispose();
    _saltCtrl.dispose();
    _fatCtrl.dispose();
    _fiberCtrl.dispose();
    _co2Ctrl.dispose();
    _originCtrl.dispose();
    _packagingCtrl.dispose();
    _ingredientsCtrl.dispose();
    _allergensCtrl.dispose();
    super.dispose();
  }

  String _numText(double? value) => value == null ? '' : value.toString();

  double? _parseOptDouble(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final input = ProductInput(
      barcode: _barcodeCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      brand: _brandCtrl.text.trim(),
      category: _category,
      quantity: _quantityCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      imageUrl: _imageUrlCtrl.text.trim(),
      labels: _labelsCtrl.text.trim(),
      ecoGrade: _ecoGrade,
      nutriGrade: _nutriGrade,
      novaGroup: _novaGroup,
      sugars100g: _parseOptDouble(_sugarsCtrl.text),
      sugarsLevel: _sugarsLevel,
      salt100g: _parseOptDouble(_saltCtrl.text),
      saltLevel: _saltLevel,
      fat100g: _parseOptDouble(_fatCtrl.text),
      fatLevel: _fatLevel,
      calories100g: _parseOptDouble(_caloriesCtrl.text),
      fiber100g: _parseOptDouble(_fiberCtrl.text),
      co2Kg: _parseOptDouble(_co2Ctrl.text),
      origin: _originCtrl.text.trim(),
      packaging: _packagingCtrl.text.trim(),
      ingredients: _ingredientsCtrl.text.trim(),
      allergens: _allergensCtrl.text.trim(),
    );

    final api = context.read<ProductApi>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = _isEdit
          ? await api.update(widget.product!.barcode, input)
          : await api.create(input);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Product successfully updated.'
                : 'Product successfully added.',
          ),
        ),
      );
      Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.userMessage)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save product.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    final colors = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: colors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Product' : 'Add Product')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('product_barcode_field'),
                controller: _barcodeCtrl,
                enabled: !_isEdit,
                keyboardType: TextInputType.number,
                decoration: _decoration('Barcode', hint: '8-14 digits'),
                validator: (v) {
                  if (_isEdit) return null;
                  if (v == null || !isValidBarcode(v)) {
                    return 'Barcode must be 8-14 digits.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('product_name_field'),
                controller: _nameCtrl,
                decoration: _decoration('Product Name'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Product name is required.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('product_brand_field'),
                controller: _brandCtrl,
                decoration: _decoration('Brand'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: _decoration('Category'),
                items: [
                  for (final cat in ProductCategories.all)
                    DropdownMenuItem(value: cat, child: Text(cat)),
                ],
                onChanged: (val) => setState(() => _category = val ?? 'Other'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantityCtrl,
                decoration: _decoration('Quantity', hint: 'e.g. 1 L, 250 g'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionCtrl,
                maxLines: 2,
                decoration: _decoration('Short Description'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _imageUrlCtrl,
                keyboardType: TextInputType.url,
                decoration: _decoration('Image URL'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _labelsCtrl,
                decoration: _decoration('Labels', hint: 'Organic, Vegan'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _ecoGrade,
                      decoration: _decoration('Eco-Score'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Unknown'),
                        ),
                        for (final g in ProductGrades.all)
                          DropdownMenuItem(
                            value: g,
                            child: Text(g.toUpperCase()),
                          ),
                      ],
                      onChanged: (val) => setState(() => _ecoGrade = val ?? ''),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _nutriGrade,
                      decoration: _decoration('Nutri-Score'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Unknown'),
                        ),
                        for (final g in ProductGrades.all)
                          DropdownMenuItem(
                            value: g,
                            child: Text(g.toUpperCase()),
                          ),
                      ],
                      onChanged: (val) =>
                          setState(() => _nutriGrade = val ?? ''),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _novaGroup,
                decoration: _decoration('NOVA Group'),
                items: const [
                  DropdownMenuItem(value: null, child: Text('Not classified')),
                  DropdownMenuItem(value: 1, child: Text('Group 1')),
                  DropdownMenuItem(value: 2, child: Text('Group 2')),
                  DropdownMenuItem(value: 3, child: Text('Group 3')),
                  DropdownMenuItem(value: 4, child: Text('Group 4')),
                ],
                onChanged: (val) => setState(() => _novaGroup = val),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _decoration('Calories / 100g'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _fiberCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _decoration('Fiber (g)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _NutrientInputRow(
                label: 'Sugars (g)',
                controller: _sugarsCtrl,
                level: _sugarsLevel,
                decoration: _decoration,
                onLevelChanged: (val) => setState(() => _sugarsLevel = val),
              ),
              const SizedBox(height: 12),
              _NutrientInputRow(
                label: 'Salt (g)',
                controller: _saltCtrl,
                level: _saltLevel,
                decoration: _decoration,
                onLevelChanged: (val) => setState(() => _saltLevel = val),
              ),
              const SizedBox(height: 12),
              _NutrientInputRow(
                label: 'Fat (g)',
                controller: _fatCtrl,
                level: _fatLevel,
                decoration: _decoration,
                onLevelChanged: (val) => setState(() => _fatLevel = val),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _co2Ctrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: _decoration('CO2 (kg / 100g)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _originCtrl,
                decoration: _decoration('Origin'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _packagingCtrl,
                decoration: _decoration('Packaging'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ingredientsCtrl,
                maxLines: 3,
                decoration: _decoration('Ingredients'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _allergensCtrl,
                decoration: _decoration('Allergens'),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  key: const Key('product_form_submit'),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Save Changes' : 'Add Product'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NutrientInputRow extends StatelessWidget {
  const _NutrientInputRow({
    required this.label,
    required this.controller,
    required this.level,
    required this.decoration,
    required this.onLevelChanged,
  });

  final String label;
  final TextEditingController controller;
  final String level;
  final InputDecoration Function(String label, {String? hint}) decoration;
  final ValueChanged<String> onLevelChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: decoration(label),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: level,
            decoration: decoration('Level'),
            items: [
              const DropdownMenuItem(value: '', child: Text('None')),
              for (final item in ProductLevels.all)
                DropdownMenuItem(
                  value: item,
                  child: Text(item[0].toUpperCase() + item.substring(1)),
                ),
            ],
            onChanged: (val) => onLevelChanged(val ?? ''),
          ),
        ),
      ],
    );
  }
}
