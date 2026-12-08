/// Row of `platform_settings` (FR-ADM-06).
class PlatformSetting {
  const PlatformSetting({
    required this.key,
    required this.value,
    this.description,
    this.updatedAt,
  });

  final String key;
  final String value;
  final String? description;
  final DateTime? updatedAt;

  factory PlatformSetting.fromJson(Map<String, dynamic> json) {
    return PlatformSetting(
      key: json['key'] as String,
      value: (json['value'] as String?) ?? '',
      description: json['description'] as String?,
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.tryParse(json['updated_at'] as String),
    );
  }
}
