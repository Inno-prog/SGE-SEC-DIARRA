import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/permissions.dart';
import '../../providers/providers.dart';
import '../../models/models.dart';

class LeavesScreen extends ConsumerStatefulWidget {
  const LeavesScreen({super.key});

  @override
  ConsumerState<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends ConsumerState<LeavesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider)!;
    final canManageLeaves = Permissions.canManageLeaves(user);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => ref.read(drawerKeyProvider).currentState?.openDrawer(),
        ),
        title: const Text('Congés'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'En attente'),
            Tab(text: 'Approuvés'),
            Tab(text: 'Refusés'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showLeaveForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Demande de congé'),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _LeaveList(statut: AppConstants.leavePending, canManageLeaves: canManageLeaves),
          _LeaveList(statut: AppConstants.leaveApproved, canManageLeaves: canManageLeaves),
          _LeaveList(statut: AppConstants.leaveRejected, canManageLeaves: canManageLeaves),
        ],
      ),
    );
  }

  void _showLeaveForm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: const _LeaveForm(),
        ),
      ),
    );
  }
}

class _LeaveList extends ConsumerWidget {
  final String statut;
  final bool canManageLeaves;
  const _LeaveList({required this.statut, required this.canManageLeaves});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider)!;
    final leaves = ref.watch(
      leavesProvider(
        LeaveParams(employeeId: canManageLeaves ? null : user.employeeId, status: statut),
      ),
    );

    return leaves.when(
      data: (list) => list.isEmpty
          ? const EmptyState(
              message: 'Aucune demande',
              icon: Icons.beach_access_outlined,
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (_, i) => _LeaveTile(leave: list[i], canManageLeaves: canManageLeaves),
            ),
      loading: () => const LoadingWidget(),
      error: (e, _) => Center(child: Text('$e')),
    );
  }
}

class _LeaveTile extends ConsumerWidget {
  final LeaveModel leave;
  final bool canManageLeaves;
  const _LeaveTile({required this.leave, required this.canManageLeaves});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EmployeeAvatar(
                  photoUrl: leave.employeePhoto,
                  name: leave.employeeNom,
                  radius: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        leave.employeeNom,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        leave.type,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(status: leave.statut),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${DateFormat('dd/MM/yyyy').format(leave.dateDebut)} → ${DateFormat('dd/MM/yyyy').format(leave.dateFin)}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${leave.nombreJours}j',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (leave.motif.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                leave.motif,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            if (canManageLeaves && leave.statut == AppConstants.leavePending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _updateStatus(
                        context,
                        ref,
                        AppConstants.leaveRejected,
                      ),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Refuser'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(
                        context,
                        ref,
                        AppConstants.leaveApproved,
                      ),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Approuver'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    String statut,
  ) async {
    final user = ref.read(currentUserProvider)!;
    String? commentaire;
    if (statut == AppConstants.leaveRejected) {
      commentaire = await showDialog<String>(
        context: context,
        builder: (_) => _CommentDialog(title: 'Motif du refus'),
      );
      if (commentaire == null) return;
    }
    // Map frontend status to backend API value
    final backendStatus = _mapLeaveStatusToBackend(statut);
    try {
      await ref
          .read(leaveApiServiceProvider)
          .updateLeaveStatus(leave.id, backendStatus, user.id, commentaire);
      if (context.mounted) {
        // Invalider les providers pour rafraîchir les onglets
        final currentUser = ref.read(currentUserProvider)!;
        final canManageLeavesCurrent = Permissions.canManageLeaves(currentUser);
        ref.invalidate(leavesProvider(LeaveParams(
            employeeId: canManageLeavesCurrent ? null : currentUser.employeeId,
            status: AppConstants.leavePending)));
        ref.invalidate(leavesProvider(LeaveParams(
            employeeId: canManageLeavesCurrent ? null : currentUser.employeeId,
            status: AppConstants.leaveApproved)));
        ref.invalidate(leavesProvider(LeaveParams(
            employeeId: canManageLeavesCurrent ? null : currentUser.employeeId,
            status: AppConstants.leaveRejected)));
        ref.invalidate(pendingLeavesProvider);
        showSnack(
          context,
          statut == AppConstants.leaveApproved
              ? 'Congé approuvé'
              : 'Congé refusé',
        );
      }
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Erreur: $e', isError: true);
      }
    }
  }
}

class _CommentDialog extends StatefulWidget {
  final String title;
  const _CommentDialog({required this.title});

  @override
  State<_CommentDialog> createState() => _CommentDialogState();
}

class _CommentDialogState extends State<_CommentDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        decoration: const InputDecoration(hintText: 'Commentaire...'),
        maxLines: 3,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: const Text('Confirmer'),
        ),
      ],
    );
  }
}

// Mapping from frontend display values to backend API values
String _mapLeaveTypeToBackend(String frontendType) {
  switch (frontendType) {
    case 'Congé annuel':
      return 'annuel';
    case 'Congé maladie':
      return 'maladie';
    case 'Congé maternité':
      return 'maternite';
    case 'Congé exceptionnel':
      return 'exceptionnel';
    case 'Congé paternité':
      return 'paternite';
    case 'Congé sans solde':
      return 'sans_solde';
    default:
      return frontendType.toLowerCase();
  }
}

