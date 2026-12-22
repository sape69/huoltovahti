
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/company_service.dart';

class LocationsPage extends StatefulWidget {
  const LocationsPage({super.key});

  @override
  State<LocationsPage> createState() => _LocationsPageState();
}

class _LocationsPageState extends State<LocationsPage> {
  late final Future<CompanyAccess?> _companyFuture;

  final Color primary = const Color(0xFF3157D5);
  final Color dark = const Color(0xFF17233C);
  final Color muted = const Color(0xFF778198);

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _companyFuture = CompanyService.loadCurrentCompany();
  }

  CollectionReference<Map<String, dynamic>> _locationsCollection(
    String companyId,
  ) {
    return FirebaseFirestore.instance
        .collection('companies')
        .doc(companyId)
        .collection('locations');
  }

  Future<void> _addLocation(String companyId) async {
    final nameController = TextEditingController();
    final addressController = TextEditingController();
    final descriptionController = TextEditingController();

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Uusi kohde'),
            content: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Kohteen nimi *',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Osoite',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Lisätiedot',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Peruuta'),
              ),
              FilledButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) return;
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Tallenna'),
              ),
            ],
          );
        },
      );

      if (result != true || !mounted) return;

      final name = nameController.text.trim();
      if (name.isEmpty) return;

      setState(() => _saving = true);

      await _locationsCollection(companyId).add({
        'name': name,
        'address': addressController.text.trim(),
        'description': descriptionController.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kohde tallennettu onnistuneesti.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kohteen tallentaminen epäonnistui: $error'),
        ),
      );
    } finally {
      nameController.dispose();
      addressController.dispose();
      descriptionController.dispose();

      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _editLocation(
    String companyId,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();

    final nameController = TextEditingController(
      text: data['name'] as String? ?? '',
    );
    final addressController = TextEditingController(
      text: data['address'] as String? ?? '',
    );
    final descriptionController = TextEditingController(
      text: data['description'] as String? ?? '',
    );

    try {
      final result = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Muokkaa kohdetta'),
            content: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Kohteen nimi *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Osoite',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Lisätiedot',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Peruuta'),
              ),
              FilledButton(
                onPressed: () {
                  if (nameController.text.trim().isEmpty) return;
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Tallenna muutokset'),
              ),
            ],
          );
        },
      );

      if (result != true || !mounted) return;

      final name = nameController.text.trim();
      if (name.isEmpty) return;

      setState(() => _saving = true);

      await _locationsCollection(companyId).doc(document.id).update({
        'name': name,
        'address': addressController.text.trim(),
        'description': descriptionController.text.trim(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kohteen tiedot päivitetty.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kohteen muokkaaminen epäonnistui: $error'),
        ),
      );
    } finally {
      nameController.dispose();
      addressController.dispose();
      descriptionController.dispose();

      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _deleteLocation(
    String companyId,
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) async {
    final data = document.data();
    final name = data['name'] as String? ?? 'Tämä kohde';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Poistetaanko kohde?'),
          content: Text(
            'Haluatko varmasti poistaa kohteen "$name"?\n\n'
            'Poistamista ei voi peruuttaa.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Peruuta'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD84343),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Poista'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      setState(() => _saving = true);

      await _locationsCollection(companyId)
          .doc(document.id)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kohde poistettu.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kohteen poistaminen epäonnistui: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _locationList(String companyId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _locationsCollection(companyId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Kohteiden lataaminen epäonnistui:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final documents = snapshot.data!.docs.toList();

        documents.sort((a, b) {
          final aName = a.data()['name'] as String? ?? '';
          final bName = b.data()['name'] as String? ?? '';
          return aName.toLowerCase().compareTo(bName.toLowerCase());
        });

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
          children: [
            Text(
              'Kohteet',
              style: TextStyle(
                color: dark,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Yrityksen huoltokohteet',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFECEEF4)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: primary,
                    size: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          documents.length.toString(),
                          style: TextStyle(
                            color: dark,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Tallennettua kohdetta',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Kaikki kohteet',
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (documents.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      color: primary,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Ei vielä kohteita',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lisää ensimmäinen huoltokohde '
                      'alla olevalla painikkeella.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ],
                ),
              )
            else
              ...documents.map((document) {
                final data = document.data();
                final name = data['name'] as String? ?? '';
                final address = data['address'] as String? ?? '';
                final description = data['description'] as String? ?? '';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFECEEF4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.location_on_outlined,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                color: dark,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            if (address.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                address,
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                description,
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Kohteen toiminnot',
                        enabled: !_saving,
                        onSelected: (value) {
                          if (value == 'edit') {
                            _editLocation(companyId, document);
                          } else if (value == 'delete') {
                            _deleteLocation(companyId, document);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem<String>(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined),
                                SizedBox(width: 10),
                                Text('Muokkaa'),
                              ],
                            ),
                          ),
                          PopupMenuDivider(),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  color: Color(0xFFD84343),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Poista kohde',
                                  style: TextStyle(
                                    color: Color(0xFFD84343),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CompanyAccess?>(
      future: _companyFuture,
      builder: (context, companySnapshot) {
        if (companySnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (companySnapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Yrityksen lataaminen epäonnistui:\n'
                '${companySnapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final company = companySnapshot.data;

        if (company == null) {
          return const Center(
            child: Text('Yritystä ei löytynyt.'),
          );
        }

        return Column(
          children: [
            Expanded(
              child: _locationList(company.companyId),
            ),
            SafeArea(
              top: false,
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF5F6FA),
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _addLocation(company.companyId),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.add),
                    label: Text(
                      _saving ? 'Tallennetaan...' : 'Uusi kohde',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
