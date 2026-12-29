import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/services/local_notification_service.dart';
import '../../../core/services/share_service.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/text_styles.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/customer.dart';
import '../../../domain/entities/reminder.dart';
import '../../providers/business_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/reminder_list_provider.dart';
import '../../widgets/common/app_buttons.dart';
import '../../widgets/common/app_drawer.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/common/loading_skeleton.dart';

class RemindersHubScreen extends ConsumerStatefulWidget {
  const RemindersHubScreen({super.key});

  @override
  ConsumerState<RemindersHubScreen> createState() => _RemindersHubScreenState();
}

class _RemindersHubScreenState extends ConsumerState<RemindersHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _notificationsOptedIn = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final businessId = ref.read(currentBusinessIdProvider);
    final optedIn = await LocalNotificationService.isOptedIn();
    if (mounted) setState(() => _notificationsOptedIn = optedIn);
    await Future.wait([
      ref.read(reminderListProvider.notifier).loadReminders(businessId),
      ref.read(customerListProvider.notifier).loadCustomers(businessId),
      ref.read(businessProvider.notifier).loadBusinesses(),
    ]);
  }

  Future<void> _toggleNotifications(bool value) async {
    final strings = ref.read(appStringsProvider);
    final ok = await LocalNotificationService.setOptIn(value);
    final current = await LocalNotificationService.isOptedIn();
    if (!mounted) return;
    setState(() => _notificationsOptedIn = current);
    if (value && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'لم يتم منح إذن الإشعارات. يمكنك تفعيله من إعدادات النظام.',
              'Notification permission was not granted. Enable it in system settings.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _showAddReminderSheet() async {
    final strings = ref.read(appStringsProvider);
    final customers = ref.read(customerListProvider).customers;
    if (customers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.noCustomersTitle)),
      );
      return;
    }

    Customer selected = customers.firstWhere(
      (c) => c.hasOutstanding,
      orElse: () => customers.first,
    );
    final amountController = TextEditingController(
      text: selected.hasOutstanding ? selected.currentBalance.toStringAsFixed(0) : '',
    );
    final noteController = TextEditingController();
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay pickedTime = const TimeOfDay(hour: 9, minute: 0);
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  strings.t('إضافة تذكير جديد', 'New Reminder'),
                  style: AppTextStyles.titleLarge,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<Customer>(
                  initialValue: selected,
                  decoration: InputDecoration(labelText: strings.selectCustomerLabel),
                  items: customers
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                      .toList(),
                  onChanged: (c) {
                    if (c == null) return;
                    setModalState(() {
                      selected = c;
                      if (c.hasOutstanding) {
                        amountController.text = c.currentBalance.toStringAsFixed(0);
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: strings.amountLabel,
                    suffixText: strings.currencyCode,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: InputDecoration(
                    labelText: strings.t('ملاحظة التذكير', 'Reminder note'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppSecondaryButton(
                        icon: Icons.calendar_today_outlined,
                        label: '${pickedDate.day}/${pickedDate.month}/${pickedDate.year}',
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: pickedDate,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (d != null) setModalState(() => pickedDate = d);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppSecondaryButton(
                        icon: Icons.access_time_rounded,
                        label: pickedTime.format(ctx),
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: pickedTime,
                          );
                          if (t != null) setModalState(() => pickedTime = t);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  label: strings.save,
                  icon: Icons.notifications_active_outlined,
                  fullWidth: true,
                  isLoading: saving,
                  onPressed: () async {
                    if (saving || selected.id == null) return;
                    final amount = double.tryParse(amountController.text.trim()) ?? 0;
                    if (amount <= 0) return;
                    setModalState(() => saving = true);

                    final scheduledAt = DateTime(
                      pickedDate.year,
                      pickedDate.month,
                      pickedDate.day,
                      pickedTime.hour,
                      pickedTime.minute,
                    );
                    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
                    final reminder = Reminder(
                      businessId: ref.read(currentBusinessIdProvider),
                      customerId: selected.id!,
                      title: selected.name,
                      message: noteController.text.trim().isEmpty
                          ? null
                          : noteController.text.trim(),
                      amount: amount,
                      reminderDate: scheduledAt.millisecondsSinceEpoch ~/ 1000,
                      channel: 'NOTIFICATION',
                      createdAt: now,
                      updatedAt: now,
                    );

                    final saved =
                        await ref.read(reminderListProvider.notifier).addReminder(reminder);
                    if (saved?.id != null && _notificationsOptedIn) {
                      await LocalNotificationService.scheduleReminder(
                        id: saved!.id!,
                        title: strings.t('تذكير سداد: ${selected.name}', 'Reminder: ${selected.name}'),
                        body: '${CurrencyUtils.formatCurrency(amount)}'
                            '${reminder.message != null ? ' • ${reminder.message}' : ''}',
                        scheduledAt: scheduledAt,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    amountController.dispose();
    noteController.dispose();
  }

  Future<void> _launchWhatsApp(Reminder reminder, Customer? customer) async {
    if (customer == null) return;
    final strings = ref.read(appStringsProvider);
    final msg = ShareService.formatBalanceMessage(
      business: ref.read(businessProvider).currentBusiness,
      customer: customer,
      isArabic: strings.isArabic,
    );
    final ok = await ShareService.launchWhatsApp(phone: customer.phone, message: msg);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            strings.t(
              'تعذّر فتح واتساب — تأكد من رقم الهاتف',
              'Could not open WhatsApp — check phone number',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(appStringsProvider);
    final state = ref.watch(reminderListProvider);
    final customers = ref.watch(customerListProvider).customers;
    final customerMap = <int, Customer>{
      for (final c in customers)
        if (c.id != null) c.id!: c,
    };

    return Scaffold(
      drawer: AppDrawer(currentRoute: Routes.reminderList, onDataChanged: _loadData),
      appBar: AppBar(
        title: Text(strings.navReminders),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: '${strings.overdueCount} (${state.overdueReminders.length})'),
            Tab(text: '${strings.t('القادمة', 'Upcoming')} (${state.upcomingReminders.length})'),
            Tab(text: '${strings.t('مُنفّذة', 'Done')} (${state.sentReminders.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          SwitchListTile(
            secondary: Icon(
              _notificationsOptedIn
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              color: _notificationsOptedIn ? AppColors.accent : null,
            ),
            title: Text(
              strings.t('تنبيهات الجهاز المحلية', 'Local device alerts'),
              style: AppTextStyles.titleSmall,
            ),
            subtitle: Text(
              strings.t(
                'اختياري لك فقط — لا يرسل التطبيق أي رسالة تلقائية للعملاء',
                'Opt-in for you only — never auto-messages customers',
              ),
              style: AppTextStyles.bodySmall,
            ),
            value: _notificationsOptedIn,
            onChanged: _toggleNotifications,
          ),
          const Divider(height: 1),
          Expanded(
            child: state.isLoading && state.reminders.isEmpty
                ? ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 4,
                    itemBuilder: (_, __) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LoadingSkeleton(
                        width: double.infinity,
                        height: 76,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(state.overdueReminders, customerMap, strings, isOverdue: true),
                      _buildList(state.upcomingReminders, customerMap, strings),
                      _buildList(state.sentReminders, customerMap, strings, isDone: true),
                    ],
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddReminderSheet,
        icon: const Icon(Icons.add_alarm_rounded),
        label: Text(strings.t('إضافة تذكير', 'Add Reminder')),
      ),
    );
  }

  Widget _buildList(
    List<Reminder> items,
    Map<int, Customer> customerMap,
    AppStrings strings, {
    bool isOverdue = false,
    bool isDone = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final debtColor = isDark ? AppColors.errorLight : AppColors.error;

    if (items.isEmpty) {
      return EmptyState(
        icon: Icons.notifications_none_rounded,
        iconSize: 56,
        title: isOverdue ? strings.noOverdue : strings.t('لا توجد تذكيرات', 'No reminders'),
        subtitle: strings.t(
          'أضف تذكيراً لمتابعة مواعيد التحصيل على جهازك',
          'Add a reminder to track follow-ups on your device',
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final reminder = items[index];
          final customer = customerMap[reminder.customerId];
          final color = isDone
              ? AppColors.success
              : isOverdue
                  ? debtColor
                  : AppColors.accent;
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  isDone ? Icons.check_rounded : Icons.alarm_rounded,
                  color: color,
                ),
              ),
              title: Text(customer?.name ?? reminder.title, style: AppTextStyles.titleSmall),
              subtitle: Text(
                '${AppDateUtils.formatTimestamp(reminder.reminderDate)}'
                '${(reminder.message?.isNotEmpty ?? false) ? ' • ${reminder.message}' : ''}',
                style: AppTextStyles.bodySmall.copyWith(
                  color: isOverdue ? debtColor : null,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    CurrencyUtils.formatCurrency(reminder.amount),
                    style: AppTextStyles.transactionAmount.copyWith(color: color),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (action) async {
                      if (action == 'wa') await _launchWhatsApp(reminder, customer);
                      if (action == 'done') {
                        await ref.read(reminderListProvider.notifier).markSent(reminder);
                        if (reminder.id != null) {
                          await LocalNotificationService.cancelReminder(reminder.id!);
                        }
                      }
                      if (action == 'delete') {
                        await ref.read(reminderListProvider.notifier).deleteReminder(reminder);
                        if (reminder.id != null) {
                          await LocalNotificationService.cancelReminder(reminder.id!);
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      if (customer?.phone?.trim().isNotEmpty ?? false)
                        PopupMenuItem(
                          value: 'wa',
                          child: Text(strings.t('فتح واتساب', 'Open WhatsApp')),
                        ),
                      if (!isDone)
                        PopupMenuItem(
                          value: 'done',
                          child: Text(strings.t('تمت المتابعة', 'Mark Done')),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(strings.delete, style: TextStyle(color: debtColor)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
