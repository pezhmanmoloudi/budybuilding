import 'package:path/path.dart' as p;

double? calculateBmi(double? heightCm, double? weightKg) {
  if (heightCm == null || weightKg == null || heightCm <= 0 || weightKg <= 0) return null;
  final meters = heightCm / 100;
  return weightKg / (meters * meters);
}

enum BmiCategory {
  underweight,
  normal,
  overweight,
  obese;

  static BmiCategory of(double bmi) {
    if (bmi < 18.5) return underweight;
    if (bmi < 25) return normal;
    if (bmi < 30) return overweight;
    return obese;
  }
}

class Athlete {
  const Athlete({
    this.id,
    required this.fullName,
    this.phone,
    this.age,
    this.heightCm,
    this.weightKg,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Athlete.fromMap(Map<String, Object?> map) => Athlete(
        id: map['id'] as int?,
        fullName: map['full_name'] as String,
        phone: map['phone'] as String?,
        age: map['age'] as int?,
        heightCm: (map['height_cm'] as num?)?.toDouble(),
        weightKg: (map['weight_kg'] as num?)?.toDouble(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      );

  final int? id;
  final String fullName;
  final String? phone;
  final int? age;
  final double? heightCm;
  final double? weightKg;
  final DateTime createdAt;
  final DateTime updatedAt;

  double? get bmi => calculateBmi(heightCm, weightKg);

  Map<String, Object?> toMap() => {
        'full_name': fullName,
        'phone': phone,
        'age': age,
        'height_cm': heightCm,
        'weight_kg': weightKg,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };
}

enum AttachmentCategory { media, document }

class Attachment {
  const Attachment({
    this.id,
    this.athleteId,
    required this.category,
    this.isVideo = false,
    required this.relPath,
    required this.originalName,
    required this.sizeBytes,
    this.mime,
    required this.createdAt,
  });

  factory Attachment.fromMap(Map<String, Object?> map) => Attachment(
        id: map['id'] as int?,
        athleteId: map['athlete_id'] as int?,
        category: AttachmentCategory.values.byName(map['category'] as String),
        isVideo: map['media_type'] == 'video',
        relPath: map['rel_path'] as String,
        originalName: map['original_name'] as String,
        sizeBytes: map['size_bytes'] as int? ?? 0,
        mime: map['mime'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );

  final int? id;
  final int? athleteId;
  final AttachmentCategory category;
  final bool isVideo;
  final String relPath;
  final String originalName;
  final int sizeBytes;
  final String? mime;
  final DateTime createdAt;

  bool get isMedia => category == AttachmentCategory.media;

  String get extension {
    final ext = p.extension(originalName);
    return ext.isEmpty ? '' : ext.substring(1).toLowerCase();
  }

  Map<String, Object?> toMap({required int athleteId}) => {
        'athlete_id': athleteId,
        'category': category.name,
        'media_type': isMedia ? (isVideo ? 'video' : 'image') : null,
        'rel_path': relPath,
        'original_name': originalName,
        'size_bytes': sizeBytes,
        'mime': mime,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
