import 'package:json_annotation/json_annotation.dart';

part 'education.g.dart';

/// The eight editable fields mirror the DRF EducationSerializer; everything
/// the backend calculates can be read but is never included in a POST.
@JsonSerializable(fieldRename: FieldRename.snake)
class Education {
  const Education({
    required this.institution,
    required this.degree,
    required this.startYear,
    this.endYear,
    this.isCurrent = false,
    this.description = '',
    this.website = '',
    this.displayOrder = 0,
    this.id,
    this.createdAt,
    this.updatedAt,
    this.periodLabel,
    this.starCount = 0,
    this.isStarred = false,
    this.urls = const {},
  });

  factory Education.fromJson(Map<String, dynamic> json) =>
      _$EducationFromJson(json);
  Map<String, dynamic> toJson() => _$EducationToJson(this);

  final String institution;
  final String degree;
  final int startYear;
  final int? endYear;
  final bool isCurrent;
  final String description;
  final String website;
  final int displayOrder;
  @JsonKey(includeToJson: false)
  final String? id;
  @JsonKey(includeToJson: false)
  final DateTime? createdAt;
  @JsonKey(includeToJson: false)
  final DateTime? updatedAt;
  @JsonKey(includeToJson: false)
  final String? periodLabel;
  @JsonKey(includeToJson: false)
  final int starCount;
  @JsonKey(includeToJson: false)
  final bool isStarred;
  @JsonKey(includeToJson: false)
  final Map<String, String> urls;

  String get period =>
      periodLabel ??
      (isCurrent
          ? '$startYear–Present'
          : endYear == startYear
          ? '$startYear'
          : '$startYear–${endYear ?? "?"}');
}
