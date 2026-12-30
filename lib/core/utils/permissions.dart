import '../../core/constants/app_constants.dart';
import '../../models/user_model.dart';

/// Permission helper for role-based access control
class Permissions {
  /// Check if user can manage employees (add, edit, delete)
  static bool canManageEmployees(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH;
  }

  /// Check if user can manage schedules (add, edit, delete)
  static bool canManageSchedules(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH;
  }

  /// Check if user can manage leaves/absences (add, edit, delete, approve)
  static bool canManageLeaves(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH;
  }

  /// Check if user can create/schedule trainings
  static bool canCreateTrainings(UserModel? user) {
    if (user == null) return false;
    // Admin, Director, RH, and Chef de Service can create trainings
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH ||
        user.role == AppConstants.roleChefService;
  }

  /// Check if user can manage all trainings (edit, delete any training)
  static bool canManageAllTrainings(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH ||
        user.role == AppConstants.roleChefService;
  }

  /// Check if user can view trainings
  static bool canViewTrainings(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH ||
        user.role == AppConstants.roleChefService ||
        user.role == AppConstants.roleEmployee;
  }

  /// Check if user is chef de service
  static bool isChefService(UserModel? user) {
    return user?.role == AppConstants.roleChefService;
  }

  /// Check if user is admin or director
  static bool isAdminOrDirector(UserModel? user) {
    if (user == null) return false;
    return user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector;
  }

  /// Check if user is RH
  static bool isRH(UserModel? user) {
    return user?.role == AppConstants.roleRH;
  }

  /// Check if user can manage department-specific data (for chef de service)
  static bool canManageDepartment(UserModel? user, String? departmentId) {
    if (user == null) return false;
    if (user.role == AppConstants.roleAdmin ||
        user.role == AppConstants.roleDirector ||
        user.role == AppConstants.roleRH) {
      return true;
    }
    if (user.role == AppConstants.roleChefService) {
      // Chef de service can manage their own department
      // Would need to check if user's employee is responsible for this department
      // For now, return true for chef de service
      return true;
    }
    return false;
  }

  /// Get list of roles that can perform an action
  static List<String> getRolesForAction(String action) {
    switch (action) {
      case 'manage_employees':
        return [AppConstants.roleAdmin, AppConstants.roleDirector, AppConstants.roleRH];
      case 'manage_schedules':
        return [AppConstants.roleAdmin, AppConstants.roleDirector, AppConstants.roleRH];
      case 'manage_leaves':
        return [AppConstants.roleAdmin, AppConstants.roleDirector, AppConstants.roleRH];
      case 'create_trainings':
        return [
          AppConstants.roleAdmin,
          AppConstants.roleDirector,
          AppConstants.roleRH,
          AppConstants.roleChefService
        ];
      case 'manage_all_trainings':
        return [AppConstants.roleAdmin, AppConstants.roleDirector, AppConstants.roleRH];
      case 'view_trainings':
        return [
          AppConstants.roleAdmin,
          AppConstants.roleDirector,
          AppConstants.roleRH,
          AppConstants.roleChefService,
          AppConstants.roleEmployee
        ];
      default:
        return [];
    }
  }

  /// Check if user has a specific permission
  static bool hasPermission(UserModel? user, String permission) {
    final roles = getRolesForAction(permission);
    return user != null && roles.contains(user.role);
  }
}