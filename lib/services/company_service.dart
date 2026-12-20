
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CompanyAccess {
  const CompanyAccess({
    required this.companyId,
    required this.companyName,
    required this.userId,
    required this.email,
    required this.role,
  });

  final String companyId;
  final String companyName;
  final String userId;
  final String email;
  final String role;

  bool get isOwner => role == 'owner';

  bool get isAdmin => role == 'admin';

  bool get canManageMembers => isOwner || isAdmin;
}

class CompanyService {
  CompanyService._();

  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String demoCompanyId = 'huoltovahti-demo';

  /// Hakee kirjautuneen käyttäjän yritysjäsenyyden.
  /// Virhetilanteessa palauttaa tarkan selvityksen.
  static Future<CompanyAccess?> loadCurrentCompany() async {
    final User? user = _auth.currentUser;

    if (user == null) {
      throw StateError(
        'DIAGNOSTIIKKA: Firebase Auth ei löydä kirjautunutta käyttäjää.',
      );
    }

    final String userId = user.uid;

    final DocumentReference<Map<String, dynamic>> memberRef =
        _firestore
            .collection('companies')
            .doc(demoCompanyId)
            .collection('members')
            .doc(userId);

    final DocumentSnapshot<Map<String, dynamic>> memberSnapshot =
        await memberRef.get();

    if (!memberSnapshot.exists) {
      throw StateError(
        'DIAGNOSTIIKKA: Jäsenyysdokumenttia ei löydy.\n'
        'Yritys: $demoCompanyId\n'
        'Kirjautuneen käyttäjän UID: $userId',
      );
    }

    final Map<String, dynamic> memberData =
        memberSnapshot.data() ?? {};

    final String role = memberData['role'] as String? ?? '';

    if (role.isEmpty) {
      throw StateError(
        'DIAGNOSTIIKKA: Jäsenyys löytyy, mutta role-kenttä on tyhjä.\n'
        'UID: $userId',
      );
    }

    final DocumentReference<Map<String, dynamic>> companyRef =
        _firestore
            .collection('companies')
            .doc(demoCompanyId);

    final DocumentSnapshot<Map<String, dynamic>> companySnapshot =
        await companyRef.get();

    if (!companySnapshot.exists) {
      throw StateError(
        'DIAGNOSTIIKKA: Yritysdokumenttia ei löydy.\n'
        'Yritys: $demoCompanyId',
      );
    }

    final Map<String, dynamic> companyData =
        companySnapshot.data() ?? {};

    final String companyName =
        companyData['name'] as String? ?? '';

    if (companyName.isEmpty) {
      throw StateError(
        'DIAGNOSTIIKKA: Yritysdokumentista puuttuu name-kenttä '
        'tai se on tyhjä.\n'
        'Yritys: $demoCompanyId',
      );
    }

    return CompanyAccess(
      companyId: demoCompanyId,
      companyName: companyName,
      userId: userId,
      email: memberData['email'] as String? ??
          user.email ??
          '',
      role: role,
    );
  }
}
