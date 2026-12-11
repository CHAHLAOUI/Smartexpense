import 'dart:io';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../features/auth/viewmodels/auth_view_model.dart';
import '../../expenses/models/expense.dart';
import '../../expenses/viewmodels/expense_view_model.dart';
import '../../expenses/widgets/expense_editor.dart';

Future<void> showReceiptScanner(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const ReceiptScannerSheet(),
    );

class ReceiptScannerSheet extends StatefulWidget {
  const ReceiptScannerSheet({super.key});
  @override
  State<ReceiptScannerSheet> createState() => _ReceiptScannerSheetState();
}

class _ReceiptScannerSheetState extends State<ReceiptScannerSheet> {
  final _picker = ImagePicker();
  final _merchant = TextEditingController();
  final _amount = TextEditingController();
  XFile? _image;
  String _category = 'Groceries';
  String? _notice;
  bool _loading = false;
  bool _mock = false;

  @override
  void dispose() {
    _merchant.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1800,
    );
    if (file == null || !mounted) return;
    setState(() {
      _image = file;
      _loading = true;
      _notice = null;
    });
    final auth = context.read<AuthViewModel>();
    if (auth.isDemo) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() {
        _merchant.text = 'Demo Market';
        _amount.text = '128.50';
        _category = 'Groceries';
        _mock = true;
        _loading = false;
        _notice =
            'Mock AI preview. Review and correct these synthetic values before saving.';
      });
      return;
    }
    try {
      final api = context.read<ApiClient>();
      final response = await api.dio.post(
        '/receipts/scan',
        data: FormData.fromMap({
          'image': await MultipartFile.fromFile(file.path, filename: file.name),
        }),
      );
      final data = response.data as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _merchant.text = (data['merchant'] ?? '').toString();
        _amount.text = (data['total'] ?? '').toString();
        _category = expenseCategories.contains(data['suggested_category'])
            ? data['suggested_category'] as String
            : 'Other';
        _mock = data['provider'] == 'mock';
        _notice = _mock
            ? 'Mock AI extraction. Review each field before saving.'
            : 'Review the extracted receipt details before saving.';
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(
        () => _notice = error.response?.data?['detail']?.toString() ??
            'Could not read this receipt. Try another image or enter the expense manually.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final value = double.tryParse(_amount.text.replaceAll(',', '.'));
    if (_merchant.text.trim().isEmpty || value == null || value <= 0) {
      setState(() => _notice = 'Add a merchant and a valid total amount.');
      return;
    }
    final saved = await context.read<ExpenseViewModel>().save(
          Expense(
            id: 'receipt-${DateTime.now().microsecondsSinceEpoch}',
            title: _merchant.text.trim(),
            merchant: _merchant.text.trim(),
            category: _category,
            amount: value,
            date: DateTime.now(),
          ),
        );
    if (mounted && saved) {
      Navigator.pop(context);
    }
    if (mounted && !saved) {
      setState(
        () => _notice = 'Could not save this expense. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          4,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Scan a receipt',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Capture or choose an image. Check all extracted details before adding it.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              if (_image == null)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _loading ? null : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            _loading ? null : () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                  ],
                )
              else
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    height: 180,
                    child: Image.file(File(_image!.path), fit: BoxFit.cover),
                  ),
                ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_image != null && !_loading) ...[
                const SizedBox(height: 15),
                TextField(
                  controller: _merchant,
                  decoration: const InputDecoration(
                    labelText: 'Merchant name',
                    prefixIcon: Icon(Icons.store_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Total (MAD)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Suggested category',
                  ),
                  items: [
                    for (final category in expenseCategories)
                      DropdownMenuItem(value: category, child: Text(category)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                if (_notice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _notice!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                if (_mock)
                  const Padding(
                    padding: EdgeInsets.only(top: 5),
                    child: Text(
                      'Mock AI · no external AI provider used',
                      style: TextStyle(color: Colors.deepOrange, fontSize: 12),
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _save,
                  child: const Text('Add this expense'),
                ),
              ] else if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_notice!),
                ),
              const SizedBox(height: 6),
            ],
          ),
        ),
      );
}
