import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../domain/entities/business.dart';
import '../../providers/business_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/error_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class BusinessProfileScreen extends ConsumerStatefulWidget {
  const BusinessProfileScreen({super.key});

  @override
  ConsumerState<BusinessProfileScreen> createState() => _BusinessProfileScreenState();
}

class _BusinessProfileScreenState extends ConsumerState<BusinessProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  Business? _business;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBusinessProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadBusinessProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    await ref.read(businessProvider.notifier).loadBusinesses();
    if (!mounted) return;
    final businessState = ref.read(businessProvider);

    if (businessState.currentBusiness != null) {
      _business = businessState.currentBusiness!;
      _nameController.text = _business!.name;
      _addressController.text = _business!.address ?? '';
      _phoneController.text = _business!.phone ?? '';
      _emailController.text = _business!.email ?? '';
    }
    setState(() {
      _isLoading = false;
      _error = businessState.error;
    });
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final strings = ref.read(appStringsProvider);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final updatedBusiness = Business(
      id: _business?.id ?? 1,
      name: _nameController.text.trim(),
      address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
      phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
      gstNumber: _business?.gstNumber,
      panNumber: _business?.panNumber,
      logoPath: _business?.logoPath,
      bankName: _business?.bankName,
      accountNumber: _business?.accountNumber,
      ifscCode: _business?.ifscCode,
      invoiceFooter: _business?.invoiceFooter,
      createdAt: _business?.createdAt ?? now,
      updatedAt: now,
    );

    final success = _business == null
        ? await ref.read(businessProvider.notifier).addBusiness(updatedBusiness)
        : await ref.read(businessProvider.notifier).updateBusiness(updatedBusiness);

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? strings.t('تم حفظ معلومات المحل بنجاح', 'Store info saved successfully')
              : strings.t('تعذّر حفظ المعلومات', 'Failed to save store info'),
        ),
      ),
    );
    if (success) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);

    return Scaffold(
      drawer: const AppDrawer(currentRoute: Routes.businessProfile),
      appBar: AppBar(title: Text(strings.navShopInfo)),
      body: _isLoading
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LoadingSkeleton(
                  width: double.infinity,
                  height: 110,
                  borderRadius: BorderRadius.circular(14),
                ),
                const SizedBox(height: 14),
                LoadingSkeleton(
                  width: double.infinity,
                  height: 280,
                  borderRadius: BorderRadius.circular(14),
                ),
              ],
            )
          : _error != null
              ? ErrorState(message: _error!, onRetry: _loadBusinessProfile)
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppColors.primary,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _nameController.text.isNotEmpty
                                          ? _nameController.text
                                          : strings.appName,
                                      style: AppTextStyles.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      strings.t(
                                        'تظهر هذه البيانات في الإيصالات وكشوفات الحساب PDF',
                                        'Shown on receipts and account statement PDFs',
                                      ),
                                      style: AppTextStyles.bodySmall.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                controller: _nameController,
                                enabled: !_isSaving,
                                decoration: InputDecoration(
                                  labelText: strings.t('اسم المحل *', 'Store Name *'),
                                  prefixIcon: const Icon(Icons.storefront_outlined),
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? strings.t('يرجى إدخال اسم المحل', 'Please enter store name')
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _phoneController,
                                enabled: !_isSaving,
                                decoration: InputDecoration(
                                  labelText: strings.t('رقم الهاتف (اختياري)', 'Phone (Optional)'),
                                  prefixIcon: const Icon(Icons.phone_outlined),
                                ),
                                keyboardType: TextInputType.phone,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _addressController,
                                enabled: !_isSaving,
                                decoration: InputDecoration(
                                  labelText: strings.t('العنوان (اختياري)', 'Address (Optional)'),
                                  prefixIcon: const Icon(Icons.location_on_outlined),
                                ),
                                maxLines: 2,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _emailController,
                                enabled: !_isSaving,
                                decoration: InputDecoration(
                                  labelText: strings.t('البريد الإلكتروني (اختياري)', 'Email (Optional)'),
                                  prefixIcon: const Icon(Icons.email_outlined),
                                ),
                                keyboardType: TextInputType.emailAddress,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AppPrimaryButton(
                        label: strings.save,
                        icon: Icons.check_rounded,
                        fullWidth: true,
                        isLoading: _isSaving,
                        onPressed: _saveProfile,
                      ),
                    ],
                  ),
                ),
    );
  }
}
