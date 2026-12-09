import 'package:hef_mobile/models/ingredient.dart';
import 'package:hef_mobile/theme/hef_accent_colors.dart';
import 'package:hef_mobile/widgets/ingredient_photo_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Form shared by the Add and Edit Ingredient pages.
class IngredientForm extends StatefulWidget {
  const IngredientForm({
    required this.submitLabel,
    required this.onSubmit,
    required this.onCancel,
    this.initial,
    this.pickPhoto,
    super.key,
  });

  final Ingredient? initial;
  final String submitLabel;

  /// Called with valid input. Handle errors inside; the form just waits for
  /// the future to finish before re-enabling the buttons.
  final Future<void> Function(IngredientInput input) onSubmit;
  final VoidCallback onCancel;

  /// Overridable for tests; defaults to the gallery picker.
  final PickIngredientPhoto? pickPhoto;

  @override
  State<IngredientForm> createState() => _IngredientFormState();
}

class _IngredientFormState extends State<IngredientForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _dateController;
  String? _category;
  DateTime? _date;
  IngredientPhoto? _photo;
  bool _removePhoto = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _quantityController = TextEditingController(text: initial?.quantity ?? '');
    _category = initial?.category;
    _date = initial?.expirationDate;
    _dateController = TextEditingController(
      text: _date == null ? '' : formatDisplayDate(_date!),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateController.text = formatDisplayDate(picked);
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        IngredientInput(
          name: _nameController.text.trim(),
          category: _category!,
          quantity: _quantityController.text.trim(),
          expirationDate: _date!,
          photo: _photo,
          removePhoto: _removePhoto && _photo == null,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _decoration(BuildContext context, String hint) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: color),
    );

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border(scheme.outline),
      enabledBorder: border(scheme.outline),
      focusedBorder: border(scheme.primary),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error),
    );
  }

  Widget _label(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = theme.extension<HefAccentColors>();

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(context, 'Ingredient Name'),
          TextFormField(
            key: const Key('ingredient_name_field'),
            controller: _nameController,
            textInputAction: TextInputAction.next,
            maxLength: 100,
            decoration: _decoration(
              context,
              'e.g., Spinach',
            ).copyWith(counterText: ''),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Please enter an ingredient name'
                : null,
          ),
          _label(context, 'Category'),
          DropdownButtonFormField<String>(
            key: const Key('ingredient_category_field'),
            // ignore: deprecated_member_use
            value: _category,
            isExpanded: true,
            borderRadius: BorderRadius.circular(18),
            decoration: _decoration(context, 'Category'),
            items: [
              for (final category in IngredientCategories.all)
                DropdownMenuItem(value: category, child: Text(category)),
            ],
            onChanged: (value) => setState(() => _category = value),
            validator: (value) =>
                value == null ? 'Please choose a category' : null,
          ),
          _label(context, 'Quantity'),
          TextFormField(
            key: const Key('ingredient_quantity_field'),
            controller: _quantityController,
            textInputAction: TextInputAction.next,
            maxLength: 50,
            decoration: _decoration(
              context,
              'e.g., 2 pcs',
            ).copyWith(counterText: ''),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Please enter a quantity'
                : null,
          ),
          _label(context, 'Expiration Date'),
          TextFormField(
            key: const Key('ingredient_date_field'),
            controller: _dateController,
            readOnly: true,
            onTap: _pickDate,
            decoration: _decoration(context, 'DD/MM/YYYY').copyWith(
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            validator: (_) =>
                _date == null ? 'Please choose an expiration date' : null,
          ),
          _label(context, 'Photo (optional)'),
          IngredientPhotoPicker(
            photo: _photo,
            existingImageUrl: _removePhoto ? null : widget.initial?.imageUrl,
            pickPhoto: widget.pickPhoto,
            onPicked: (photo) => setState(() {
              _photo = photo;
              _removePhoto = false;
            }),
            onRemoved: () => setState(() {
              _photo = null;
              _removePhoto = widget.initial?.imageUrl != null;
            }),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const Key('ingredient_submit_button'),
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.secondaryContainer,
                    foregroundColor: scheme.onSurface,
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(widget.submitLabel),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  key: const Key('ingredient_cancel_button'),
                  onPressed: _submitting ? null : widget.onCancel,
                  style: FilledButton.styleFrom(
                    backgroundColor: accent?.orange ?? const Color(0xFFFF6B5E),
                    foregroundColor: const Color(0xFF21352A),
                    minimumSize: const Size(0, 46),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
