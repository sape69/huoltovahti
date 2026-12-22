
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/work_order.dart';
import '../services/company_service.dart';

class WorkOrdersPage extends StatefulWidget {
  const WorkOrdersPage({super.key});

  @override
  State<WorkOrdersPage> createState() => _WorkOrdersPageState();
}

class _WorkOrdersPageState extends State<WorkOrdersPage> {
  late final Future<CompanyAccess?> _companyFuture;

  String? _companyId;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _ordersStream;

  final Color primary = const Color(0xFF3157D5);
  final Color dark = const Color(0xFF17233C);
  final Color muted = const Color(0xFF778198);

  @override
  void initState() {
    super.initState();
    _companyFuture = CompanyService.loadCurrentCompany();
  }

  void _initializeCompanyStream(CompanyAccess company) {
    if (_companyId == company.companyId && _ordersStream != null) {
      return;
    }

    _companyId = company.companyId;

    _ordersStream = FirebaseFirestore.instance
        .collection('companies')
        .doc(company.companyId)
        .collection('workOrders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  CollectionReference<Map<String, dynamic>> get _ordersCollection {
    final companyId = _companyId;

    if (companyId == null) {
      throw StateError('Yritystä ei ole valittu.');
    }

    return FirebaseFirestore.instance
        .collection('companies')
        .doc(companyId)
        .collection('workOrders');
  }

  Future<void> _addWorkOrder() async {
    try {
      final company = await _companyFuture;

      if (!mounted) return;

      if (company == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Yritystä ei löytynyt.')),
        );
        return;
      }

      _companyId = company.companyId;

      final result = await showDialog<WorkOrder>(
        context: context,
        builder: (context) => _WorkOrderDialog(
          companyId: company.companyId,
        ),
      );

      if (result == null || !mounted) return;

      await _ordersCollection.doc(result.id).set(result.toMap());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Työtehtävä tallennettu.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Työtehtävän tallentaminen epäonnistui: $error',
            ),
          ),
        );
      }
    }
  }

  Future<void> _editWorkOrder(WorkOrder order) async {
    try {
      final result = await showDialog<WorkOrder>(
        context: context,
        builder: (context) => _WorkOrderDialog(
          companyId: _companyId!,
          existingOrder: order,
        ),
      );

      if (result == null || !mounted) return;

      await _ordersCollection.doc(order.id).update(result.toMap());

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Työtehtävän muutokset tallennettu.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Työtehtävän muokkaaminen epäonnistui: $error',
          ),
        ),
      );
    }
  }

  Future<void> _deleteWorkOrder(WorkOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Poistetaanko työtehtävä?'),
          content: Text(
            'Haluatko varmasti poistaa työtehtävän '
            '"${order.title}"?\n\n'
            'Poistamista ei voi peruuttaa.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Peruuta'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD84343),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Poista'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _ordersCollection.doc(order.id).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Työtehtävä poistettu.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Työtehtävän poistaminen epäonnistui: $error',
          ),
        ),
      );
    }
  }

  Future<void> _changeStatus(
    WorkOrder order,
    WorkOrderStatus status,
  ) async {
    try {
      await _ordersCollection.doc(order.id).update({
        'status': status.name,
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tilan muuttaminen epäonnistui: $error'),
          ),
        );
      }
    }
  }

  void _handleMenuSelection(String value, WorkOrder order) {
    switch (value) {
      case 'open':
        _changeStatus(order, WorkOrderStatus.open);
        break;
      case 'inProgress':
        _changeStatus(order, WorkOrderStatus.inProgress);
        break;
      case 'completed':
        _changeStatus(order, WorkOrderStatus.completed);
        break;
      case 'delete':
        _deleteWorkOrder(order);
        break;
    }
  }

  String _statusText(WorkOrderStatus status) {
    switch (status) {
      case WorkOrderStatus.open:
        return 'Avoin';
      case WorkOrderStatus.inProgress:
        return 'Käynnissä';
      case WorkOrderStatus.completed:
        return 'Valmis';
    }
  }

  Color _statusColor(WorkOrderStatus status) {
    switch (status) {
      case WorkOrderStatus.open:
        return primary;
      case WorkOrderStatus.inProgress:
        return const Color(0xFFE39A32);
      case WorkOrderStatus.completed:
        return const Color(0xFF159C85);
    }
  }

  String _dateText(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day.$month.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: FutureBuilder<CompanyAccess?>(
        future: _companyFuture,
        builder: (context, companySnapshot) {
          if (companySnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (companySnapshot.hasError) {
            return _message(
              'Yrityksen tietojen lataaminen epäonnistui.\n'
              '${companySnapshot.error}',
            );
          }

          final company = companySnapshot.data;

          if (company == null) {
            return _message('Yritystä ei löytynyt.');
          }

          _initializeCompanyStream(company);

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _ordersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _message(
                  'Työtehtävien lataaminen epäonnistui.\n'
                  '${snapshot.error}',
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final orders = snapshot.data!.docs.map((document) {
                return WorkOrder.fromMap(
                  document.id,
                  document.data(),
                );
              }).toList();

              return _buildContent(
                orders,
                company.companyName,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addWorkOrder,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Uusi työ'),
      ),
    );
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: dark),
        ),
      ),
    );
  }

  Widget _buildContent(
    List<WorkOrder> orders,
    String companyName,
  ) {
    final openCount = orders
        .where((order) => order.status == WorkOrderStatus.open)
        .length;

    final progressCount = orders
        .where((order) => order.status == WorkOrderStatus.inProgress)
        .length;

    final overdueCount = orders
        .where((order) => order.isOverdue)
        .length;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Työtehtävät',
                    style: TextStyle(
                      color: dark,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    companyName,
                    style: TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Hallitse yrityksen huolto- ja tarkastustöitä.',
                    style: TextStyle(color: muted),
                  ),
                ],
              ),
            ),
            IconButton.filled(
              onPressed: _addWorkOrder,
              tooltip: 'Uusi työtehtävä',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: _statCard(
                'Avoimet',
                openCount.toString(),
                Icons.assignment_outlined,
                primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Käynnissä',
                progressCount.toString(),
                Icons.engineering,
                const Color(0xFFE39A32),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard(
                'Myöhässä',
                overdueCount.toString(),
                Icons.warning_amber_rounded,
                const Color(0xFFE36A55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Kaikki työtehtävät',
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${orders.length} kpl',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (orders.isEmpty)
          _emptyState()
        else
          ...orders.map(_orderCard),
      ],
    );
  }

  Widget _statCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECEEF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: dark,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 48,
            color: primary,
          ),
          const SizedBox(height: 15),
          Text(
            'Ei vielä työtehtäviä',
            style: TextStyle(
              color: dark,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Luo ensimmäinen työtehtävä painamalla Uusi työ.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  Widget _orderCard(WorkOrder order) {
    final color = order.isOverdue
        ? const Color(0xFFE36A55)
        : _statusColor(order.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.title,
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Muokkaa työtehtävää',
                visualDensity: VisualDensity.compact,
                onPressed: () => _editWorkOrder(order),
                icon: Icon(
                  Icons.edit_outlined,
                  color: primary,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Työtehtävän toiminnot',
                onSelected: (value) {
                  _handleMenuSelection(value, order);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'open',
                    child: Text('Avoin'),
                  ),
                  const PopupMenuItem(
                    value: 'inProgress',
                    child: Text('Käynnissä'),
                  ),
                  const PopupMenuItem(
                    value: 'completed',
                    child: Text('Valmis'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          color: Color(0xFFD84343),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Poista työtehtävä',
                          style: TextStyle(
                            color: Color(0xFFD84343),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                child: Icon(Icons.more_vert, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.location,
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                    if (order.locationAddress.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        order.locationAddress,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                    if (order.locationDescription.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        order.locationDescription,
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (order.description.isNotEmpty) ...[
            const SizedBox(height: 9),
            Text(
              order.description,
              style: TextStyle(color: dark, fontSize: 13),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: color,
              ),
              const SizedBox(width: 5),
              Text(
                'Määräpäivä ${_dateText(order.dueDate)}',
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.isOverdue
                      ? 'Myöhässä'
                      : _statusText(order.status),
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkOrderDialog extends StatefulWidget {
  const _WorkOrderDialog({
    required this.companyId,
    this.existingOrder,
  });

  final String companyId;
  final WorkOrder? existingOrder;

  @override
  State<_WorkOrderDialog> createState() => _WorkOrderDialogState();
}

class _WorkOrderDialogState extends State<_WorkOrderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedLocationId;
  String? _selectedLocationName;
  String _selectedAddress = '';
  String _selectedLocationDescription = '';

  bool _titleManuallyEdited = false;

  late DateTime _dueDate;

  bool get _isEditing => widget.existingOrder != null;

  CollectionReference<Map<String, dynamic>> get _locationsCollection {
    return FirebaseFirestore.instance
        .collection('companies')
        .doc(widget.companyId)
        .collection('locations');
  }

  @override
  void initState() {
    super.initState();

    final order = widget.existingOrder;

    if (order != null) {
      _titleController.text = order.title;
      _descriptionController.text = order.description;
      _selectedLocationName = order.location;
      _selectedAddress = order.locationAddress;
      _selectedLocationDescription = order.locationDescription;
      _dueDate = order.dueDate;
      _titleManuallyEdited = true;
    } else {
      _dueDate = DateTime.now().add(const Duration(days: 7));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingLocation(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> locations,
  ) async {
    if (!_isEditing || _selectedLocationId != null) return;

    final order = widget.existingOrder!;

    for (final document in locations) {
      final data = document.data();

      if ((data['name'] as String? ?? '') == order.location) {
        if (!mounted) return;

        setState(() {
          _selectedLocationId = document.id;
          _selectedLocationName = data['name'] as String? ?? '';
          _selectedAddress = data['address'] as String? ?? '';
          _selectedLocationDescription =
              data['description'] as String? ?? '';
        });

        return;
      }
    }
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selected != null && mounted) {
      setState(() {
        _dueDate = selected;
      });
    }
  }

  Future<void> _selectLocation(String? documentId) async {
    if (documentId == null) return;

    try {
      final document = await _locationsCollection.doc(documentId).get();

      if (!mounted) return;

      if (!document.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Valittua kohdetta ei enää löydy.'),
          ),
        );
        return;
      }

      final data = document.data() ?? {};
      final name = data['name'] as String? ?? '';

      if (name.isEmpty) return;

      setState(() {
        _selectedLocationId = document.id;
        _selectedLocationName = name;
        _selectedAddress = data['address'] as String? ?? '';
        _selectedLocationDescription =
            data['description'] as String? ?? '';

        if (!_titleManuallyEdited) {
          _titleController.text = name;
        }
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kohteen tietojen haku epäonnistui: $error'),
        ),
      );
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final locationName = _selectedLocationName;

    if (_selectedLocationId == null ||
        locationName == null ||
        locationName.isEmpty) {
      return;
    }

    final existing = widget.existingOrder;
    final now = DateTime.now();

    final order = WorkOrder(
      id: existing?.id ?? now.microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      location: locationName,
      locationAddress: _selectedAddress,
      locationDescription: _selectedLocationDescription,
      description: _descriptionController.text.trim(),
      dueDate: _dueDate,
      createdAt: existing?.createdAt ?? now,
      status: existing?.status ?? WorkOrderStatus.open,
    );

    Navigator.of(context).pop(order);
  }

  String _dateText(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  Widget _locationSelector() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _locationsCollection.orderBy('name').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Text(
            'Kohteiden lataaminen epäonnistui: ${snapshot.error}',
            style: const TextStyle(color: Colors.red),
          );
        }

        final locations = snapshot.data?.docs ?? [];

        if (locations.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Yritykselle ei ole vielä lisätty kohteita. '
              'Lisää ensin kohde Kohteet-valikosta.',
            ),
          );
        }

        if (_isEditing && _selectedLocationId == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _loadExistingLocation(locations);
            }
          });
        }

        final selected = locations.any(
          (document) => document.id == _selectedLocationId,
        )
            ? _selectedLocationId
            : null;

        return DropdownButtonFormField<String>(
          key: ValueKey(_selectedLocationId),
          initialValue: selected,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Valitse kohde *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
          hint: const Text('Valitse tallennettu kohde'),
          items: locations.map((document) {
            final data = document.data();
            final name = data['name'] as String? ?? '';

            return DropdownMenuItem<String>(
              value: document.id,
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _selectLocation,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Valitse kohde listalta.';
            }
            return null;
          },
        );
      },
    );
  }

  Widget _selectedLocationDetails() {
    if (_selectedLocationId == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F3FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Valitun kohteen tiedot',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          if (_selectedAddress.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 17),
                const SizedBox(width: 6),
                Expanded(child: Text(_selectedAddress)),
              ],
            ),
          ],
          if (_selectedLocationDescription.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 17),
                const SizedBox(width: 6),
                Expanded(child: Text(_selectedLocationDescription)),
              ],
            ),
          ],
          if (_selectedAddress.isEmpty &&
              _selectedLocationDescription.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Kohteelle ei ole lisätty osoitetta tai lisätietoja.',
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing ? 'Muokkaa työtehtävää' : 'Uusi työtehtävä',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _locationSelector(),
              const SizedBox(height: 12),
              _selectedLocationDetails(),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Työn nimi *',
                  hintText: 'Täyttyy automaattisesti kohteen nimellä',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) {
                  _titleManuallyEdited = true;
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Anna työtehtävän nimi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Työn kuvaus',
                  hintText: 'Lisätiedot työstä...',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _selectDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  'Määräpäivä: ${_dateText(_dueDate)}',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Peruuta'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(
            _isEditing ? 'Tallenna muutokset' : 'Tallenna työ',
          ),
        ),
      ],
    );
  }
}
