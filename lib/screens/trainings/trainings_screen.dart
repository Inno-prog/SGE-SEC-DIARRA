import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/utils/permissions.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';

class TrainingsScreen extends ConsumerStatefulWidget {
  const TrainingsScreen({super.key});

  @override
  ConsumerState<TrainingsScreen> createState() => _TrainingsScreenState();
}

class _TrainingsScreenState extends ConsumerState<TrainingsScreen> {
  String _search = '';
  String? _selectedEmployeeId;
  String? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider)!;
    final canCreateTrainings = Permissions.canCreateTrainings(user);
    final canManageAllTrainings = Permissions.canManageAllTrainings(user);
    final trainings = ref.watch(trainingsProvider(null)); // null = all trainings

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(drawerKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('Formations'),
        actions: [NotificationBell()],
      ),
      body: trainings.when(
        data: (list) {
          var filtered = list;
          if (_search.isNotEmpty) {
            final q = _search.toLowerCase();
            filtered = filtered
                .where((t) =>
                    t.intitule.toLowerCase().contains(q) ||
                    t.employeeNom.toLowerCase().contains(q) ||
                    t.organisme.toLowerCase().contains(q))
                .toList();
          }
          if (_selectedEmployeeId != null) {
            filtered = filtered.where((t) => t.employeeId == _selectedEmployeeId).toList();
          }
          if (_selectedStatus != null) {
            filtered = filtered.where((t) => t.statut == _selectedStatus).toList();
          }

          return _TrainingsPageContent(
            trainings: filtered,
            canCreateTrainings: canCreateTrainings,
            canManageAllTrainings: canManageAllTrainings,
            onAdd: canCreateTrainings ? () => _showTrainingForm(context, ref) : null,
            search: _search,
            onSearch: (v) => setState(() => _search = v),
            onFilterEmployee: (v) => setState(() => _selectedEmployeeId = v),
            onFilterStatus: (v) => setState(() => _selectedStatus = v),
            selectedEmployeeId: _selectedEmployeeId,
            selectedStatus: _selectedStatus,
          );
        },
        loading: () => const LoadingWidget(),
        error: (e, _) => Center(child: Text('Erreur: $e')),
      ),
    );
  }

  void _showTrainingForm(BuildContext context, WidgetRef ref, {TrainingModel? training}) {
    final isEditing = training != null;
    final titleCtrl = TextEditingController(text: training?.intitule ?? '');
    final organismeCtrl = TextEditingController(text: training?.organisme ?? '');
    final notesCtrl = TextEditingController(text: training?.notes ?? '');
    final durationCtrl = TextEditingController(text: training?.dureeJours.toString() ?? '1');
    DateTime selectedDate = training?.date ?? DateTime.now();
    String? selectedEmployeeId = training?.employeeId;
    String? selectedEmployeeNom = training?.employeeNom;
    List<String> selectedEmployeeIds = training?.employeeIds ?? [];
    List<String> selectedEmployeeNoms = training?.employeeNoms ?? [];
    bool isMultiEmployee = (training?.employeeIds != null && training!.employeeIds!.length > 1) ||
        (training?.employeeNoms != null && training!.employeeNoms!.length > 1);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(dialogContext).viewInsets.bottom,
                  left: 20,
                  right: 20,
                  top: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Text(
                    isEditing ? 'Modifier la formation' : 'Programmer une formation',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Intitulé de la formation *',
                    controller: titleCtrl,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Organisme / Lieu *',
                    controller: organismeCtrl,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Date de début *',
                          controller: TextEditingController(
                            text: DateFormat('dd/MM/yyyy').format(selectedDate),
                          ),
                          readOnly: true,
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null && ctx.mounted) {
                              setDialogState(() => selectedDate = picked);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Durée (jours) *',
                          controller: durationCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Employee selection - single or multiple
                  Row(
                    children: [
                      Checkbox(
                        value: isMultiEmployee,
                        onChanged: (v) => setDialogState(() => isMultiEmployee = v!),
                      ),
                      const Text('Assigner à plusieurs employés'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (isMultiEmployee) ...[
                    // Multiple employee selection
                    _MultiEmployeeSelector(
                      selectedEmployeeIds: selectedEmployeeIds,
                      selectedEmployeeNoms: selectedEmployeeNoms,
                      onChanged: (ids, noms) {
                        setDialogState(() {
                          selectedEmployeeIds = ids;
                          selectedEmployeeNoms = noms;
                        });
                      },
                    ),
                  ] else ...[
                    // Single employee selection
                    _SingleEmployeeSelector(
                      selectedEmployeeId: selectedEmployeeId,
                      selectedEmployeeNom: selectedEmployeeNom,
                      onChanged: (id, nom) {
                        setDialogState(() {
                          selectedEmployeeId = id;
                          selectedEmployeeNom = nom;
                        });
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  AppTextField(
                    label: 'Notes',
                    controller: notesCtrl,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Annuler'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () async {
                          final employeesToAssign = isMultiEmployee
                              ? selectedEmployeeIds
                              : (selectedEmployeeId != null ? [selectedEmployeeId!] : []);
                          final employeesNoms = isMultiEmployee
                              ? selectedEmployeeNoms
                              : (selectedEmployeeNom != null ? [selectedEmployeeNom!] : []);

                          if (titleCtrl.text.isEmpty ||
                              organismeCtrl.text.isEmpty ||
                              employeesToAssign.isEmpty) {
                            showSnack(ctx, 'Veuillez remplir tous les champs obligatoires', isError: true);
                            return;
                          }

                          try {
                            final trainingService = ref.read(trainingApiServiceProvider);

                            if (isEditing && training != null) {
                              // Update existing training
                              await trainingService.updateTraining(training.id, TrainingModel(
                                id: training.id,
                                employeeId: employeesToAssign.first,
                                employeeNom: employeesNoms.first,
                                employeeIds: employeesToAssign.cast<String>(),
                                employeeNoms: employeesNoms.cast<String>(),
                                intitule: titleCtrl.text,
                                date: selectedDate,
                                organisme: organismeCtrl.text,
                                dureeJours: int.parse(durationCtrl.text),
                                notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                                statut: training.statut,
                                createdAt: training.createdAt,
                                createdBy: training.createdBy,
                              ));
                            } else {
                              // Create new training with multiple employees
                              await trainingService.createTraining(TrainingModel(
                                id: '',
                                employeeId: employeesToAssign.first,
                                employeeNom: employeesNoms.first,
                                employeeIds: employeesToAssign.cast<String>(),
                                employeeNoms: employeesNoms.cast<String>(),
                                intitule: titleCtrl.text,
                                date: selectedDate,
                                organisme: organismeCtrl.text,
                                dureeJours: int.parse(durationCtrl.text),
                                notes: notesCtrl.text.isEmpty ? null : notesCtrl.text,
                                createdAt: DateTime.now(),
                                createdBy: ref.read(currentUserProvider)!.id,
                              ));
                            }

                            // Send notifications to all assigned employees
                            for (int i = 0; i < employeesToAssign.length; i++) {
                              await _sendTrainingNotification(
                                ref,
                                employeesToAssign[i],
                                titleCtrl.text,
                                selectedDate,
                                organismeCtrl.text,
                              );
                            }

                            if (ctx.mounted) {
                              ref.invalidate(trainingsProvider);
                              Navigator.pop(ctx);
                              showSnack(ctx, isEditing ? 'Formation modifiée' : 'Formation programmée');
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              showSnack(ctx, 'Erreur: $e', isError: true);
                            }
                          }
                        },
                        child: Text(isEditing ? 'Modifier' : 'Programmer'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Future<void> _sendTrainingNotification(
    WidgetRef ref,
    String employeeId,
    String trainingTitle,
    DateTime date,
    String organisme,
  ) async {
    try {
      // TODO: Implement notification sending via API
      // This would call a notification API to send a notification to the employee
      // For now, we'll just log it
      debugPrint('Notification sent to employee $employeeId for training: $trainingTitle');
    } catch (e) {
      debugPrint('Failed to send notification: $e');
    }
  }
}

class _SingleEmployeeSelector extends ConsumerWidget {
  final String? selectedEmployeeId;
  final String? selectedEmployeeNom;
  final void Function(String?, String?) onChanged;

  const _SingleEmployeeSelector({
    required this.selectedEmployeeId,
    required this.selectedEmployeeNom,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(allEmployeesProvider);

    return employees.when(
      data: (list) => AppDropdown<String>(
        label: 'Employé *',
        value: selectedEmployeeId,
        items: list
            .where((e) => e.statut.toLowerCase() == 'actif')
            .map((e) => DropdownMenuItem(value: e.id, child: Text(e.fullName)))
            .toList(),
        onChanged: (v) {
          final emp = list.firstWhere((e) => e.id == v);
          onChanged(v, emp.fullName);
        },
        validator: (v) => v == null ? 'Requis' : null,
      ),
      loading: () => const SizedBox(),
      error: (e, _) => Center(child: Text('Erreur: $e')),
    );
  }
}

class _MultiEmployeeSelector extends ConsumerWidget {
  final List<String> selectedEmployeeIds;
  final List<String> selectedEmployeeNoms;
  final void Function(List<String>, List<String>) onChanged;

  const _MultiEmployeeSelector({
    required this.selectedEmployeeIds,
    required this.selectedEmployeeNoms,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(allEmployeesProvider);

    return employees.when(
      data: (list) {
        final activeEmployees = list.where((e) => e.statut.toLowerCase() == 'actif').toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: selectedEmployeeNoms.asMap().entries.map((entry) {
                final index = entry.key;
                final nom = entry.value;
                return Chip(
                  label: Text(nom),
                  onDeleted: () {
                    final newIds = List<String>.from(selectedEmployeeIds)..removeAt(index);
                    final newNoms = List<String>.from(selectedEmployeeNoms)..removeAt(index);
                    onChanged(newIds, newNoms);
                  },
                  deleteIcon: const Icon(Icons.close, size: 16),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: null,
              decoration: const InputDecoration(labelText: 'Ajouter un employé'),
              isExpanded: true,
              items: activeEmployees
                  .where((e) => !selectedEmployeeIds.contains(e.id))
                  .map((e) => DropdownMenuItem(value: e.id, child: Text(e.fullName)))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  final emp = activeEmployees.firstWhere((e) => e.id == v);
                  final newIds = [...selectedEmployeeIds, v];
                  final newNoms = [...selectedEmployeeNoms, emp.fullName];
                  onChanged(newIds, newNoms);
                }
              },
            ),
          ],
        );
      },
      loading: () => const SizedBox(),
      error: (e, _) => Center(child: Text('Erreur: $e')),
    );
  }
}

class _TrainingsPageContent extends ConsumerWidget {
  final List<TrainingModel> trainings;
  final bool canCreateTrainings;
  final bool canManageAllTrainings;
  final VoidCallback? onAdd;
  final String search;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onFilterEmployee;
  final ValueChanged<String?> onFilterStatus;
  final String? selectedEmployeeId;
  final String? selectedStatus;

  const _TrainingsPageContent({
    required this.trainings,
    required this.canCreateTrainings,
    required this.canManageAllTrainings,
    this.onAdd,
    required this.search,
    required this.onSearch,
    required this.onFilterEmployee,
    required this.onFilterStatus,
    required this.selectedEmployeeId,
    required this.selectedStatus,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ProPageHeader(
              icon: Icons.school_outlined,
              title: 'Gestion des formations',
              subtitle: 'Programmer et suivre les formations des employés',
              count: trainings.length,
            ),
            const SizedBox(height: 16),
            ProListToolbar(
              searchHint: 'Rechercher formation, employé, organisme...',
              onSearch: onSearch,
              addLabel: 'Nouvelle formation',
              onAdd: onAdd ?? () {},
              onFilterDate: null,
              actions: [
                // Employee filter dropdown
                _EmployeeFilterDropdown(
                  selectedEmployeeId: selectedEmployeeId,
                  onChanged: onFilterEmployee,
                ),
                // Status filter dropdown
                _StatusFilterDropdown(
                  selectedStatus: selectedStatus,
                  onChanged: onFilterStatus,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Data Table
            ProDataTable<TrainingModel>(
              minWidth: 1000,
              columns: _buildColumns(context, ref),
              items: trainings,
            ),
          ],
        ),
      ),
    );
  }

  List<ProColumn<TrainingModel>> _buildColumns(BuildContext context, WidgetRef ref) {
    return [
      ProColumn<TrainingModel>(
        label: 'Formation',
        flex: 3,
        cell: (t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.school_outlined, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t.intitule,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  Text(
                    t.organisme,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ProColumn<TrainingModel>(
        label: 'Employé(s)',
        flex: 2,
        cell: (t) => Text(
          t.employeeNom,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
      ),
      ProColumn<TrainingModel>(
        label: 'Date',
        flex: 2,
        alignment: Alignment.center,
        cell: (t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_today, size: 16, color: AppColors.textSecondary),
            const SizedBox(width: 8),
            Text(
              '${DateFormat('dd/MM/yyyy').format(t.date)} (${t.dureeJours}j)',
            ),
          ],
        ),
      ),
      ProColumn<TrainingModel>(
        label: 'Statut',
        flex: 2,
        alignment: Alignment.center,
        cell: (t) => ProStatusChip(
          label: t.statut ?? 'programmée',
          color: _getStatusColor(t.statut ?? 'programmée'),
        ),
      ),
      ProColumn<TrainingModel>(
        label: 'Actions',
        flex: 2,
        alignment: Alignment.center,
        cell: (t) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProActionIcon(
              icon: Icons.visibility_outlined,
              color: Colors.blue.shade700,
              tooltip: 'Voir',
              onTap: () => _viewTraining(context, ref, t),
            ),
            if (canManageAllTrainings) ...[
              const SizedBox(width: 8),
              ProActionIcon(
                icon: Icons.edit_outlined,
                color: Colors.orange.shade800,
                tooltip: 'Modifier',
                onTap: () => _editTraining(context, ref, t),
              ),
              const SizedBox(width: 8),
              ProActionIcon(
                icon: Icons.delete_outline,
                color: Colors.red.shade700,
                tooltip: 'Supprimer',
                onTap: () => _deleteTraining(context, ref, t),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'programmée':
      case 'planifiée':
        return AppColors.info;
      case 'en cours':
        return AppColors.warning;
      case 'terminée':
      case 'complétée':
        return AppColors.success;
      case 'annulée':
        return AppColors.error;
      default:
        return AppColors.info;
    }
  }

  void _viewTraining(BuildContext context, WidgetRef ref, TrainingModel training) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(training.intitule, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _DetailRow(label: 'Employé', value: training.employeeNom),
                _DetailRow(label: 'Organisme/Lieu', value: training.organisme),
                _DetailRow(label: 'Date', value: DateFormat('dd/MM/yyyy').format(training.date)),
                _DetailRow(label: 'Durée', value: '${training.dureeJours} jour(s)'),
                _DetailRow(label: 'Statut', value: training.statut ?? 'programmée'),
                if (training.notes != null && training.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailRow(label: 'Notes', value: training.notes!),
                ],
                const SizedBox(height: 24),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Fermer'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _editTraining(BuildContext context, WidgetRef ref, TrainingModel training) {
    final state = context.findAncestorStateOfType<_TrainingsScreenState>();
    state?._showTrainingForm(context, ref, training: training);
  }

  Future<void> _deleteTraining(BuildContext context, WidgetRef ref, TrainingModel training) async {
    final ok = await showConfirm(
      context,
      title: 'Supprimer la formation',
      message: 'Voulez-vous vraiment supprimer "${training.intitule}" ?',
    );
    if (ok && context.mounted) {
      try {
        await ref.read(trainingApiServiceProvider).deleteTraining(training.id);
        ref.invalidate(trainingsProvider(null));
        if (context.mounted) showSnack(context, 'Formation supprimée');
      } catch (e) {
        if (context.mounted) showSnack(context, 'Erreur: $e', isError: true);
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label :',
              style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _EmployeeFilterDropdown extends ConsumerWidget {
  final String? selectedEmployeeId;
  final ValueChanged<String?> onChanged;

  const _EmployeeFilterDropdown({
    required this.selectedEmployeeId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employees = ref.watch(allEmployeesProvider);

    return employees.when(
      data: (list) => SizedBox(
        width: 200,
        child: AppDropdown<String>(
          label: 'Filtrer par employé',
          value: selectedEmployeeId,
          items: [
            const DropdownMenuItem(value: null, child: Text('Tous les employés')),
            ...list.map((e) => DropdownMenuItem(value: e.id, child: Text(e.fullName))),
          ],
          onChanged: onChanged,
        ),
      ),
      loading: () => const SizedBox(width: 200),
      error: (e, _) => const SizedBox(width: 200),
    );
  }
}

class _StatusFilterDropdown extends StatelessWidget {
  final String? selectedStatus;
  final ValueChanged<String?> onChanged;

  const _StatusFilterDropdown({
    required this.selectedStatus,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final statuses = ['programmée', 'en cours', 'terminée', 'annulée'];

    return SizedBox(
      width: 160,
      child: AppDropdown<String>(
        label: 'Statut',
        value: selectedStatus,
        items: [
          const DropdownMenuItem(value: null, child: Text('Tous les statuts')),
          ...statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))),
        ],
        onChanged: onChanged,
      ),
    );
  }
}