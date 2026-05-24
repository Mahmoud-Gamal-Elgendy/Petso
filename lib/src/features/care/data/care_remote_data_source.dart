import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:petso/src/core/notifications/notification_service.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';

class CareRemoteDataSource {
  final FirebaseFirestore firestore;
  final FirebaseStorage storage;
  final SmartCareService smartCareService;

  CareRemoteDataSource({
    required this.firestore,
    required this.storage,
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
        .where('adoptionStatus', whereIn: ['available', 'pending'])
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final applicationsSnapshot = await firestore
        .collection('users')
        .doc(uid)
        .collection('applications')
        .get();
    final favoritesSnapshot = await firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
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
      favoritePets: favoritesSnapshot.docs
          .map(PetCareProfile.fromFirestore)
          .toList(),
      favoritePetIds: favoritesSnapshot.docs.map((doc) => doc.id).toSet(),
      applicationStatuses: {
        for (final doc in applicationsSnapshot.docs)
          if ((doc.data()['petId'] as String?)?.isNotEmpty == true)
            doc.data()['petId'] as String:
                doc.data()['status'] as String? ?? 'submitted',
      },
    );
  }

  Future<void> createPet({
    required String uid,
    required PetCareProfile pet,
    File? imageFile,
    File? videoFile,
  }) async {
    final doc = _pets(uid).doc();

    String? imageUrl;
    String? videoUrl;

    if (imageFile != null) {
      final imageRef = storage.ref().child('pets/$uid/${doc.id}/image.jpg');
      await imageRef.putFile(imageFile);
      imageUrl = await imageRef.getDownloadURL();
    }

    if (videoFile != null) {
      final videoRef = storage.ref().child('pets/$uid/${doc.id}/video.mp4');
      await videoRef.putFile(videoFile);
      videoUrl = await videoRef.getDownloadURL();
    }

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
      imageUrl: imageUrl,
      videoUrl: videoUrl,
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
      'petSpecies': pet.species,
      'petBreed': pet.breed,
      'petImageUrl': pet.imageUrl,
      'petOwnerId': pet.ownerId,
      'applicantId': uid,
      'applicantName': applicantName,
      'status': 'submitted',
      'adoptionStatus': 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
    };

    final welcomeMessage =
        "Hi! I'm interested in adopting your pet, ${pet.name}.";
    final now = FieldValue.serverTimestamp();

    final batch = firestore.batch();
    final applicationId = '${pet.id}_$uid';

    // Save application to applicant's subcollection
    batch.set(
      firestore
          .collection('users')
          .doc(uid)
          .collection('applications')
          .doc(applicationId),
      application,
    );

    // Save received application to owner's subcollection
    if (pet.ownerId.isNotEmpty) {
      batch.set(
        firestore
            .collection('users')
            .doc(pet.ownerId)
            .collection('receivedApplications')
            .doc(applicationId),
        application,
      );
    }

    batch.update(_adoptionPets().doc(pet.id), {
      'adoptionStatus': 'pending',
      'pendingApplicantId': uid,
      'updatedAt': now,
    });
    if (pet.ownerId.isNotEmpty) {
      batch.update(_pets(pet.ownerId).doc(pet.id), {
        'adoptionStatus': 'pending',
        'pendingApplicantId': uid,
        'updatedAt': now,
      });
    }

    // Initialize bidirectional chat headers.
    final chatMeta = {
      'petId': pet.id,
      'petName': pet.name,
      'petSpecies': pet.species,
      'petBreed': pet.breed,
      'petImageUrl': pet.imageUrl ?? '',
      'lastMessage': welcomeMessage,
      'updatedAt': now,
    };

    // Applicant's chat doc pointing to owner
    final applicantChatRef = firestore
        .collection('users')
        .doc(uid)
        .collection('chats')
        .doc(pet.ownerId);

    // Owner's chat doc pointing to applicant
    final ownerChatRef = firestore
        .collection('users')
        .doc(pet.ownerId)
        .collection('chats')
        .doc(uid);

    batch.set(applicantChatRef, {
      ...chatMeta,
      'title': pet.name,
      'partnerName': pet.ownerId,
    }, SetOptions(merge: true));

    if (pet.ownerId.isNotEmpty) {
      batch.set(ownerChatRef, {
        ...chatMeta,
        'title': applicantName,
        'partnerName': uid,
      }, SetOptions(merge: true));
    }

    // Write initial welcome message to both subcollections.
    final msgData = {'text': welcomeMessage, 'senderId': uid, 'createdAt': now};

    batch.set(applicantChatRef.collection('messages').doc(), msgData);

    if (pet.ownerId.isNotEmpty) {
      batch.set(ownerChatRef.collection('messages').doc(), msgData);
    }

    await batch.commit();

