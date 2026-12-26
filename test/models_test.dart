import 'package:budybuling/data/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BMI', () {
    test('180 cm and 80 kg gives 24.7', () {
      expect(calculateBmi(180, 80)!.toStringAsFixed(1), '24.7');
    });

    test('is null when height or weight is missing or zero', () {
      expect(calculateBmi(null, 80), isNull);
      expect(calculateBmi(180, null), isNull);
      expect(calculateBmi(0, 80), isNull);
    });

    test('categories follow WHO thresholds', () {
      expect(BmiCategory.of(17), BmiCategory.underweight);
      expect(BmiCategory.of(22), BmiCategory.normal);
      expect(BmiCategory.of(27), BmiCategory.overweight);
      expect(BmiCategory.of(31), BmiCategory.obese);
    });
  });

  test('Athlete survives a database map round trip and keeps full_name in sync', () {
    final athlete = Athlete(
      firstName: 'Ali',
      lastName: 'Rezaei',
      phone: '0912',
      email: 'ali@example.com',
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(2000),
    );
    final map = athlete.toMap();
    expect(map['full_name'], 'Ali Rezaei');
    final restored = Athlete.fromMap({...map, 'id': 7, 'latest_weight_kg': 80.5});
    expect(restored.id, 7);
    expect(restored.fullName, 'Ali Rezaei');
    expect(restored.latestWeightKg, 80.5);
    expect(restored.email, 'ali@example.com');
    expect(restored.createdAt, athlete.createdAt);
  });

  test('fullName has no trailing space without a last name', () {
    final athlete = Athlete(firstName: 'Ali', createdAt: DateTime(2026), updatedAt: DateTime(2026));
    expect(athlete.fullName, 'Ali');
  });

  test('Measurement survives a database map round trip and computes BMI', () {
    final measurement = Measurement(
      athleteId: 3,
      title: 'Cycle 2 start',
      recordedAt: DateTime(2026, 12, 1),
      values: const {
        MeasureField.weight: 80,
        MeasureField.height: 180,
        MeasureField.arm: 38.5,
        MeasureField.tuition: 2500000,
      },
      notes: 'Cycle 2',
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(2000),
    );
    final map = measurement.toMap();
    expect(map['chest_cm'], isNull);
    expect(map['tuition'], 2500000);
    final restored = Measurement.fromMap({...map, 'id': 4});
    expect(restored.id, 4);
    expect(restored.athleteId, 3);
    expect(restored.title, 'Cycle 2 start');
    expect(restored.recordedAt, DateTime(2026, 12, 1));
    expect(restored.values, {
      MeasureField.weight: 80,
      MeasureField.height: 180,
      MeasureField.arm: 38.5,
      MeasureField.tuition: 2500000,
    });
    expect(restored.notes, 'Cycle 2');
    expect(restored.bmi!.toStringAsFixed(1), '24.7');
  });

  test('Measurement without tuition stores null and reads none back', () {
    final measurement = Measurement(
      athleteId: 3,
      title: 'No fee',
      recordedAt: DateTime(2026, 12, 1),
      values: const {MeasureField.bodyFat: 15},
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );
    final map = measurement.toMap();
    expect(map.containsKey('tuition'), isTrue);
    expect(map['tuition'], isNull);
    expect(Measurement.fromMap({...map, 'id': 1})[MeasureField.tuition], isNull);
  });

  test('Attachment stores media type and extension', () {
    final video = Attachment(
      category: AttachmentCategory.media,
      isVideo: true,
      relPath: 'attachments/1.mp4',
      originalName: 'Clip.MP4',
      sizeBytes: 10,
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    final restored = Attachment.fromMap({...video.toMap(athleteId: 3, measurementId: 9), 'id': 1});
    expect(restored.isVideo, isTrue);
    expect(restored.athleteId, 3);
    expect(restored.measurementId, 9);
    expect(restored.extension, 'mp4');
  });
}
