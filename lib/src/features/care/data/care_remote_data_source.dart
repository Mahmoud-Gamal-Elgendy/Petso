import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';

class CareRemoteDataSource {
  final FirebaseFirestore firestore;
  final SmartCareService smartCareService;

  CareRemoteDataSource({
    required this.firestore,
    required this.smartCareService,
  });

  CollectionReference<Map<String, dynamic>> _pets(String uid) {
    return firestore.collection('users').doc(uid).collection('pets');
  }

  CollectionReference<Map<String, dynamic>> _reminders(String uid) {
    return firestore.collection('users').doc(uid).collection('reminders');
  }

  CollectionReference<Map<String, dynamic>> _activities(String uid) {
    return firestore.collection('users').doc(uid).collection('activities');
  }

  CollectionReference<Map<String, dynamic>> _adoptionPets() {
    return firestore.collection('adoption_pets');
  }

  Future<CareDataSnapshot> loadCareData(String uid) async {
    final now = DateTime.now();
    final petsSnapshot = await _pets(
      uid,
    ).orderBy('createdAt', descending: true).get();
    final remindersSnapshot = await _reminders(uid).orderBy('dueAt').get();
    final activitiesSnapshot = await _activities(uid)
        .where(
          'time',
          isGreaterThanOrEqualTo: Timestamp.fromDate(
            now.subtract(const Duration(days: 7)),
          ),
        )
        .get();
    final adoptionPetsSnapshot = await _adoptionPets()
        .where('adoptionStatus', isEqualTo: 'available')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();

    final pets = petsSnapshot.docs.map(PetCareProfile.fromFirestore).toList();
    final reminders = remindersSnapshot.docs
        .map((doc) => CareReminder.fromFirestore(doc, now: now))
        .toList();
    final activities = activitiesSnapshot.docs
        .map(ActivityRecord.fromFirestore)
        .toList();

    final plans = pets.map((pet) {
      return smartCareService.buildPlan(
        pet,
        now: now,
        storedReminders: reminders
            .where((item) => item.petId == pet.id)
            .toList(),
        activities: activities.where((item) => item.petId == pet.id).toList(),
      );
    }).toList();

    return CareDataSnapshot(
      plans: plans,
      adoptionPets: adoptionPetsSnapshot.docs
          .map(PetCareProfile.fromFirestore)
          .toList(),
    );
  }

  Future<void> createPet({
    required String uid,
    required PetCareProfile pet,
  }) async {
    final doc = _pets(uid).doc();
    final savedPet = PetCareProfile(
      id: doc.id,
      ownerId: uid,
      name: pet.name,
      species: pet.species,
      breed: pet.breed,
      gender: pet.gender,
      description: pet.description,
      ageMonths: pet.ageMonths,
      weightKg: pet.weightKg,
      traits: pet.traits,
      lastFedAt: pet.lastFedAt,
      lastWaterAt: pet.lastWaterAt,
      lastPlayAt: pet.lastPlayAt,
      lastSleepAt: pet.lastSleepAt,
      nextVaccineAt: pet.nextVaccineAt,
      createdAt: pet.createdAt,
      adoptionStatus: 'available',
    );

    final batch = firestore.batch();
    batch.set(doc, savedPet.toJson());
    batch.set(_adoptionPets().doc(doc.id), savedPet.toJson());
    for (final reminder in smartCareService.generateSchedule(
      savedPet,
      now: DateTime.now(),
    )) {
      batch.set(_reminders(uid).doc(), reminder.toJson());
    }
    await batch.commit();
  }

  Future<void> submitAdoptionApplication({
    required String uid,
    required PetCareProfile pet,
    required String applicantName,
  }) async {
    final application = {
      'petId': pet.id,
      'petName': pet.name,
      'petOwnerId': pet.ownerId,
      'applicantId': uid,
      'applicantName': applicantName,
      'status': 'submitted',
      'submittedAt': FieldValue.serverTimestamp(),
    };

    final batch = firestore.batch();
    batch.set(
      firestore.collection('users').doc(uid).collection('applications').doc(),
      application,
    );
    if (pet.ownerId.isNotEmpty) {
      batch.set(
        firestore
            .collection('users')
            .doc(pet.ownerId)
            .collection('receivedApplications')
            .doc(),
        application,
      );
    }
    await batch.commit();
  }

  Future<void> createReminder({
    required String uid,
    required CareReminder reminder,
  }) async {
    await _reminders(uid).add(reminder.toJson());
  }

  Future<void> completeReminder({
    required String uid,
    required String reminderId,
  }) async {
    await _reminders(uid).doc(reminderId).update({
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> logActivity({
    required String uid,
    required String petId,
    required CareReminderType type,
    required String label,
    required int intensity,
  }) async {
    await _activities(uid).add({
      'petId': petId,
      'type': type.name,
      'label': label,
      'intensity': intensity.clamp(0, 100),
      'time': FieldValue.serverTimestamp(),
    });
  }
}

class CareDataSnapshot {
  final List<CarePlan> plans;
  final List<PetCareProfile> adoptionPets;

  const CareDataSnapshot({required this.plans, required this.adoptionPets});
}
