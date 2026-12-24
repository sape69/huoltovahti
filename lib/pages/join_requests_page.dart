
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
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

  final TextEditingController nameController = TextEditingController();

  final User? user = FirebaseAuth.instance.currentUser;

  bool sending = false;

  DocumentReference<Map<String, dynamic>> get memberRef {
    return FirebaseFirestore.instance
        .collection('companies')
        .doc(companyId)
        .collection('members')
        .doc(user?.uid ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> sendRequest() async {
    if (user == null || user!.email == null) {
      showMessage('Kirjaudu ensin sisään.');
      return;
    }

    final name = nameController.text.trim();

    if (name.isEmpty) {
      showMessage('Kirjoita oma nimesi.');
      return;
    }

    setState(() => sending = true);

    try {
      final requestRef = FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .collection('joinRequests')
          .doc(user!.uid);

      // Tarkistetaan ensin, onko pyyntö jo olemassa.
      // Firestore-säännöt eivät salli olemassa olevan pyynnön päivittämistä.
      final existingRequest = await requestRef.get();

      if (existingRequest.exists) {
        showMessage('Liittymispyyntösi on jo lähetetty. Odota hyväksyntää.');
        return;
      }

      await requestRef.set({
        'uid': user!.uid,
        'email': user!.email,
        'displayName': name,
        'createdAt': Timestamp.now(),
        'status': 'pending',
      });

      showMessage('Liittymispyyntö lähetetty. Odota hyväksyntää.');
    } on FirebaseException catch (error) {
      showMessage(
        'Pyynnön lähettäminen epäonnistui: ${error.message ?? error.code}',
      );
    } catch (error) {
      showMessage('Virhe: $error');
    } finally {
      if (mounted) {
        setState(() => sending = false);
      }
    }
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: memberRef.get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Liittymispyynnöt'),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Jäsenyyden tarkistus epäonnistui: ${snapshot.error}',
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
          return buildRequestList();
        }

        return buildRequestForm();
      },
    );
  }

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
              'Tilisi ei ole vielä liitetty yritykseen. '
              'Lähetä liittymispyyntö yrityksen omistajalle.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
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
                  sending ? 'Lähetetään...' : 'Lähetä liittymispyyntö',
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Omistaja tarkistaa pyynnön ja lisää sinut '
              'yrityksen jäseneksi ennen käyttöoikeuksien avaamista.',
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

  Widget buildRequestList() {
    final stream = FirebaseFirestore.instance
        .collection('companies')
        .doc(companyId)
        .collection('joinRequests')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Liittymispyynnöt'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Pyyntöjen lataaminen epäonnistui: ${snapshot.error}',
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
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
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final data = documents[index].data();

              final name = data['displayName'] as String? ?? 'Nimetön';
              final email = data['email'] as String? ?? '';
              final uid = data['uid'] as String? ?? documents[index].id;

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
                      const SizedBox(height: 12),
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
    );
  }
}