    await NotificationService.instance.queueUserNotification(
      recipientId: pet.ownerId,
      title: 'New adoption request',
      body: '$applicantName wants to adopt ${pet.name}.',
      type: 'adoption_request',
      data: {
        'applicationId': applicationId,
        'petId': pet.id,
        'applicantId': uid,
      },
    );
  }

  Future<void> toggleFavoritePet({
    required String uid,
    required PetCareProfile pet,
    required bool isFavorite,
  }) async {
    final ref = firestore
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(pet.id);
    if (isFavorite) {
      await ref.delete();
    } else {
      await ref.set({
        ...pet.toJson(),
        'favoritedAt': FieldValue.serverTimestamp(),
      });
    }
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

  Future<void> deletePet({required String uid, required String petId}) async {
    final batch = firestore.batch();

    // Delete from user's pets collection
    batch.delete(_pets(uid).doc(petId));

    // Delete from adoption_pets collection
    batch.delete(_adoptionPets().doc(petId));

    // Delete all reminders for this pet
    final remindersSnapshot = await _reminders(
      uid,
    ).where('petId', isEqualTo: petId).get();
    for (final doc in remindersSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // Delete all activities for this pet
    final activitiesSnapshot = await _activities(
      uid,
    ).where('petId', isEqualTo: petId).get();
    for (final doc in activitiesSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // Delete all applications related to this pet
    final applicationsSnapshot = await firestore
        .collection('users')
        .doc(uid)
        .collection('applications')
        .where('petId', isEqualTo: petId)
        .get();
    for (final doc in applicationsSnapshot.docs) {
      batch.delete(doc.reference);
    }

    // Delete received applications for this pet
    final receivedApplicationsSnapshot = await firestore
        .collection('users')
        .doc(uid)
        .collection('receivedApplications')
        .where('petId', isEqualTo: petId)
        .get();
    for (final doc in receivedApplicationsSnapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  Future<void> deleteAdoptionApplication({
    required String uid,
    required String petId,
    required String applicantId,
  }) async {
    // Fetch pet to get owner ID
    final petDoc = await _adoptionPets().doc(petId).get();
    if (!petDoc.exists) return;
    final ownerId = petDoc.data()?['ownerId'] as String? ?? '';
    if (ownerId.isEmpty) return;

    final batch = firestore.batch();
    final applicationId = '${petId}_$applicantId';

    // Delete from applicant's applications
    batch.delete(
      firestore
          .collection('users')
          .doc(uid)
          .collection('applications')
          .doc(applicationId),
    );

    // Delete from owner's received applications
    batch.delete(
      firestore
          .collection('users')
          .doc(ownerId)
          .collection('receivedApplications')
          .doc(applicationId),
    );

    // Update pet status back to available in adoption_pets collection
    batch.update(_adoptionPets().doc(petId), {
      'adoptionStatus': 'available',
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Update pet status back to available in owner's private pets collection
    batch.update(_pets(ownerId).doc(petId), {
      'adoptionStatus': 'available',
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> updateApplicationStatus({
    required String ownerId,
    required String petId,
    required String applicantId,
    required String status, // 'approved', 'rejected', 'under_review'
  }) async {
    final applicationId = '${petId}_$applicantId';
    final adoptionStatus = status == 'approved' ? 'adopted' : 'available';
    final now = FieldValue.serverTimestamp();

    // Fetch pet to get name for notification
    final petDoc = await _adoptionPets().doc(petId).get();
    final petName = petDoc.data()?['name'] as String? ?? 'Pet';

    final batch = firestore.batch();

    // Update owner's received application
    batch.update(
      firestore
          .collection('users')
          .doc(ownerId)
          .collection('receivedApplications')
          .doc(applicationId),
      {'status': status, 'reviewedAt': now},
    );

    // Update applicant's application
    batch.update(
      firestore
          .collection('users')
          .doc(applicantId)
          .collection('applications')
          .doc(applicationId),
      {'status': status, 'reviewedAt': now},
    );

    // Update public pet status
    batch.update(_adoptionPets().doc(petId), {
      'adoptionStatus': adoptionStatus,
      'approvedApplicantId': status == 'approved'
          ? applicantId
          : FieldValue.delete(),
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': now,
    });

    // Update owner's private pet status
    batch.update(_pets(ownerId).doc(petId), {
      'adoptionStatus': adoptionStatus,
      'approvedApplicantId': status == 'approved'
          ? applicantId
          : FieldValue.delete(),
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': now,
    });

    await batch.commit();

    // Send notification to applicant
    if (status == 'approved' || status == 'rejected') {
      await NotificationService.instance.queueUserNotification(
        recipientId: applicantId,
        title: status == 'approved'
            ? 'Adoption request approved'
            : 'Adoption request rejected',
        body: status == 'approved'
            ? 'Your request to adopt $petName was approved!'
            : 'Your request to adopt $petName was rejected.',
        type: status == 'approved' ? 'adoption_approved' : 'adoption_rejected',
        data: {
          'applicationId': applicationId,
          'petId': petId,
          'ownerId': ownerId,
        },
      );
    }
  }
}

class CareDataSnapshot {
  final List<CarePlan> plans;
  final List<PetCareProfile> adoptionPets;
  final List<PetCareProfile> favoritePets;
  final Set<String> favoritePetIds;
  final Map<String, String> applicationStatuses;

  const CareDataSnapshot({
    required this.plans,
    required this.adoptionPets,
    required this.favoritePets,
    required this.favoritePetIds,
    required this.applicationStatuses,
  });
}
