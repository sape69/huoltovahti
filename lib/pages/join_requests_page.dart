
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/company_service.dart';
import 'login_page.dart';

class JoinRequestsPage extends StatefulWidget {
  const JoinRequestsPage({super.key});

  @override
  State<JoinRequestsPage> createState() => _JoinRequestsPageState();
}

class _JoinRequestsPageState extends State<JoinRequestsPage> {
  static const String companyId = 'huoltovahti-demo';

  static const Color primary = Color(0xFF3157D5);
  static const Color dark = Color(0xFF17233C);

  static const String _codeCharacters =
      'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final User? user = FirebaseAuth.instance.currentUser;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController codeController = TextEditingController();

  bool sending = false;
  bool checkingCode = false;
  bool creatingCode = false;

  String? selectedCompanyId;
  String? selectedCompanyName;

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> signOut() async {
    await AuthService.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginPage(),
      ),
      (_) => false,
    );
  }

  // Luo satunnaisen, vaikeasti arvattavan 16 merkin koodin.
  String generateJoinCode() {
    final random = Random.secure();

    return List.generate(
      16,
      (_) => _codeCharacters[random.nextInt(_codeCharacters.length)],
    ).join();
  }

  // OMISTAJA: luo uuden liittymiskoodin.
  Future<void> createJoinCode() async {
    if (creatingCode) return;

    final currentUser = user;

    if (currentUser == null) {
      showMessage('Kirjaudu ensin sisään.');
      return;
    }

    setState(() => creatingCode = true);

    try {
      final companySnapshot = await firestore
          .collection('companies')
          .doc(companyId)
          .get();

      if (!companySnapshot.exists) {
        throw Exception('Yritystä ei löytynyt.');
      }

      final companyName =
          companySnapshot.data()?['name'] as String? ?? '';

      if (companyName.isEmpty) {
        throw Exception('Yrityksen nimi puuttuu.');
      }

      final code = generateJoinCode();

      await firestore.collection('joinCodes').doc(code).set({
        'companyId': companyId,
        'companyName': companyName,
        'active': true,
        'createdAt': Timestamp.now(),
        'createdBy': currentUser.uid,
      });

      showMessage('Uusi liittymiskoodi luotu.');
    } on FirebaseException catch (error) {
      showMessage(
        'Koodin luominen epäonnistui: '
        '${error.message ?? error.code}',
      );
    } catch (error) {
      showMessage('Virhe: $error');
    } finally {
      if (mounted) {
        setState(() => creatingCode = false);
      }
    }
  }

  // OMISTAJA: ottaa liittymiskoodin pois käytöstä.
  Future<void> deactivateCode(String code) async {
    try {
      await firestore.collection('joinCodes').doc(code).update({
        'active': false,
      });

      showMessage('Liittymiskoodi poistettu käytöstä.');
    } on FirebaseException catch (error) {
      showMessage(
        'Koodin poistaminen epäonnistui: '
        '${error.message ?? error.code}',
      );
    }
  }

  // TYÖNTEKIJÄ: tarkistaa liittymiskoodin.
  Future<void> checkJoinCode() async {
    final code = codeController.text.trim().toUpperCase();

    if (code.length < 12 || code.length > 32) {
      showMessage('Tarkista liittymiskoodi.');
      return;
    }

    setState(() {
      checkingCode = true;
      selectedCompanyId = null;
      selectedCompanyName = null;
    });

    try {
      final snapshot =
          await firestore.collection('joinCodes').doc(code).get();

      if (!snapshot.exists) {
        showMessage('Liittymiskoodi ei ole voimassa.');
        return;
      }

      final data = snapshot.data() ?? {};

      if (data['active'] != true) {
        showMessage('Liittymiskoodi ei ole enää käytössä.');
        return;
      }

      final foundCompanyId = data['companyId'] as String?;
      final foundCompanyName = data['companyName'] as String?;

      if (foundCompanyId == null ||
          foundCompanyId.isEmpty ||
          foundCompanyName == null ||
          foundCompanyName.isEmpty) {
        showMessage('Liittymiskoodin yritystiedot ovat virheelliset.');
        return;
      }

      if (!mounted) return;

      setState(() {
        selectedCompanyId = foundCompanyId;
        selectedCompanyName = foundCompanyName;
        codeController.text = code;
      });

      showMessage('Yritys löytyi.');
    } on FirebaseException catch (error) {
      showMessage(
        'Koodin tarkistaminen epäonnistui: '
        '${error.message ?? error.code}',
      );
    } catch (error) {
      showMessage('Virhe: $error');
    } finally {
      if (mounted) {
        setState(() => checkingCode = false);
      }
    }
  }

  // TYÖNTEKIJÄ: lähettää pyynnön valittuun yritykseen.
  Future<void> sendRequest() async {
    final currentUser = user;

    if (currentUser == null || currentUser.email == null) {
      showMessage('Kirjaudu ensin sisään.');
      return;
    }

    final name = nameController.text.trim();
    final targetCompanyId = selectedCompanyId;
    final code = codeController.text.trim().toUpperCase();

    if (name.isEmpty) {
      showMessage('Kirjoita oma nimesi.');
      return;
    }

    if (targetCompanyId == null || selectedCompanyName == null) {
      showMessage('Tarkista liittymiskoodi ensin.');
      return;
    }

    setState(() => sending = true);

    try {
      // Tarkistetaan koodi vielä lähetyksen yhteydessä.
      final codeSnapshot =
          await firestore.collection('joinCodes').doc(code).get();

      final codeData = codeSnapshot.data();

      if (!codeSnapshot.exists ||
          codeData == null ||
          codeData['active'] != true ||
          codeData['companyId'] != targetCompanyId) {
        setState(() {
          selectedCompanyId = null;
          selectedCompanyName = null;
        });

        showMessage('Liittymiskoodi ei ole enää voimassa.');
        return;
      }

      final requestRef = firestore
          .collection('companies')
          .doc(targetCompanyId)
          .collection('joinRequests')
          .doc(currentUser.uid);

      final existingRequest = await requestRef.get();

      if (existingRequest.exists) {
        showMessage(
          'Liittymispyyntösi on jo lähetetty. '
          'Odota yrityksen vastausta.',
        );
        return;
      }

      await requestRef.set({
        'uid': currentUser.uid,
        'email': currentUser.email,
        'displayName': name,
        'createdAt': Timestamp.now(),
        'status': 'pending',
        'joinCode': code,
      });

      showMessage(
        'Liittymispyyntö lähetetty yritykselle '
        '$selectedCompanyName.',
      );
    } on FirebaseException catch (error) {
      showMessage(
        'Pyynnön lähettäminen epäonnistui: '
        '${error.message ?? error.code}',
      );
    } catch (error) {
      showMessage('Virhe: $error');
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      return const LoginPage();
    }

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: firestore
          .collection('companies')
          .doc(companyId)
          .collection('members')
          .doc(user!.uid)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Liittyminen')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Jäsenyyden tarkistus epäonnistui: '
                  '${snapshot.error}',
                ),
              ),
            ),
          );
        }

        final data = snapshot.data?.data();
        final role = data?['role'] as String? ?? '';

        final isManager = snapshot.data?.exists == true &&
            (role == 'owner' || role == 'admin');

        if (isManager) {
          return buildOwnerPage();
        }

        return buildRequestForm();
      },
    );
  }

  // OMISTAJAN NÄKYMÄ
  Widget buildOwnerPage() {
    final codesStream = firestore
        .collection('joinCodes')
        .where('companyId', isEqualTo: companyId)
        .snapshots();

    final requestsStream = firestore
        .collection('companies')
        .doc(companyId)
        .collection('joinRequests')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yrityksen liittymispyynnöt'),
        actions: [
          IconButton(
            onPressed: signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.vpn_key, color: primary),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Yrityksen liittymiskoodit',
                            style: TextStyle(
                              color: dark,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Luo koodi ja jaa se työntekijälle. '
                      'Työntekijä tarvitsee koodin lähettääkseen '
                      'liittymispyynnön yritykseesi.',
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: creatingCode ? null : createJoinCode,
                      icon: creatingCode
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.add),
                      label: Text(
                        creatingCode
                            ? 'Luodaan...'
                            : 'Luo uusi liittymiskoodi',
                      ),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: codesStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text(
                            'Koodien lataaminen epäonnistui: '
                            '${snapshot.error}',
                          );
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final codes = snapshot.data?.docs ?? [];

                        codes.sort((a, b) {
                          final aDate =
                              a.data()['createdAt'] as Timestamp?;
                          final bDate =
                              b.data()['createdAt'] as Timestamp?;

                          return (bDate?.millisecondsSinceEpoch ?? 0)
                              .compareTo(
                            aDate?.millisecondsSinceEpoch ?? 0,
                          );
                        });

                        if (codes.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Yrityksellä ei ole vielä liittymiskoodeja.',
                            ),
                          );
                        }

                        return Column(
                          children: codes.map((document) {
                            final code = document.id;
                            final active =
                                document.data()['active'] == true;

                            return Container(
                              margin: const EdgeInsets.only(top: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F6FA),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SelectableText(
                                          code,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Kopioi koodi',
                                        onPressed: () async {
                                          await Clipboard.setData(
                                            ClipboardData(text: code),
                                          );
                                          showMessage('Koodi kopioitu.');
                                        },
                                        icon: const Icon(Icons.copy),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          active
                                              ? 'Käytössä'
                                              : 'Pois käytöstä',
                                          style: TextStyle(
                                            color: active
                                                ? Colors.green.shade700
                                                : Colors.red.shade700,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (active)
                                        TextButton(
                                          onPressed: () =>
                                              deactivateCode(code),
                                          child: const Text(
                                            'Poista käytöstä',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Saapuneet liittymispyynnöt',
                style: TextStyle(
                  color: dark,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: requestsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Pyyntöjen lataaminen epäonnistui: '
                        '${snapshot.error}',
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final documents = snapshot.data?.docs ?? [];

                if (documents.isEmpty) {
                  return const Center(
                    child: Text('Ei vielä liittymispyyntöjä.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: documents.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final data = documents[index].data();

                    final name =
                        data['displayName'] as String? ?? 'Nimetön';
                    final email = data['email'] as String? ?? '';
                    final uid =
                        data['uid'] as String? ?? documents[index].id;

                    return Card(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(email),
                            const SizedBox(height: 10),
                            const Text(
                              'Käyttäjätunnus (UID)',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SelectableText(uid),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: uid),
                                  );
                                  showMessage('UID kopioitu.');
                                },
                                icon: const Icon(Icons.copy),
                                label: const Text('Kopioi UID'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // TYÖNTEKIJÄN NÄKYMÄ
  Widget buildRequestForm() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Liity yritykseen'),
        actions: [
          IconButton(
            onPressed: signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const Icon(
              Icons.business_center_outlined,
              size: 60,
              color: primary,
            ),
            const SizedBox(height: 18),
            const Text(
              'Pyydä pääsyä HuoltoVahtiin',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Syötä yritykseltä saamasi liittymiskoodi. '
              'Sen avulla pyyntösi ohjataan oikealle yritykselle.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            TextField(
              controller: codeController,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Yrityksen liittymiskoodi',
                prefixIcon: Icon(Icons.vpn_key_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: checkingCode ? null : checkJoinCode,
              icon: checkingCode
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.search),
              label: Text(
                checkingCode ? 'Tarkistetaan...' : 'Tarkista koodi',
              ),
            ),
            if (selectedCompanyName != null) ...[
              const SizedBox(height: 18),
              Card(
                color: const Color(0xFFEAF7EF),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Yritys löytyi',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(selectedCompanyName!),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Oma nimi',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Sähköpostiosoite',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
                child: Text(user?.email ?? 'Ei sähköpostia'),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: sending ? null : sendRequest,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send),
                  label: Text(
                    sending
                        ? 'Lähetetään...'
                        : 'Lähetä liittymispyyntö',
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            const Text(
              'Liittymispyyntö ei vielä avaa käyttöoikeuksia. '
              'Yrityksen omistaja tarkistaa pyynnön ja jäsenyys '
              'lisätään turvallisesti erikseen.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
