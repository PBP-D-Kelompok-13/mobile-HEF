import 'package:hef_mobile/models/product.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerSheet extends StatefulWidget {
  const BarcodeScannerSheet({super.key});

  @override
  State<BarcodeScannerSheet> createState() => _BarcodeScannerSheetState();
}

class _BarcodeScannerSheetState extends State<BarcodeScannerSheet> {
  final _manualController = TextEditingController();
  final _scannerController = MobileScannerController();
  bool _resolved = false;
  String? _error;

  @override
  void dispose() {
    _manualController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _submitCode(String raw) {
    if (_resolved) return;
    final code = raw.trim();
    if (!isValidBarcode(code)) {
      setState(() => _error = 'Barcode must be 8-14 digits.');
      return;
    }
    _resolved = true;
    Navigator.of(context).pop(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Scan Product Barcode',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 220,
                  child: MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      for (final barcode in capture.barcodes) {
                        final raw = barcode.rawValue;
                        if (raw != null && isValidBarcode(raw)) {
                          _submitCode(raw);
                          return;
                        }
                      }
                    },
                    errorBuilder: (context, error) => Container(
                      color: colors.secondaryContainer.withValues(alpha: 0.4),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Camera unavailable. Enter the barcode manually below.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('manual_barcode_field'),
                controller: _manualController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.search,
                onSubmitted: _submitCode,
                decoration: InputDecoration(
                  labelText: 'Or enter barcode (8-14 digits)',
                  hintText: 'e.g. 3017620422003',
                  errorText: _error,
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: const Key('manual_barcode_submit'),
                onPressed: () => _submitCode(_manualController.text),
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Lookup Barcode'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
