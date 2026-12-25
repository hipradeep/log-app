import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:log/core/core_ui.dart';
import 'package:log/core/core_services.dart';
import '../models/budget.dart';
import '../services/budget_service.dart';
import 'transaction_detail_screen.dart';
import '../widgets/category_breakdown_sheet.dart';
import '../widgets/transaction_filter_sheet.dart';

class AddBudgetScreen extends StatefulWidget {
  final Budget? existingBudget;
  final bool isCopy;

  const AddBudgetScreen({
    super.key,
    this.existingBudget,
    this.isCopy = false,
  });

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  static final DateFormat _rangeFormatter = DateFormat('MMMM d, yyyy');
  static final DateFormat _txDateFormat = DateFormat('d MMM yyyy - h:mm a');
  final _formKey = GlobalKey<FormState>();
  final BudgetService _budgetService = BudgetService();

  List<String> _predefinedCategories = [
    'Expenses',
    'Salary',
    'Travel',
    'Earning',
  ];

  late TextEditingController _nameController;
  late TextEditingController _categoryNameController;
  late TextEditingController _limitController;
  late TextEditingController _descriptionController;

  late String _selectedPeriod;
  DateTime? _startDate;
  DateTime? _endDate;
  late bool _repeat;
  late List<int> _repeatDays;
  late TimeOfDay? _scheduledTime;
  late bool _alertEnabled;
  late double _alertThreshold;
  bool _alertExpanded = false;
  bool _repeatExpanded = false;

