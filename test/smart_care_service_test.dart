import 'package:flutter_test/flutter_test.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';

void main() {
  group('SmartCareService', () {
    final service = SmartCareService();
    final now = DateTime(2026, 5, 22, 8, 30);
    final pet = PetCareProfile(
      id: 'pet-1',
      ownerId: 'owner-1',
      name: 'Rio',
      species: 'Dog',
      breed: 'Retriever',
      gender: 'Male',
      description: 'Real user-created pet profile used by scheduler tests.',
      ageMonths: 24,
      weightKg: 20,
      traits: const ['active', 'friendly'],
      lastFedAt: now.subtract(const Duration(hours: 6)),
      lastWaterAt: now.subtract(const Duration(hours: 3)),
      lastPlayAt: now.subtract(const Duration(hours: 7)),
      lastSleepAt: now.subtract(const Duration(hours: 8)),
      nextVaccineAt: now.add(const Duration(days: 14)),
      createdAt: now.subtract(const Duration(days: 1)),
    );

    test('creates exactly two wake periods for the current day', () {
      final periods = service.calculateWakePeriods(now);

      expect(periods, hasLength(2));
      expect(periods.first.startsAt, DateTime(2026, 5, 22, 7));
      expect(periods.first.endsAt, DateTime(2026, 5, 22, 10));
      expect(periods.last.startsAt, DateTime(2026, 5, 22, 17));
      expect(periods.last.endsAt, DateTime(2026, 5, 22, 20));
      expect(periods.first.contains(now), isTrue);
    });

    test(
      'generates care plan with wake, food, water, vaccine and play reminders',
      () {
        final plan = service.buildPlan(pet, now: now);

        expect(
          plan.reminders.where((item) => item.type == CareReminderType.wake),
          hasLength(2),
        );
        expect(
          plan.reminders.any((item) => item.type == CareReminderType.food),
          isTrue,
        );
        expect(
          plan.reminders.any((item) => item.type == CareReminderType.water),
          isTrue,
        );
        expect(
          plan.reminders.any((item) => item.type == CareReminderType.vaccine),
          isTrue,
        );
        expect(
          plan.reminders.any((item) => item.type == CareReminderType.play),
          isTrue,
        );
        expect(plan.analytics.dailyActivityScore, inInclusiveRange(0, 100));
        expect(plan.insights, isNotEmpty);
      },
    );

    test('search filters by query and species', () {
      final profiles = [pet];

      final result = service.searchProfiles(
        profiles,
        query: 'retriever',
        species: 'Dog',
      );

      expect(result, hasLength(1));
      expect(result.first.name, 'Rio');
      expect(
        service.searchProfiles(profiles, query: 'retriever', species: 'Cat'),
        isEmpty,
      );
    });
  });
}
