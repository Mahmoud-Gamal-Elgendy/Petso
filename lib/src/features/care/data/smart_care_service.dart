import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

enum CareReminderType { food, water, vaccine, play, sleep, wake, vet }

class WakePeriod {
  final DateTime startsAt;
  final DateTime endsAt;
  final String label;

  const WakePeriod({
    required this.startsAt,
    required this.endsAt,
    required this.label,
  });

  bool contains(DateTime time) =>
      !time.isBefore(startsAt) && time.isBefore(endsAt);
}

class PetCareProfile {
  final String id;
  final String ownerId;
  final String name;
  final String species;
  final String breed;
  final String gender;
  final String description;
  final int ageMonths;
  final double weightKg;
  final List<String> traits;
  final DateTime lastFedAt;
  final DateTime lastWaterAt;
  final DateTime lastPlayAt;
  final DateTime lastSleepAt;
  final DateTime nextVaccineAt;
  final DateTime createdAt;
  final String adoptionStatus;
  final String? imageUrl;
  final String? videoUrl;
  final String? pendingApplicantId;

  const PetCareProfile({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.species,
    required this.breed,
    required this.gender,
    required this.description,
    required this.ageMonths,
    required this.weightKg,
    required this.traits,
    required this.lastFedAt,
    required this.lastWaterAt,
    required this.lastPlayAt,
    required this.lastSleepAt,
    required this.nextVaccineAt,
    required this.createdAt,
    this.adoptionStatus = 'available',
    this.imageUrl,
    this.videoUrl,
    this.pendingApplicantId,
  });

  factory PetCareProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final json = doc.data() ?? {};
    final createdAt = _dateFromJson(json['createdAt']);
    return PetCareProfile(
      id: doc.id,
      ownerId: (json['ownerId'] as String?)?.trim() ?? '',
      name: (json['name'] as String?)?.trim() ?? '',
      species: (json['species'] as String?)?.trim() ?? '',
      breed: (json['breed'] as String?)?.trim() ?? '',
      gender: (json['gender'] as String?)?.trim() ?? 'Unknown',
      description: (json['description'] as String?)?.trim() ?? '',
      ageMonths: (json['ageMonths'] as num?)?.toInt() ?? 0,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
      traits: List<String>.from(json['traits'] as List? ?? const []),
      lastFedAt: _dateFromJson(json['lastFedAt'], fallback: createdAt),
      lastWaterAt: _dateFromJson(json['lastWaterAt'], fallback: createdAt),
      lastPlayAt: _dateFromJson(json['lastPlayAt'], fallback: createdAt),
      lastSleepAt: _dateFromJson(json['lastSleepAt'], fallback: createdAt),
      nextVaccineAt: _dateFromJson(
        json['nextVaccineAt'],
        fallback: createdAt.add(const Duration(days: 30)),
      ),
      createdAt: createdAt,
      adoptionStatus:
          (json['adoptionStatus'] as String?)?.trim() ?? 'available',
      imageUrl: json['imageUrl'] as String?,
      videoUrl: json['videoUrl'] as String?,
      pendingApplicantId: json['pendingApplicantId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'ownerId': ownerId,
    'name': name,
    'species': species,
    'breed': breed,
    'gender': gender,
    'description': description,
    'ageMonths': ageMonths,
    'weightKg': weightKg,
    'traits': traits,
    'lastFedAt': Timestamp.fromDate(lastFedAt),
    'lastWaterAt': Timestamp.fromDate(lastWaterAt),
    'lastPlayAt': Timestamp.fromDate(lastPlayAt),
    'lastSleepAt': Timestamp.fromDate(lastSleepAt),
    'nextVaccineAt': Timestamp.fromDate(nextVaccineAt),
    'createdAt': Timestamp.fromDate(createdAt),
    'adoptionStatus': adoptionStatus,
    'imageUrl': imageUrl,
    'videoUrl': videoUrl,
    'pendingApplicantId': pendingApplicantId,
  };

  static DateTime _dateFromJson(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? fallback ?? DateTime.now();
    }
    return fallback ?? DateTime.now();
  }
}

class ActivityRecord {
  final String petId;
  final String label;
  final CareReminderType type;
  final DateTime time;
  final int intensity;

  const ActivityRecord({
    required this.petId,
    required this.label,
    required this.type,
    required this.time,
    required this.intensity,
  });

  factory ActivityRecord.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final json = doc.data() ?? {};
    return ActivityRecord(
      petId: json['petId'] as String? ?? '',
      label: json['label'] as String? ?? '',
      type: _typeFromString(json['type'] as String?),
      time: _dateFromJson(json['time']),
      intensity: (json['intensity'] as num?)?.toInt().clamp(0, 100) ?? 0,
    );
  }
}

class CareReminder {
  final String id;
  final String petId;
  final String petName;
  final CareReminderType type;
  final String title;
  final String detail;
  final DateTime dueAt;
  final bool urgent;
  final bool completed;