String _mapLeaveStatusToBackend(String frontendStatus) {
  switch (frontendStatus) {
    case 'approuvé':
      return 'approuve';
    case 'refusé':
      return 'rejete';
    case 'en_attente':
      return 'en_attente';
    case 'annulé':
      return 'annule';
    default:
      return frontendStatus;
  }
}

class _LeaveForm extends ConsumerStatefulWidget {
  const _LeaveForm();

  @override
  ConsumerState<_LeaveForm> createState() => _LeaveFormState();
}

class _LeaveFormState extends ConsumerState<_LeaveForm> {
  final _formKey = GlobalKey<FormState>();
  final _motifCtrl = TextEditingController();
  String? _employeeId;
  String? _employeeNom;
  String? _employeePhoto;
  String _type = AppConstants.leaveAnnual;
  DateTime _dateDebut = DateTime.now();
  DateTime _dateFin = DateTime.now().add(const Duration(days: 1));
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider)!;
    _employeeId = user.employeeId;
    _employeeNom = user.fullName;
    _employeePhoto = user.photoUrl;

    // Fallback: if employeeId is not set, try to find from employees list
    if (_employeeId == null) {
      _resolveEmployeeId();
    }
  }

  Future<void> _resolveEmployeeId() async {
    final user = ref.read(currentUserProvider)!;
    final all = await ref.read(allEmployeesProvider.future);
    if (!mounted) return;
    try {
      final emp = all.firstWhere(
        (e) => e.email == user.email || e.fullName == user.fullName,
      );
      setState(() {
        _employeeId = emp.id;
        _employeeNom = emp.fullName;
        _employeePhoto = emp.photoUrl;
      });
    } catch (_) {
      // No match found, keep original values
    }
  }

  @override
  void dispose() {
    _motifCtrl.dispose();
    super.dispose();
  }

  int get _nombreJours => _dateFin.difference(_dateDebut).inDays + 1;

  Future<void> _pickDate(bool isDebut) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isDebut ? _dateDebut : _dateFin,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      builder: (_, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null)
      setState(() => isDebut ? _dateDebut = picked : _dateFin = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_employeeId == null) {
      if (mounted) showSnack(context, 'Employé non identifié. Contactez l\'administrateur.', isError: true);
      return;
    }
    setState(() => _loading = true);
    try {
      final leaveService = ref.read(leaveApiServiceProvider);
      // Map frontend leave type to backend API value
      final backendType = _mapLeaveTypeToBackend(_type);
      await leaveService.createLeave(
        LeaveModel(
          id: '',
          employeeId: _employeeId!,
          employeeNom: _employeeNom!,
          employeePhoto: _employeePhoto,
          type: backendType,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          nombreJours: _nombreJours,
          motif: _motifCtrl.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
      if (mounted) {
        // Invalidation AVANT Navigator.pop
        // Invalider avec les mêmes paramètres que dans _LeaveList
        final user = ref.read(currentUserProvider)!;
        final isRH = user.role == AppConstants.roleAdmin ||
            user.role == AppConstants.roleRH ||
            user.role == AppConstants.roleDirector;
        ref.invalidate(leavesProvider(LeaveParams(employeeId: isRH ? null : user.employeeId, status: AppConstants.leavePending)));
        ref.invalidate(pendingLeavesProvider);
        Navigator.pop(context);
        showSnack(context, 'Demande de congé soumise');
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Erreur: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider)!;
    final canManageLeaves = Permissions.canManageLeaves(user);
    final employees = ref.watch(allEmployeesProvider);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Demande de congé',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              if (canManageLeaves)
                employees.when(
                  data: (list) => AppDropdown<String>(
                    label: 'Employé *',
                    value: _employeeId,
                    items: list
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.fullName),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      final emp = list.firstWhere((e) => e.id == v);
                      setState(() {
                        _employeeId = v;
                        _employeeNom = emp.fullName;
                        _employeePhoto = emp.photoUrl;
                      });
                    },
                    validator: (v) => v == null ? 'Requis' : null,
                  ),
                  loading: () => const SizedBox(),
                  error: (e, _) => Center(
                    child: Text(
                      "Erreur: $e",
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ),
              if (canManageLeaves) const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Type de congé',
                value: _type,
                items:
                    [
                          AppConstants.leaveAnnual,
                          AppConstants.leaveSick,
                          AppConstants.leaveMaternity,
                          AppConstants.leaveExceptional,
                          'Congé paternité',
                          'Congé sans solde',
                        ]
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Date de début',
                      controller: TextEditingController(
                        text: DateFormat('dd/MM/yyyy').format(_dateDebut),
                      ),
                      readOnly: true,
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Date de fin',
                      controller: TextEditingController(
                        text: DateFormat('dd/MM/yyyy').format(_dateFin),
                      ),
                      readOnly: true,
                      onTap: () => _pickDate(false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Durée: $_nombreJours jour(s)',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Motif',
                controller: _motifCtrl,
                maxLines: 3,
                validator: (v) => v!.isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loading ? null : _save,
                child: const Text('Soumettre la demande'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
