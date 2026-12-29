/// Represents the RBAC permission matrix returned by `GET /api/rbac/matrix`.
/// Structure: `Record<"${Role}-${Action}", Record<ModuleLabel, bool>>`
/// where Action is one of `Read | Write | Approve | Delete`.
class RbacMatrixModel {
  const RbacMatrixModel({required this.entries});

  final Map<String, Map<String, bool>> entries;

  bool get isEmpty => entries.isEmpty;

  factory RbacMatrixModel.empty() => const RbacMatrixModel(entries: {});

  factory RbacMatrixModel.fromJson(dynamic payload) {
    final map = _unwrapMatrixMap(payload);
    final result = <String, Map<String, bool>>{};
    map.forEach((roleActionKey, moduleMap) {
      if (moduleMap is Map) {
        final parsedModules = <String, bool>{};
        moduleMap.forEach((moduleLabel, allowed) {
          if (allowed is bool) {
            parsedModules[moduleLabel.toString()] = allowed;
          } else if (allowed is num) {
            parsedModules[moduleLabel.toString()] = allowed != 0;
          } else if (allowed is String) {
            parsedModules[moduleLabel.toString()] =
                allowed.toLowerCase() == 'true' || allowed == '1';
          }
        });
        result[roleActionKey.toString()] = parsedModules;
      }
    });
    return RbacMatrixModel(entries: result);
  }

  static Map<String, dynamic> _unwrapMatrixMap(dynamic payload) {
    if (payload is! Map) return const {};
    final map = Map<String, dynamic>.from(payload);
    if (map['matrix'] is Map) {
      return Map<String, dynamic>.from(map['matrix'] as Map);
    }
    if (map['data'] is Map) {
      final inner = Map<String, dynamic>.from(map['data'] as Map);
      if (inner['matrix'] is Map) {
        return Map<String, dynamic>.from(inner['matrix'] as Map);
      }
      return inner;
    }
    return map;
  }

  /// Checks `"${role}-${action}" -> moduleLabel`.
  /// Returns null if the matrix does not specify a rule for that combination.
  bool? check(String role, String action, String moduleLabel) {
    final directKey = '$role-$action';
    final directMap = entries[directKey];
    if (directMap != null) {
      final match = _findModuleValue(directMap, moduleLabel);
      if (match != null) return match;
    }

    // Case-insensitive lookup fallback for role-action key
    final targetKey = directKey.toLowerCase();
    for (final entry in entries.entries) {
      if (entry.key.toLowerCase() == targetKey) {
        final match = _findModuleValue(entry.value, moduleLabel);
        if (match != null) return match;
      }
    }
    return null;
  }

  bool? _findModuleValue(Map<String, bool> moduleMap, String moduleLabel) {
    if (moduleMap.containsKey(moduleLabel)) {
      return moduleMap[moduleLabel];
    }
    final target = moduleLabel.toLowerCase();
    for (final entry in moduleMap.entries) {
      if (entry.key.toLowerCase() == target) {
        return entry.value;
      }
    }
    return null;
  }

  Map<String, Map<String, bool>> toJson() => entries;
}
