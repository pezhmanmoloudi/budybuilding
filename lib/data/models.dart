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
    required this.firstName,
    this.lastName = '',
    this.phone,
    this.email,
    required this.createdAt,
    required this.updatedAt,
    this.latestWeightKg,
  });

  factory Athlete.fromMap(Map<String, Object?> map) => Athlete(
        id: map['id'] as int?,
        firstName: map['first_name'] as String,
        lastName: map['last_name'] as String? ?? '',
        phone: map['phone'] as String?,
        email: map['email'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
        latestWeightKg: (map['latest_weight_kg'] as num?)?.toDouble(),
      );

  final int? id;
  final String firstName;
  final String lastName;
  final String? phone;
  final String? email;
  final DateTime createdAt;
  final DateTime updatedAt;
  final double? latestWeightKg;

  String get fullName => '$firstName $lastName'.trim();

  // full_name is a NOT NULL column from schema v1, so it is kept in sync.
  Map<String, Object?> toMap() => {
        'first_name': firstName,
        'last_name': lastName,
        'full_name': fullName,
        'phone': phone,
        'email': email,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };
}

enum MeasureField {
  weight('weight_kg', 20, 400),
  height('height_cm', 50, 260),
  chest('chest_cm', 30, 250),
  shoulders('shoulders_cm', 30, 250),
  waist('waist_cm', 30, 250),
  hips('hips_cm', 30, 250),
  arm('arm_cm', 10, 100),
  forearm('forearm_cm', 10, 100),
  thigh('thigh_cm', 20, 150),
  calf('calf_cm', 10, 100),
  bodyFat('body_fat_pct', 0, 100),
  tuition('tuition', 0, 1e12);

  const MeasureField(this.column, this.min, this.max);

  final String column;
  final double min;
  final double max;
}

class Measurement {
  const Measurement({
    this.id,
    required this.athleteId,
    required this.title,
    required this.recordedAt,
    this.values = const {},
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Measurement.fromMap(Map<String, Object?> map) => Measurement(
        id: map['id'] as int?,
        athleteId: map['athlete_id'] as int,
        title: map['title'] as String? ?? '',
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        values: {
          for (final field in MeasureField.values)
            if (map[field.column] != null) field: (map[field.column] as num).toDouble(),
        },
        notes: map['notes'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      );

  final int? id;
  final int athleteId;
  final String title;
  final DateTime recordedAt;
  final Map<MeasureField, double> values;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  double? operator [](MeasureField field) => values[field];

  double? get bmi => calculateBmi(values[MeasureField.height], values[MeasureField.weight]);

  Map<String, Object?> toMap() => {
        'athlete_id': athleteId,
        'title': title,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        for (final field in MeasureField.values) field.column: values[field],
        'notes': notes,
        'created_at': createdAt.millisecondsSinceEpoch,
        'updated_at': updatedAt.millisecondsSinceEpoch,
      };
}

enum AttachmentCategory { media, document }

class Attachment {
  const Attachment({
    this.id,
    this.athleteId,
    this.measurementId,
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
        measurementId: map['measurement_id'] as int?,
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
  final int? measurementId;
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

  Map<String, Object?> toMap({required int athleteId, required int measurementId}) => {
        'athlete_id': athleteId,
        'measurement_id': measurementId,
        'category': category.name,
        'media_type': isMedia ? (isVideo ? 'video' : 'image') : null,
        'rel_path': relPath,
        'original_name': originalName,
        'size_bytes': sizeBytes,
        'mime': mime,
        'created_at': createdAt.millisecondsSinceEpoch,
      };
}