  Future<void> _loadBudgetCategories() async {
    final categories = await CacheService().getBudgetCategories();
    if (mounted) {
      setState(() {
        _predefinedCategories = categories;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadBudgetCategories();

    final budget = widget.existingBudget;
    final isCopy = widget.isCopy;
    _nameController = TextEditingController(
      text: budget != null ? (isCopy ? '${budget.name} Copy' : budget.name) : '',
    );
    _categoryNameController = TextEditingController(text: budget?.categoryName ?? '');
    _categoryNameController.addListener(() {
      if (mounted) setState(() {});
    });
    _limitController = TextEditingController(
      text: budget != null ? budget.limit.toStringAsFixed(0) : '',
    );
    _descriptionController = TextEditingController(text: budget?.description ?? '');
    _selectedPeriod = budget?.period ?? 'monthly';
    _startDate = isCopy ? null : budget?.startDate;
    _endDate = isCopy ? null : budget?.endDate;
    _repeat = budget?.repeat ?? true;
    _repeatDays = budget != null ? List<int>.from(budget.repeatDays) : [1, 2, 3, 4, 5, 6, 7];

    if (budget?.scheduledTime != null) {
      try {
        final parts = budget!.scheduledTime!.split(':');
        if (parts.length == 2) {
          _scheduledTime = TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          );
        }
      } catch (_) {
        _scheduledTime = null;
      }
    } else {
      _scheduledTime = null;
    }
    _alertEnabled = budget?.alertEnabled ?? true;
    _alertThreshold = budget?.alertThreshold ?? 0.7;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryNameController.dispose();
    _limitController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatTimeForDisplay(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _formatTimeOfDay(TimeOfDay t) {
    final hr = t.hour.toString().padLeft(2, '0');
    final min = t.minute.toString().padLeft(2, '0');
    return '$hr:$min';
  }

  void _deleteBudget() async {
    if (widget.existingBudget == null) return;
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Budget Category'),
        content: Text('Are you sure you want to delete "${widget.existingBudget!.name}"? This will delete all logged expenses under it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _budgetService.deleteBudget(widget.existingBudget!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Budget deleted successfully.'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  void _toggleBudgetComplete() async {
    if (widget.existingBudget == null) return;
    final newActive = !widget.existingBudget!.isActive;

    await _budgetService.toggleBudget(widget.existingBudget!.id, newActive);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(newActive ? 'Budget marked as active.' : 'Budget completed/ended.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    }
  }

  void _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    final categoryName = _categoryNameController.text.trim();
    if (categoryName.isNotEmpty) {
      await CacheService().addBudgetCategory(categoryName);
    }

    final limit = double.tryParse(_limitController.text) ?? 0.0;
    if (limit <= 0) return;

    final timeStr = _scheduledTime != null ? _formatTimeOfDay(_scheduledTime!) : null;
    final isEditing = widget.existingBudget != null && !widget.isCopy;

    final start = _startDate ?? (
      _selectedPeriod == 'weekly'
          ? () {
              final now = DateTime.now();
              final monday = now.subtract(Duration(days: now.weekday - 1));
              return DateTime(monday.year, monday.month, monday.day);
            }()
          : () {
              final now = DateTime.now();
              return DateTime(now.year, now.month, 1);
            }()
    );

    final end = _endDate ?? (
      _selectedPeriod == 'weekly'
          ? () {
              final now = DateTime.now();
              final monday = now.subtract(Duration(days: now.weekday - 1));
              final sunday = monday.add(const Duration(days: 6));
              return DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59);
            }()
          : () {
              final now = DateTime.now();
              final lastDay = DateTime(now.year, now.month + 1, 0);
              return DateTime(lastDay.year, lastDay.month, lastDay.day, 23, 59, 59);
            }()
    );

    if (isEditing) {
      try {
        await _budgetService.updateBudget(
          widget.existingBudget!.id,
          name: _nameController.text.trim(),
          categoryName: _categoryNameController.text.trim(),
          limit: limit,
          period: _selectedPeriod,
          description: _descriptionController.text.trim(),
          startDate: start,
          endDate: end,
          repeatDays: _repeatDays,
          scheduledTime: timeStr,
          repeat: _repeat,
          alertEnabled: _alertEnabled,
          alertThreshold: _alertThreshold,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Budget updated successfully.'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to update budget: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } else {
      final name = _nameController.text.trim();
      final categoryName = _categoryNameController.text.trim();
      if (name.isEmpty || categoryName.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Please enter both budget name and category.'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
        return;
      }

      try {
        await _budgetService.createBudget(
          name,
          categoryName,
          limit,
          _selectedPeriod,
          description: _descriptionController.text.trim(),
          startDate: start,
          endDate: end,
          repeatDays: _repeatDays,
          scheduledTime: timeStr,
          repeat: _repeat,
          alertEnabled: _alertEnabled,
          alertThreshold: _alertThreshold,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.isCopy ? 'Budget copied successfully.' : 'Budget created successfully.'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create budget: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  void _openBudgetTransactionsScreen() {
    final budget = widget.existingBudget;
    if (budget == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _BudgetTransactionsScreen(
          budget: budget,
          budgetService: _budgetService,
          dateFormat: _txDateFormat,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label, {IconData? icon}) {
    return AppComponents.sectionHeader(
      context,
      title: label,
      icon: icon,
    );
  }

  Widget _buildQuickCategoryChip(String label) {
    final isSelected = _categoryNameController.text.trim().toLowerCase() ==
        label.toLowerCase();
    final primaryAccent = AppTheme.primaryAccentColor(context);
    return GestureDetector(
      onTap: () {
        setState(() {
          _categoryNameController.text = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryContainerColor(context)
              : AppColors.surfaceSecondary(context),
          borderRadius: AppRadius.pillRadius,
          border: Border.all(
            color: isSelected ? primaryAccent : AppColors.divider(context),
            width: isSelected ? 1.2 : AppDimensions.borderWidth,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.micro.copyWith(
            color: isSelected
                ? primaryAccent
                : AppTheme.textSecondaryColor(context),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodChips() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary(context),
        borderRadius: AppRadius.inputRadius,
        border: Border.all(
          color: AppColors.divider(context),
          width: AppDimensions.borderWidth,
        ),
      ),
      child: Row(
        children: [
          _buildPeriodChip('Weekly', 'weekly', Icons.calendar_view_week_rounded),
          _buildPeriodChip('Monthly', 'monthly', Icons.calendar_month_rounded),
        ],
      ),
    );
  }

  Widget _buildPeriodChip(String label, String value, IconData icon) {
    final isSelected = _selectedPeriod == value;
    final primaryAccent = AppTheme.primaryAccentColor(context);
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          _selectedPeriod = value;
          _startDate = null;
          _endDate = null;
        }),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? primaryAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected
                    ? onPrimary
                    : AppTheme.textSecondaryColor(context),
              ),
              const HGapXs(),
              Text(
                label,
                style: AppTextStyles.label.copyWith(
                  color: isSelected
                      ? onPrimary
                      : AppTheme.textSecondaryColor(context),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _calculateDateRange(String period) {
    if (_startDate != null && _endDate != null) {
      return '${_rangeFormatter.format(_startDate!)} - ${_rangeFormatter.format(_endDate!)}';
    }
    final now = DateTime.now();
    if (period == 'weekly') {
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      return '${_rangeFormatter.format(monday)} - ${_rangeFormatter.format(sunday)}';
    } else if (period == 'monthly') {
      final firstDay = DateTime(now.year, now.month, 1);
      final lastDay = DateTime(now.year, now.month + 1, 0);
      return '${_rangeFormatter.format(firstDay)} - ${_rangeFormatter.format(lastDay)}';
    }
    return '';
  }

  Widget _buildDateRangeIndicator() {
    final rangeText = _calculateDateRange(_selectedPeriod);
    if (rangeText.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: InkWell(
        onTap: () async {
          final now = DateTime.now();
          final initialRange = _startDate != null && _endDate != null
              ? DateTimeRange(start: _startDate!, end: _endDate!)
              : null;
          final picked = await showDateRangePicker(
            context: context,
            initialDateRange: initialRange,
            firstDate: now.subtract(const Duration(days: 365 * 2)),
            lastDate: now.add(const Duration(days: 365 * 2)),
            builder: (context, child) {
              final theme = Theme.of(context);
              return Theme(
                data: theme.copyWith(
                  colorScheme: theme.colorScheme.copyWith(
                    primary: AppTheme.primaryColor,
                    surface: AppTheme.surface(context),
                  ),
                ),
                child: child!,
              );
            },
          );
          if (picked != null) {
            setState(() {
              _startDate = picked.start;
              _endDate = picked.end;
            });
          }
        },
        borderRadius: AppRadius.inputRadius,
        child: SizedBox(
          height: AppDimensions.settingRowHeight,
          child: Row(
            children: [
              Icon(
                Icons.date_range_rounded,
                color: _startDate != null
                    ? AppTheme.primaryAccentColor(context)
                    : AppTheme.textSecondaryColor(context),
                size: AppDimensions.iconSm,
              ),
              const HGapSm(),
              Expanded(
                child: Text(
                  rangeText,
                  style: AppTextStyles.label.copyWith(
                    color: AppTheme.headingTextColor(context),
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppTheme.textMutedColor(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingBudget != null && !widget.isCopy;
    final isCompleted = isEditing && !(widget.existingBudget?.isActive ?? true);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: FullScreenPage(
        showScaffold: true,
        isScrollable: true,
        title: isEditing ? 'Edit Budget' : 'New Budget',
        titleStyle: AppTextStyles.heading2,
        showBackButton: true,
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.compactScreenHorizontalPadding,
          vertical: AppSpacing.md,
        ),
        actions: [
          if (!isCompleted)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: FilledButton(
                onPressed: _saveBudget,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryAccentColor(context),
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadius.pillRadius,
                  ),
                  textStyle: AppTextStyles.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Save'),
              ),
            ),
          if (isEditing) ...[
            IconButton(
              icon: Icon(
                Icons.receipt_long_rounded,
                color: AppTheme.headingTextColor(context),
                size: AppDimensions.iconSm,
              ),
              tooltip: 'Transactions',
              onPressed: _openBudgetTransactionsScreen,
            ),
            AppPopupMenuButton(
              onSelected: (value) {
                if (value == 'delete') {
                  _deleteBudget();
                } else if (value == 'toggle_complete') {
                  _toggleBudgetComplete();
                }
              },
              itemBuilder: (context) {
                final isCompleted = !(widget.existingBudget?.isActive ?? true);
                return [
                  PopupMenuItem<String>(
                    value: 'toggle_complete',
                    child: Row(
                      children: [
                        Icon(
                          isCompleted
                              ? Icons.play_circle_outline_rounded
                              : Icons.check_circle_outline_rounded,
                          color: AppTheme.primaryAccentColor(context),
                          size: AppDimensions.iconSm,
                        ),
                        const HGapMd(),
                        Text(
                          isCompleted ? 'Mark Active' : 'Mark Complete',
                          style: AppTextStyles.label.copyWith(
                            color: AppTheme.textPrimaryColor(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          color: AppTheme.errorColor,
                          size: AppDimensions.iconSm,
                        ),
                        const HGapMd(),
                        Text(
                          'Delete Budget',
                          style: AppTextStyles.label.copyWith(
                            color: AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
              },
            ),
          ],
        ],
        children: [
          AbsorbPointer(
            absorbing: isCompleted,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Budget Details Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: AppComponents.largeCardDecoration(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Budget Name',
                          style: AppTextStyles.caption.copyWith(
                            color: AppTheme.textSecondaryColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          style: AppTextStyles.heading2.copyWith(
                            color: isCompleted
                                ? AppTheme.textSecondaryColor(context)
                                : AppTheme.headingTextColor(context),
                          ),
                          decoration: AppComponents.inputDecoration(
                            context,
                            hintText: 'e.g., Monthly Budget',
                          ).copyWith(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Please enter a budget name';
                            }
                            return null;
                          },
                        ),
                        const VGapMd(),
                        Text(
                          'Category',
                          style: AppTextStyles.caption.copyWith(
                            color: AppTheme.textSecondaryColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _categoryNameController,
                          textCapitalization: TextCapitalization.words,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: isCompleted
                                ? AppTheme.textSecondaryColor(context)
                                : AppTheme.headingTextColor(context),
                          ),
                          decoration: AppComponents.inputDecoration(
                            context,
                            hintText: 'Enter or select category',
                            prefixIcon: const Icon(
                              Icons.category_rounded,
                              size: 18,
                            ),
                          ).copyWith(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Please enter a category';
                            }
                            return null;
                          },
                        ),
                        const VGapSm(),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: _predefinedCategories
                              .map((category) => _buildQuickCategoryChip(category))
                              .toList(),
                        ),
                        const VGapMd(),
                        Text(
                          'Budget Limit (₹)',
                          style: AppTextStyles.caption.copyWith(
                            color: AppTheme.textSecondaryColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _limitController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AppTextStyles.heading3.copyWith(
                            color: AppTheme.headingTextColor(context),
                          ),
                          decoration: AppComponents.inputDecoration(
                            context,
                            hintText: 'Enter limit (e.g. 5000)',
                            prefixIcon: const Icon(
                              Icons.currency_rupee_rounded,
                              size: 18,
                            ),
                          ).copyWith(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Please enter a limit';
                            }
                            final limit = double.tryParse(val);
                            if (limit == null || limit <= 0) {
                              return 'Please enter a valid positive number';
                            }
                            return null;
                          },
                        ),
                        const VGapMd(),
                        Text(
                          'Description (optional)',
                          style: AppTextStyles.caption.copyWith(
                            color: AppTheme.textSecondaryColor(context),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 3,
                          minLines: 1,
                          textCapitalization: TextCapitalization.sentences,
                          style: AppTextStyles.bodyRegular.copyWith(
                            color: AppTheme.textPrimaryColor(context),
                          ),
                          decoration: AppComponents.inputDecoration(
                            context,
                            hintText: 'Add a short note (optional)...',
                          ).copyWith(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 2. Tracking Period
                  _buildSectionLabel(
                    'Tracking Period',
                    icon: Icons.calendar_month_rounded,
                  ),
                  const VGapSm(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: AppComponents.cardDecoration(context),
                    child: Column(
                      children: [
                        _buildPeriodChips(),
                        const VGapSm(),
                        Divider(
                          color: AppColors.divider(context),
                          height: 1,
                          thickness: AppDimensions.borderWidth,
                        ),
                        _buildDateRangeIndicator(),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // 3. Settings
                  _buildSectionLabel(
                    'Settings',
                    icon: Icons.settings_rounded,
                  ),
                  const VGapSm(),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: AppComponents.cardDecoration(context),
                    child: Column(
                      children: [
                        // Alert Threshold
                        InkWell(
                          onTap: () =>
                              setState(() => _alertExpanded = !_alertExpanded),
                          borderRadius: AppRadius.inputRadius,
                          child: SizedBox(
                            height: AppDimensions.settingRowHeight,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.notifications_active_rounded,
                                  size: AppDimensions.iconSm,
                                  color: AppTheme.textSecondaryColor(context),
                                ),
                                const HGapSm(),
                                Expanded(
                                  child: Text(
                                    'Alert Threshold',
                                    style: AppTextStyles.label.copyWith(
                                      color: AppTheme.textPrimaryColor(context),
                                    ),
                                  ),
                                ),
                                Text(
                                  _alertEnabled
                                      ? '${(_alertThreshold * 100).round()}%'
                                      : 'Off',
                                  style: AppTextStyles.label.copyWith(
                                    color: _alertEnabled
                                        ? AppTheme.warningColor
                                        : AppTheme.textMutedColor(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const HGapXs(),
                                Icon(
                                  _alertExpanded
                                      ? Icons.keyboard_arrow_down_rounded
                                      : Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppTheme.textMutedColor(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_alertExpanded) ...[
                          SizedBox(
                            height: AppDimensions.settingRowHeight,
                            child: Row(
                              children: [
                                const SizedBox(width: 28),
                                Expanded(
                                  child: Text(
                                    'Enable Budget Alerts',
                                    style: AppTextStyles.label.copyWith(
                                      color:
                                          AppTheme.textSecondaryColor(context),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  height: 24,
                                  child: Transform.scale(
                                    scale: 0.74,
                                    alignment: Alignment.centerRight,
                                    child: Switch.adaptive(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      value: _alertEnabled,
                                      activeTrackColor: AppTheme.warningColor,
                                      activeThumbColor: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                      inactiveThumbColor:
                                          AppTheme.switchInactiveThumbColor(
                                        context,
                                      ),
                                      inactiveTrackColor:
                                          AppTheme.switchInactiveTrackColor(
                                        context,
                                      ),
                                      onChanged: (val) =>
                                          setState(() => _alertEnabled = val),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: _alertEnabled
                                  ? AppTheme.warningColor
                                  : AppColors.divider(context),
                              inactiveTrackColor:
                                  AppTheme.warningColor.withValues(alpha: 0.18),
                              thumbColor: _alertEnabled
                                  ? AppTheme.warningColor
                                  : AppTheme.textMutedColor(context),
                              overlayColor:
                                  AppTheme.warningColor.withValues(alpha: 0.12),
                              trackHeight: 3.5,
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 6.5,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 12,
                              ),
                            ),
                            child: Slider(
                              value: _alertThreshold,
                              min: 0.1,
                              max: 1.0,
                              divisions: 9,
                              onChanged: _alertEnabled
                                  ? (val) =>
                                      setState(() => _alertThreshold = val)
                                  : null,
                            ),
                          ),
                        ],
                        Divider(
                          color: AppColors.divider(context),
                          height: 1,
                          indent: 28,
                          thickness: AppDimensions.borderWidth,
                        ),

                        // Repeat & Active Days
                        InkWell(
                          onTap: () => setState(
                            () => _repeatExpanded = !_repeatExpanded,
                          ),
                          borderRadius: AppRadius.inputRadius,
                          child: SizedBox(
                            height: AppDimensions.settingRowHeight,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.repeat_rounded,
                                  size: AppDimensions.iconSm,
                                  color: AppTheme.textSecondaryColor(context),
                                ),
                                const HGapSm(),
                                Expanded(
                                  child: Text(
                                    'Repeat & Active Days',
                                    style: AppTextStyles.label.copyWith(
                                      color: AppTheme.textPrimaryColor(context),
                                    ),
                                  ),
                                ),
                                Text(
                                  _repeat
                                      ? (_repeatDays.toSet().length == 7
                                          ? 'Every day'
                                          : '${_repeatDays.length} days')
                                      : 'Off',
                                  style: AppTextStyles.label.copyWith(
                                    color: AppTheme.headingTextColor(context),
                                  ),
                                ),
                                const HGapXs(),
                                Icon(
                                  _repeatExpanded
                                      ? Icons.keyboard_arrow_down_rounded
                                      : Icons.chevron_right_rounded,
                                  size: 18,
                                  color: AppTheme.textMutedColor(context),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_repeatExpanded) ...[
                          SizedBox(
                            height: AppDimensions.settingRowHeight,
                            child: Row(
                              children: [
                                const SizedBox(width: 28),
                                Expanded(
                                  child: Text(
                                    'Repeat Budget Cycle',
                                    style: AppTextStyles.label.copyWith(
                                      color:
                                          AppTheme.textSecondaryColor(context),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  height: 24,
                                  child: Transform.scale(
                                    scale: 0.74,
                                    alignment: Alignment.centerRight,
                                    child: Switch.adaptive(
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      value: _repeat,
                                      activeTrackColor:
                                          AppTheme.primaryAccentColor(context),
                                      activeThumbColor: Theme.of(context)
                                          .colorScheme
                                          .onPrimary,
                                      inactiveThumbColor:
                                          AppTheme.switchInactiveThumbColor(
                                        context,
                                      ),
                                      inactiveTrackColor:
                                          AppTheme.switchInactiveTrackColor(
                                        context,
                                      ),
                                      onChanged: (val) =>
                                          setState(() => _repeat = val),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_repeat)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: List.generate(7, (index) {
                                  const dayValues = [1, 2, 3, 4, 5, 6, 7];
                                  const dayLabels = [
                                    'M',
                                    'T',
                                    'W',
                                    'T',
                                    'F',
                                    'S',
                                    'S',
                                  ];
                                  final dayValue = dayValues[index];
                                  final isSelected =
                                      _repeatDays.contains(dayValue);
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        if (isSelected) {
                                          if (_repeatDays.length > 1) {
                                            _repeatDays.remove(dayValue);
                                          }
                                        } else {
                                          _repeatDays.add(dayValue);
                                          _repeatDays.sort();
                                        }
                                      });
                                    },
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? AppColors.primaryContainerColor(
                                                context,
                                              )
                                            : AppColors.surface(context),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppTheme.primaryAccentColor(
                                                  context,
                                                )
                                              : AppColors.divider(context),
                                          width: isSelected
                                              ? 1.5
                                              : AppDimensions.borderWidth,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          dayLabels[index],
                                          style: AppTextStyles.label.copyWith(
                                            color: isSelected
                                                ? AppTheme.primaryAccentColor(
                                                    context,
                                                  )
                                                : AppTheme.textSecondaryColor(
                                                    context,
                                                  ),
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),
                        ],
                        Divider(
                          color: AppColors.divider(context),
                          height: 1,
                          indent: 28,
                          thickness: AppDimensions.borderWidth,
                        ),

                        // Schedule Reminder
                        InkWell(
                          borderRadius: AppRadius.inputRadius,
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: _scheduledTime ??
                                  const TimeOfDay(hour: 9, minute: 0),
                              builder: (context, child) {
                                final theme = Theme.of(context);
                                return Theme(
                                  data: theme.copyWith(
                                    colorScheme: theme.colorScheme.copyWith(
                                      primary:
                                          AppTheme.primaryAccentColor(context),
                                      surface: AppColors.surface(context),
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              setState(() => _scheduledTime = picked);
                            }
                          },
                          child: SizedBox(
                            height: AppDimensions.settingRowHeight,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.alarm_rounded,
                                  size: AppDimensions.iconSm,
                                  color: AppTheme.textSecondaryColor(context),
                                ),
                                const HGapSm(),
                                Expanded(
                                  child: Text(
                                    'Schedule Reminder',
                                    style: AppTextStyles.label.copyWith(
                                      color: AppTheme.textPrimaryColor(context),
                                    ),
                                  ),
                                ),
                                Text(
                                  _scheduledTime != null
                                      ? _formatTimeForDisplay(_scheduledTime!)
                                      : 'Not set',
                                  style: AppTextStyles.label.copyWith(
                                    color: AppTheme.headingTextColor(context),
                                  ),
                                ),
                                if (_scheduledTime != null) ...[
                                  const HGapXs(),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _scheduledTime = null),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                      color: AppTheme.textMutedColor(context),
                                    ),
                                  ),
                                ] else ...[
                                  const HGapXs(),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 16,
                                    color: AppTheme.textMutedColor(context),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const VGapXl(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetTransactionsScreen extends StatefulWidget {
  final Budget budget;
  final BudgetService budgetService;
  final DateFormat dateFormat;

  const _BudgetTransactionsScreen({
    required this.budget,
    required this.budgetService,
    required this.dateFormat,
  });

  @override
  State<_BudgetTransactionsScreen> createState() => _BudgetTransactionsScreenState();
}

class _BudgetTransactionsScreenState extends State<_BudgetTransactionsScreen> {
  static final DateFormat _rangeDateFormat = DateFormat('dd-MMM-yyyy');
  DateTime? _filterStartDate;
  DateTime? _filterEndDate;
  String _filterType = 'all';
  String _filterValidation = 'all';
  List<Transaction> _latestFiltered = const [];

  bool get _hasActiveFilter =>
      _filterStartDate != null || _filterEndDate != null || _filterType != 'all' || _filterValidation != 'all';

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => TransactionFilterSheet(
        initialStartDate: _filterStartDate,
        initialEndDate: _filterEndDate,
        initialType: _filterType,
        initialValidation: _filterValidation,
        onApply: (start, end, type, validation) {
          setState(() {
            _filterStartDate = start;
            _filterEndDate = end;
            _filterType = type;
            _filterValidation = validation;
          });
        },
      ),
    );
  }

  void _openCategoryBreakdown() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CategoryBreakdownSheet(
        budget: widget.budget,
        transactions: _latestFiltered,
        getTagIcon: (_) => Icons.category_outlined,
        getTagColor: (_) => AppTheme.primaryColor,
        getTagName: (tag) => tag.isNotEmpty ? tag : 'Other',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FullScreenPage(
      title: '${widget.budget.name} Transactions',
      showBackButton: true,
      isScrollable: false,
      headerSpacing: 56.0,
      children: [
        Expanded(
          child: StreamBuilder<List<Transaction>>(
            stream: widget.budgetService.getTransactionsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                return Center(child: CircularProgressIndicator(color: AppTheme.primaryColor));
              }
              final items = (snapshot.data ?? const <Transaction>[])
                  .where((t) {
                    if (t.budgetId != widget.budget.id) return false;
                    if (_filterStartDate != null && t.expenseDate.isBefore(_filterStartDate!)) {
                      return false;
                    }
                    if (_filterEndDate != null && t.expenseDate.isAfter(_filterEndDate!.add(const Duration(days: 1)))) {
                      return false;
                    }
                    final isGain = t.amount < 0;
                    if (_filterType == 'debit' && isGain) return false;
                    if (_filterType == 'credit' && !isGain) return false;
                    if (_filterValidation == 'validated' && !t.isValidated) return false;
                    if (_filterValidation == 'pending' && t.isValidated) return false;
                    return true;
                  })
                  .toList()
                ..sort((a, b) => b.expenseDate.compareTo(a.expenseDate));

              _latestFiltered = items;

              final totalAmount = items.fold<double>(0.0, (sum, tx) => sum + tx.amount);
              final totalCategories = items
                  .map((tx) => tx.tag.isNotEmpty ? tx.tag : 'Other')
                  .toSet()
                  .length;
              final DateTime? rangeStart = _filterStartDate ??
                  (items.isNotEmpty ? items.last.expenseDate : widget.budget.startDate);
              final DateTime? rangeEnd = _filterEndDate ??
                  (items.isNotEmpty ? items.first.expenseDate : widget.budget.endDate);
              final dateRangeText = (rangeStart != null && rangeEnd != null)
                  ? '${_rangeDateFormat.format(rangeStart)} - ${_rangeDateFormat.format(rangeEnd)}'
                  : '';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const VGapMd(),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                text: 'Amount: ₹${totalAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                                children: [
                                  TextSpan(
                                    text: ' · Categories: $totalCategories',
                                    style: TextStyle(
                                      color: AppTheme.textSecondaryColor(context),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (dateRangeText.isNotEmpty)
                              Text(
                                dateRangeText,
                                style: TextStyle(
                                  color: AppTheme.textSecondaryColor(context),
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.pie_chart_outline_rounded,
                          color: AppTheme.textPrimaryColor(context),
                          size: 20,
                        ),
                        tooltip: 'Spend by Category',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: _openCategoryBreakdown,
                      ),
                      const HGapXs(),
                      IconButton(
                        icon: Icon(
                          Icons.filter_list_rounded,
                          color: _hasActiveFilter
                              ? AppTheme.primaryAccentColor(context)
                              : AppTheme.textPrimaryColor(context),
                          size: 20,
                        ),
                        tooltip: 'Filter',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: _openFilterSheet,
                      ),
                    ],
                  ),
                  const VGapXs(),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text(
                              'No transactions found for this budget.',
                              style: AppTheme.bodyMedium.copyWith(
                                color: AppTheme.textSecondaryColor(context),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.only(
                              bottom: MediaQuery.paddingOf(context).bottom + 24,
                            ),
                            itemCount: items.length,
                            separatorBuilder: (_, _) => Divider(
                              height: 1,
                              color: AppTheme.borderColor(context),
                            ),
                            itemBuilder: (context, index) {
                              final tx = items[index];
                              final isGain = tx.amount < 0;
                              final title = tx.description.isNotEmpty
                                  ? '${tx.tag} | ${tx.description}'
                                  : tx.tag;
                              return InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TransactionDetailScreen(
                                        budget: widget.budget,
                                        transaction: tx,
                                      ),
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              style: TextStyle(
                                                color: AppTheme.textPrimaryColor(context),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const VGapXs(),
                                            Text(
                                              '${widget.dateFormat.format(tx.expenseDate)} · ${tx.paymentMethod}',
                                              style: TextStyle(
                                                color: AppTheme.textSecondaryColor(context),
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const HGapSm(),
                                      Text(
                                        '${isGain ? '+' : '-'}₹${tx.amount.abs().toStringAsFixed(0)}',
                                        style: TextStyle(
                                          color: isGain ? AppTheme.successColor : AppTheme.errorColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
