/// Row of `audit_records` (FR-ADM-07, Section 11.6).
class AuditRecord {
  const AuditRecord({
    required this.id,
    required this.adminId,
    required this.action,
    this.affectedTable,
    this.affectedId,
    this.details,
    this.adminName,
    this.createdAt,
  });

  final String id;
  final String adminId;
  final String action;
  final String? affectedTable;
  final String? affectedId;
  final String? details;
  final String? adminName;
  final DateTime? createdAt;

  factory AuditRecord.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map) return Map<String, dynamic>.from(v as Map);
      if (v is List && v.isNotEmpty && v.first is Map) {
        return Map<String, dynamic>.from(v.first as Map);
      }
      return null;
    }
    final admin = asMap(json['profiles']);

    return AuditRecord(
      id: json['id'] as String,
      adminId: json['admin_id'] as String,
      action: (json['action'] as String?) ?? '',
      affectedTable: json['affected_table'] as String?,
      affectedId: json['affected_id'] as String?,
      details: json['details'] as String?,
      adminName: admin?['full_name'] as String?,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'] as String),
    );
  }
}
