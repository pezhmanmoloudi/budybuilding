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

  test('Athlete survives a database map round trip', () {
    final athlete = Athlete(
      fullName: 'Ali',
      phone: '0912',
      age: 25,
      heightCm: 180,
      weightKg: 80.5,
      createdAt: DateTime.fromMillisecondsSinceEpoch(1000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(2000),
    );
    final restored = Athlete.fromMap({...athlete.toMap(), 'id': 7});
    expect(restored.id, 7);
    expect(restored.fullName, 'Ali');
    expect(restored.weightKg, 80.5);
    expect(restored.createdAt, athlete.createdAt);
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
    final restored = Attachment.fromMap({...video.toMap(athleteId: 3), 'id': 1});
    expect(restored.isVideo, isTrue);
    expect(restored.athleteId, 3);
    expect(restored.extension, 'mp4');
  });
}
