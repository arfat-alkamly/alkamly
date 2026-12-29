import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injection.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/validation_utils.dart';
import '../../../domain/entities/customer.dart';
import '../../providers/customer_provider.dart';
import '../../widgets/common/app_buttons.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  final Customer? customer; // For editing

  const AddCustomerScreen({super.key, this.customer});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isSubmitting = false;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.customer!.name;
      _phoneController.text = widget.customer!.phone ?? '';
      _emailController.text = widget.customer!.email ?? '';
      _addressController.text = widget.customer!.address ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomer() async {
    // Double-submit guard
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    final strings = ref.read(appStringsProvider);

    try {
      final businessId = ref.read(currentBusinessIdProvider);
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final customer = Customer(
        id: _isEditing ? widget.customer!.id : null,
        businessId: businessId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        openingBalance: _isEditing ? widget.customer!.openingBalance : 0.0,
        openingBalanceType: _isEditing ? widget.customer!.openingBalanceType : 'CREDIT',
        currentBalance: _isEditing ? widget.customer!.currentBalance : 0.0,
        createdAt: _isEditing ? widget.customer!.createdAt : now,
        updatedAt: now,
      );

      final result = _isEditing
          ? await ref.read(updateCustomerUseCaseProvider)(customer)
          : await ref.read(addCustomerUseCaseProvider)(customer);

      if (!mounted) return;
      result.fold(
        (failure) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(failure.message)),
          );
        },
        (saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isEditing
                    ? strings.t('تم تحديث بيانات العميل بنجاح', 'Customer updated successfully')
                    : strings.t('تمت إضافة العميل بنجاح', 'Customer added successfully'),
              ),
            ),
          );
          Navigator.pop(context, saved);
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editCustomer : strings.addCustomer),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.t('اسم العميل *', 'Customer Name *'),
                hintText: strings.t('اكتب اسم العميل', 'Enter customer name'),
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
              textCapitalization: TextCapitalization.words,
              validator: ValidationUtils.validateCustomerNameField,
              autofocus: !_isEditing,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.t('رقم الهاتف (اختياري)', 'Phone Number (Optional)'),
                hintText: '7XXXXXXXX',
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
              keyboardType: TextInputType.phone,
              validator: ValidationUtils.validateOptionalPhoneField,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.t('البريد الإلكتروني (اختياري)', 'Email (Optional)'),
                hintText: 'name@example.com',
                prefixIcon: const Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                return ValidationUtils.isValidEmail(value)
                    ? null
                    : strings.t('البريد الإلكتروني غير صحيح', 'Invalid email address');
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _addressController,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                labelText: strings.t('العنوان (اختياري)', 'Address (Optional)'),
                hintText: strings.t('اكتب العنوان', 'Enter address'),
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 28),
            AppPrimaryButton(
              label: _isEditing
                  ? strings.t('حفظ التعديلات', 'Save Changes')
                  : strings.addCustomer,
              icon: Icons.check_rounded,
              fullWidth: true,
              isLoading: _isSubmitting,
              onPressed: _saveCustomer,
            ),
          ],
        ),
      ),
    );
  }
}
