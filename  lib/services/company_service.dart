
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

  // Väliaikainen testiyritys.
  // Vaihdetaan myöhemmin käyttäjän todelliseen yritysvalintaan.
  static const String demoCompanyId = 'huoltovahti-demo';

  /// Hakee kirjautuneen käyttäjän yritysjäsenyyden.
  ///
  /// Palauttaa null, jos käyttäjä ei ole kirjautunut
  /// tai jäsenyyttä/yritystä ei löydy.
  ///
  /// Tämä metodi lukee tietoja vain Firestoresta.
  /// Se ei luo tai muuta yrityksiä eikä jäsenyyksiä.
  static Future<CompanyAccess?> loadCurrentCompany() async {
    final User? user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    final DocumentReference<Map<String, dynamic>> memberRef =
        _firestore
            .collection('companies')
            .doc(demoCompanyId)
            .collection('members')
            .doc(user.uid);

    final DocumentSnapshot<Map<String, dynamic>> memberSnapshot =
        await memberRef.get();

    if (!memberSnapshot.exists) {
      return null;
    }

    final Map<String, dynamic> memberData =
        memberSnapshot.data() ?? {};

    final String role = memberData['role'] as String? ?? '';

    if (role.isEmpty) {
      return null;
    }

    final DocumentReference<Map<String, dynamic>> companyRef =
        _firestore
            .collection('companies')
            .doc(demoCompanyId);

    final DocumentSnapshot<Map<String, dynamic>> companySnapshot =
        await companyRef.get();

    if (!companySnapshot.exists) {
      return null;
    }

    final Map<String, dynamic> companyData =
        companySnapshot.data() ?? {};

    final String companyName =
        companyData['name'] as String? ?? '';

    if (companyName.isEmpty) {
      return null;
    }

    return CompanyAccess(
      companyId: demoCompanyId,
      companyName: companyName,
      userId: user.uid,
      email: memberData['email'] as String? ??
          user.email ??
          '',
      role: role,
    );
  }
}