  const CareReminder({
    required this.id,
    required this.petId,
    required this.petName,
    required this.type,
    required this.title,
    required this.detail,
    required this.dueAt,
    this.urgent = false,
    this.completed = false,
  });

  factory CareReminder.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    required DateTime now,
  }) {
    final json = doc.data() ?? {};
    final dueAt = _dateFromJson(json['dueAt']);
    return CareReminder(
      id: doc.id,
      petId: json['petId'] as String? ?? '',
      petName: json['petName'] as String? ?? '',
      type: _typeFromString(json['type'] as String?),
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      dueAt: dueAt,
      urgent: !dueAt.isAfter(now) && json['completed'] != true,
      completed: json['completed'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'petId': petId,
    'petName': petName,
    'type': type.name,
    'title': title,
    'detail': detail,
    'dueAt': Timestamp.fromDate(dueAt),
    'completed': completed,
  };
}

class CareInsight {
  final String title;
  final String detail;
  final int confidence;

  const CareInsight({
    required this.title,
    required this.detail,
    required this.confidence,
  });
}

class CareAnalytics {
  final int dailyActivityScore;
  final int weeklyConsistencyScore;
  final int completedReminders;
  final int openReminders;
  final Map<String, int> weeklyActivity;

  const CareAnalytics({
    required this.dailyActivityScore,
    required this.weeklyConsistencyScore,
    required this.completedReminders,
    required this.openReminders,
    required this.weeklyActivity,
  });
}

class CarePlan {
  final PetCareProfile pet;
  final String mood;
  final String status;
  final List<WakePeriod> wakePeriods;
  final List<CareReminder> reminders;
  final List<CareInsight> insights;
  final CareAnalytics analytics;

  const CarePlan({
    required this.pet,
    required this.mood,
    required this.status,
    required this.wakePeriods,
    required this.reminders,
    required this.insights,
    required this.analytics,
  });
}

class SmartCareService {
  List<PetCareProfile> searchProfiles(
    List<PetCareProfile> profiles, {
    required String query,
    required String species,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return profiles.where((pet) {
      final matchesSpecies = species == 'All' || pet.species == species;
      final text =
          '${pet.name} ${pet.species} ${pet.breed} ${pet.traits.join(' ')}'
              .toLowerCase();
      return matchesSpecies &&
          (normalizedQuery.isEmpty || text.contains(normalizedQuery));
    }).toList();
  }

  CarePlan buildPlan(
    PetCareProfile pet, {
    required DateTime now,
    List<CareReminder> storedReminders = const [],
    List<ActivityRecord> activities = const [],
  }) {
    final wakePeriods = calculateWakePeriods(now);
    final reminders =
        storedReminders.isEmpty
              ? generateSchedule(pet, now: now)
              : storedReminders.where((item) => !item.completed).toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final activityScore = _activityScore(pet, now, activities);
    final overdueCount = reminders.where((reminder) => reminder.urgent).length;
    final consistency = max(
      0,
      min(100, 92 - overdueCount * 14 + activityScore ~/ 8),
    );

    return CarePlan(
      pet: pet,
      mood: _suggestMood(pet, now, activityScore, overdueCount),
      status: _suggestStatus(overdueCount, wakePeriods, now),
      wakePeriods: wakePeriods,
      reminders: reminders,
      insights: _buildInsights(pet, now, activityScore, overdueCount),
      analytics: CareAnalytics(
        dailyActivityScore: activityScore,
        weeklyConsistencyScore: consistency,
        completedReminders: max(0, 8 - overdueCount),
        openReminders: reminders.length,
        weeklyActivity: _weeklyActivity(activityScore),
      ),
    );
  }

  List<CareReminder> generateSchedule(
    PetCareProfile pet, {
    required DateTime now,
  }) {
    return _buildReminders(pet, now, calculateWakePeriods(now));
  }

  List<WakePeriod> calculateWakePeriods(DateTime now) {
    final day = DateTime(now.year, now.month, now.day);
    return [
      WakePeriod(
        label: 'Morning wake-up',
        startsAt: day.add(const Duration(hours: 7)),
        endsAt: day.add(const Duration(hours: 10)),
      ),
      WakePeriod(
        label: 'Evening wake-up',
        startsAt: day.add(const Duration(hours: 17)),
        endsAt: day.add(const Duration(hours: 20)),
      ),
    ];
  }

  List<CareReminder> _buildReminders(
    PetCareProfile pet,
    DateTime now,
    List<WakePeriod> wakePeriods,
  ) {
    final reminders = <CareReminder>[
      _reminder(
        pet,
        CareReminderType.food,
        'Food',
        'Balanced meal based on ${pet.weightKg.toStringAsFixed(1)} kg weight',
        pet.lastFedAt.add(Duration(hours: pet.species == 'Cat' ? 6 : 8)),
        now,
      ),
      _reminder(
        pet,
        CareReminderType.water,
        'Water',
        'Refresh the bowl and log hydration',
        pet.lastWaterAt.add(const Duration(hours: 4)),
        now,
      ),
      _reminder(
        pet,
        CareReminderType.play,
        'Play time',
        pet.species == 'Dog'
            ? 'Walk and scent games'
            : 'Chase toy and climbing play',
        pet.lastPlayAt.add(Duration(hours: pet.species == 'Dog' ? 6 : 8)),
        now,
      ),
      _reminder(
        pet,
        CareReminderType.sleep,
        'Sleep wind-down',
        'Keep the room calm and lights low',
        pet.lastSleepAt.add(const Duration(hours: 12)),
        now,
      ),
      _reminder(
        pet,
        CareReminderType.vaccine,
        'Vaccine',
        'Prepare health record and vet visit',
        pet.nextVaccineAt,
        now,
      ),
    ];

    for (final period in wakePeriods) {
      reminders.add(
        CareReminder(
          id: '${pet.id}-${period.label}',
          petId: pet.id,
          petName: pet.name,
          type: CareReminderType.wake,
          title: period.label,
          detail: 'Wake, bathroom check, food/water scan, and mood log',
          dueAt: period.startsAt,
          urgent: now.isAfter(period.startsAt) && now.isBefore(period.endsAt),
        ),
      );
    }

    reminders.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return reminders;
  }

  CareReminder _reminder(
    PetCareProfile pet,
    CareReminderType type,
    String title,
    String detail,
    DateTime dueAt,
    DateTime now,
  ) {
    return CareReminder(
      id: '${pet.id}-${type.name}',
      petId: pet.id,
      petName: pet.name,
      type: type,
      title: title,
      detail: detail,
      dueAt: dueAt,
      urgent: !dueAt.isAfter(now),
    );
  }

  int _activityScore(
    PetCareProfile pet,
    DateTime now,
    List<ActivityRecord> activities,
  ) {
    final recentActivities = activities
        .where(
          (activity) =>
              activity.petId == pet.id &&
              now.difference(activity.time).inHours <= 24,
        )
        .fold<int>(0, (total, activity) => total + activity.intensity);
    final playFreshness = max(
      0,
      45 - now.difference(pet.lastPlayAt).inHours * 5,
    );
    final foodFreshness = max(
      0,
      25 - now.difference(pet.lastFedAt).inHours * 3,
    );
    final sleepFreshness = max(
      0,
      30 - now.difference(pet.lastSleepAt).inHours * 2,
    );
    return min(
      100,
      recentActivities + playFreshness + foodFreshness + sleepFreshness,
    );
  }

  String _suggestMood(
    PetCareProfile pet,
    DateTime now,
    int activityScore,
    int overdueCount,
  ) {
    if (overdueCount >= 3) return 'Needs attention';
    if (now.difference(pet.lastPlayAt).inHours > 8) return 'Restless';
    if (activityScore >= 75) return 'Happy and engaged';
    if (activityScore >= 50) return 'Calm';
    return 'Low energy';
  }

  String _suggestStatus(
    int overdueCount,
    List<WakePeriod> wakePeriods,
    DateTime now,
  ) {
    if (overdueCount >= 3) return 'Care actions overdue';
    if (wakePeriods.any((period) => period.contains(now))) {
      return 'Inside active wake period';
    }
    return 'Stable schedule';
  }

  List<CareInsight> _buildInsights(
    PetCareProfile pet,
    DateTime now,
    int activityScore,
    int overdueCount,
  ) {
    return [
      CareInsight(
        title: 'Mood suggestion',
        detail: _suggestMood(pet, now, activityScore, overdueCount),
        confidence: overdueCount > 0 ? 88 : 76,
      ),
      CareInsight(
        title: 'Feeding recommendation',
        detail: pet.species == 'Dog'
            ? 'Split meals into morning and evening portions.'
            : 'Use small frequent meals and keep dry food fresh.',
        confidence: 82,
      ),
      CareInsight(
        title: 'Sleep recommendation',
        detail: 'Protect a quiet sleep block after the evening wake period.',
        confidence: 79,
      ),
    ];
  }

  Map<String, int> _weeklyActivity(int score) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return {
      for (var i = 0; i < days.length; i++)
        days[i]: max(18, min(100, score + (i - 3) * 6)),
    };
  }
}

CareReminderType _typeFromString(String? value) {
  return CareReminderType.values.firstWhere(
    (type) => type.name == value,
    orElse: () => CareReminderType.vet,
  );
}

DateTime _dateFromJson(dynamic value, {DateTime? fallback}) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) {
    return DateTime.tryParse(value) ?? fallback ?? DateTime.now();
  }
  return fallback ?? DateTime.now();
}
