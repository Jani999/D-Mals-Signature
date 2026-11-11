import 'minigame_config.dart';
import 'pet_catalog.g.dart';

enum PetTier {
  common('Common'),
  rare('Rare'),
  legend('Legend');

  final String label;
  const PetTier(this.label);

  static PetTier parse(String? s) =>
      PetTier.values.firstWhere((t) => t.name == s, orElse: () => common);

  PointRule get rule => MinigameConfig.pointRules[this]!;
  String get rangeLabel => '${rule.min} - ${rule.max} poin /3 jam';
}

class PetSpecies {
  final int id;
  final String slug;
  final String name;
  final PetTier tier;
  final String image;
  final String description;

  const PetSpecies({
    required this.id,
    required this.slug,
    required this.name,
    required this.tier,
    required this.image,
    required this.description,
  });

  static PetSpecies byId(int id) => kPetCatalog.firstWhere((p) => p.id == id,
      orElse: () => kPetCatalog.first);
}

class OwnedPet {
  final String id;
  final PetSpecies species;
  final bool active;
  final int? slotIndex;
  final DateTime? cycleStartedAt;
  final String obtainedFrom;
  final DateTime createdAt;

  const OwnedPet({
    required this.id,
    required this.species,
    required this.active,
    this.slotIndex,
    this.cycleStartedAt,
    required this.obtainedFrom,
    required this.createdAt,
  });

  factory OwnedPet.fromJson(Map<String, dynamic> j) => OwnedPet(
        id: j['id'].toString(),
        species: PetSpecies.byId((j['pet_id'] as num).toInt()),
        active: j['status'] == 'active',
        slotIndex: (j['slot_index'] as num?)?.toInt(),
        cycleStartedAt: j['cycle_started_at'] != null
            ? DateTime.parse(j['cycle_started_at']).toUtc()
            : null,
        obtainedFrom: j['obtained_from'] ?? 'box',
        createdAt: DateTime.parse(j['created_at']).toUtc(),
      );

  OwnedPet copyWith({bool? active, int? slotIndex, DateTime? cycleStartedAt}) =>
      OwnedPet(
        id: id,
        species: species,
        active: active ?? this.active,
        slotIndex: active == false ? null : (slotIndex ?? this.slotIndex),
        cycleStartedAt:
            active == false ? null : (cycleStartedAt ?? this.cycleStartedAt),
        obtainedFrom: obtainedFrom,
        createdAt: createdAt,
      );
}

class MinigameState {
  final DateTime serverNow;
  final DateTime fetchedAt; // jam perangkat saat state diambil
  final int balance;
  final int slots;
  final int pullsSinceLegend;
  final List<OwnedPet> pets;

  const MinigameState({
    required this.serverNow,
    required this.fetchedAt,
    required this.balance,
    required this.slots,
    required this.pullsSinceLegend,
    required this.pets,
  });

  /// Perkiraan jam server sekarang (hanya untuk tampilan hitung mundur).
  DateTime get now => serverNow.add(DateTime.now().difference(fetchedAt));

  List<OwnedPet> get active => pets.where((p) => p.active).toList()
    ..sort((a, b) => (a.slotIndex ?? 0).compareTo(b.slotIndex ?? 0));
  List<OwnedPet> get storage => pets.where((p) => !p.active).toList();
}

class PetBox {
  final String id;
  final PetTier tier;
  final bool claimed;
  final int? petId;

  const PetBox(
      {required this.id,
      required this.tier,
      required this.claimed,
      this.petId});

  factory PetBox.fromJson(Map<String, dynamic> j) => PetBox(
        id: j['id'].toString(),
        tier: PetTier.parse(j['tier']),
        claimed: j['status'] == 'claimed',
        petId: (j['pet_id'] as num?)?.toInt(),
      );
}

class AppNotification {
  final String id;
  final String type;
  final String title;
  final String body;
  final Map<String, dynamic> payload;
  final DateTime? readAt;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.payload,
    this.readAt,
    required this.createdAt,
  });

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'].toString(),
        type: j['type'] ?? '',
        title: j['title'] ?? '',
        body: j['body'] ?? '',
        payload: Map<String, dynamic>.from(j['payload'] ?? const {}),
        readAt: j['read_at'] != null ? DateTime.parse(j['read_at']) : null,
        createdAt: DateTime.parse(j['created_at']),
      );
}

class Inbox {
  final List<AppNotification> notifications;
  final Map<String, PetBox> boxes; // key: box id
  const Inbox(this.notifications, this.boxes);
}

/// Hasil pet baru (dari kotak atau gacha).
class PetGrant {
  final String userPetId;
  final PetSpecies species;
  final bool equipped;

  const PetGrant(
      {required this.userPetId, required this.species, required this.equipped});

  factory PetGrant.fromJson(Map<String, dynamic> j) => PetGrant(
        userPetId: j['user_pet_id'].toString(),
        species: PetSpecies.byId((j['pet_id'] as num).toInt()),
        equipped: j['status'] == 'active',
      );
}

class PointsClaim {
  final int total;
  final Map<String, int> perPet;
  final int balance;
  const PointsClaim(
      {required this.total, required this.perPet, required this.balance});
}

class GachaOutcome {
  final List<PetGrant> results;
  final int balance;
  const GachaOutcome({required this.results, required this.balance});
}

class MinigameException implements Exception {
  final String message;
  const MinigameException(this.message);
  @override
  String toString() => message;
}
