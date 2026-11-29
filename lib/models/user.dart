/// Roles, mirroring `server/src/config/constants.js`.
///
/// The identifiers must stay byte-for-byte identical to the backend enums —
/// they travel over the wire — so they are written out rather than derived.
/// The labels shown on screen live in the translation files.
enum Role {
  agent('agent', 1),
  mediaBuyer('media_buyer', 2),
  teamLeader('team_leader', 3),
  admin('admin', 4);

  const Role(this.wire, this.rank);

  /// The exact string the API sends and expects.
  final String wire;

  /// Ordering, matching ROLE_RANK on the server. Comparisons use this rather
  /// than enum declaration order, so adding a role between two existing ones
  /// cannot silently change who outranks whom.
  final int rank;

  static Role fromWire(String? value) => Role.values.firstWhere(
        (r) => r.wire == value,
        // An unknown role must not be guessed upward. Falling back to the
        // least privileged keeps a server that learns a new role from
        // accidentally granting it everything on an older app.
        orElse: () => Role.agent,
      );
}

/// A branch, as embedded in the signed-in user.
class Branch {
  const Branch({required this.id, required this.code, required this.nameAr, required this.nameEn});

  final String id;
  final String code;
  final String nameAr;
  final String nameEn;

  factory Branch.fromJson(Map<String, dynamic> json) {
    final name = json['name'] as Map<String, dynamic>? ?? const {};
    return Branch(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      nameAr: (name['ar'] ?? '').toString(),
      nameEn: (name['en'] ?? '').toString(),
    );
  }

  String label(String languageCode) =>
      languageCode == 'ar' ? (nameAr.isEmpty ? nameEn : nameAr) : (nameEn.isEmpty ? nameAr : nameEn);
}

/// The signed-in person.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.branch,
    this.phone,
    this.isAvailable = true,
    this.locale = 'ar',
  });

  final String id;
  final String name;
  final String email;
  final Role role;
  final Branch? branch;
  final String? phone;
  final bool isAvailable;
  final String locale;

  factory User.fromJson(Map<String, dynamic> json) {
    // branch arrives either populated or as a bare id, depending on endpoint.
    final rawBranch = json['branch'];
    return User(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: Role.fromWire(json['role'] as String?),
      branch: rawBranch is Map<String, dynamic> ? Branch.fromJson(rawBranch) : null,
      phone: json['phone'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
      locale: (json['locale'] ?? 'ar').toString(),
    );
  }

  // --- The same predicates the web app uses, so the two agree on who sees
  // --- what. Mirrors client/src/lib/constants.js.

  bool get isAdmin => role == Role.admin;
  bool get isMediaBuyer => role == Role.mediaBuyer;

  /// Team leaders and admins: the roles that own the team and the pipeline.
  bool get isLeader => role.rank >= Role.teamLeader.rank;

  /// Everyone who reads a whole branch rather than a personal list.
  bool get seesBranch => role.rank >= Role.mediaBuyer.rank;

  /// Who may configure the ad platforms.
  bool get managesPlatforms => isMediaBuyer || isAdmin;

  /// A media buyer reads the pipeline but never writes to it.
  bool get canEditLeads => !isMediaBuyer;
}
