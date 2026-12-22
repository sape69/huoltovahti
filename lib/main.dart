
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'models/work_order.dart';
import 'pages/login_page.dart';
import 'pages/join_requests_page.dart';
import 'pages/work_orders_page.dart';
import 'pages/locations_page.dart';
import 'services/auth_service.dart';
import 'services/company_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const HuoltoVahtiApp());
}

class HuoltoVahtiApp extends StatelessWidget {
  const HuoltoVahtiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HuoltoVahti',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3157D5),
          primary: const Color(0xFF3157D5),
        ),
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.authStateChanges,
      initialData: AuthService.currentUser,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting &&
            !authSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authSnapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Kirjautumistilan tarkistaminen epäonnistui.'),
            ),
          );
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const LoginPage();
        }

        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('companies')
              .doc(CompanyService.demoCompanyId)
              .collection('members')
              .doc(user.uid)
              .get(),
          builder: (context, memberSnapshot) {
            if (memberSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (memberSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Yritysjäsenyyden tarkistaminen epäonnistui. '
                      '${memberSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }

            if (memberSnapshot.data?.exists == true) {
              return const MainPage();
            }

            return const JoinRequestsPage();
          },
        );
      },
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int selectedIndex = 0;
  bool english = false;
  bool signingOut = false;

  late final Future<CompanyAccess?> _companyFuture;

  String t(String fi, String en) => english ? en : fi;

  final Color primary = const Color(0xFF3157D5);
  final Color dark = const Color(0xFF17233C);
  final Color muted = const Color(0xFF778198);

  @override
  void initState() {
    super.initState();
    _companyFuture = CompanyService.loadCurrentCompany();
  }

  List<String> get pageTitles => [
        t('Yleiskatsaus', 'Dashboard'),
        t('Työtehtävät', 'Work orders'),
        t('Kohteet', 'Locations'),
        t('Laitteet', 'Equipment'),
        t('Raportit', 'Reports'),
      ];

  Future<void> _signOut() async {
    if (signingOut) return;

    setState(() => signingOut = true);

    try {
      await AuthService.signOut();
    } catch (_) {
      if (mounted) {
        showMessage(
          t(
            'Uloskirjautuminen epäonnistui.',
            'Sign out failed.',
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => signingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.handyman_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'HuoltoVahti',
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  t('Yrityksen huoltohallinta', 'Business maintenance'),
                  style: TextStyle(color: muted, fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: t('Vaihda kieli', 'Change language'),
            onPressed: () {
              setState(() => english = !english);
            },
            icon: const Icon(Icons.language),
          ),
          IconButton(
            onPressed: () => showMessage(
              t(
                'Ilmoitukset tulevat myöhemmin.',
                'Notifications coming soon.',
              ),
            ),
            icon: const Icon(Icons.notifications_none),
          ),
          PopupMenuButton<String>(
            tooltip: t('Tili', 'Account'),
            onSelected: (value) {
              if (value == 'signout') {
                _signOut();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'signout',
                child: Row(
                  children: [
                    const Icon(Icons.logout),
                    const SizedBox(width: 10),
                    Text(t('Kirjaudu ulos', 'Sign out')),
                  ],
                ),
              ),
            ],
            icon: const Icon(Icons.account_circle_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: [
          dashboard(),
          const WorkOrdersPage(),
          locations(),
          equipment(),
          reports(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        backgroundColor: Colors.white,
        indicatorColor: primary.withValues(alpha: 0.12),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: t('Koti', 'Home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment),
            label: t('Työt', 'Jobs'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.location_on_outlined),
            selectedIcon: const Icon(Icons.location_on),
            label: t('Kohteet', 'Sites'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.precision_manufacturing_outlined),
            selectedIcon: const Icon(Icons.precision_manufacturing),
            label: t('Laitteet', 'Assets'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.description_outlined),
            selectedIcon: const Icon(Icons.description),
            label: t('Raportit', 'Reports'),
          ),
        ],
      ),
    );
  }

  // ETUSIVU: reaaliaikaiset tiedot Firestoresta.

  Widget dashboard() {
    return FutureBuilder<CompanyAccess?>(
      future: _companyFuture,
      builder: (context, companySnapshot) {
        if (companySnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (companySnapshot.hasError) {
          return _dashboardMessage(
            t(
              'Yrityksen tietojen lataaminen epäonnistui.',
              'Could not load company information.',
            ),
            companySnapshot.error.toString(),
          );
        }

        final company = companySnapshot.data;

        if (company == null) {
          return _dashboardMessage(
            t('Yritystä ei löytynyt.', 'Company not found.'),
            t(
              'Kirjautuneella käyttäjällä ei ole yritysjäsenyyttä.',
              'The signed-in user has no company membership.',
            ),
          );
        }

        final ordersStream = FirebaseFirestore.instance
            .collection('companies')
            .doc(company.companyId)
            .collection('workOrders')
            .snapshots();

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ordersStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _dashboardMessage(
                t(
                  'Työtehtävien lataaminen epäonnistui.',
                  'Could not load work orders.',
                ),
                snapshot.error.toString(),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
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

            orders.sort(
              (a, b) => b.createdAt.compareTo(a.createdAt),
            );

            return _dashboardContent(
              company.companyName,
              orders,
            );
          },
        );
      },
    );
  }

  Widget _dashboardContent(
    String companyName,
    List<WorkOrder> orders,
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

    final recentOrders = orders.take(3).toList();

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(
          t('Hyvää päivää!', 'Good day!'),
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
          t(
            'Tässä yrityksesi ajantasainen huoltotilanne.',
            'Here is your current maintenance overview.',
          ),
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _statCard(
                t('Avoimet', 'Open'),
                openCount.toString(),
                Icons.assignment_outlined,
                primary,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statCard(
                t('Käynnissä', 'In progress'),
                progressCount.toString(),
                Icons.engineering,
                const Color(0xFFE39A32),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: _statCard(
                t('Myöhässä', 'Overdue'),
                overdueCount.toString(),
                Icons.warning_amber_rounded,
                const Color(0xFFE36A55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 27),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t('Viimeisimmät työtehtävät', 'Recent work orders'),
              style: TextStyle(
                color: dark,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() => selectedIndex = 1);
              },
              child: Text(t('Kaikki', 'All')),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (recentOrders.isEmpty)
          _emptyDashboardOrders()
        else
          ...recentOrders.map(_recentOrderCard),
        const SizedBox(height: 25),
        Text(
          t('Pikatoiminnot', 'Quick actions'),
          style: TextStyle(
            color: dark,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: quickAction(
                Icons.add_task,
                t('Uusi työ', 'New job'),
                () => setState(() => selectedIndex = 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: quickAction(
                Icons.qr_code_scanner,
                t('Skannaa QR', 'Scan QR'),
                () => showMessage(
                  t(
                    'QR-skannaus lisätään seuraavassa vaiheessa.',
                    'QR scanning will be added next.',
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: quickAction(
                Icons.add_location_alt_outlined,
                t('Uusi kohde', 'New location'),
                () => setState(() => selectedIndex = 2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: quickAction(
                Icons.description_outlined,
                t('Raportit', 'Reports'),
                () => setState(() => selectedIndex = 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Center(
          child: Text(
            'HuoltoVahti 0.1.0',
            style: TextStyle(color: muted, fontSize: 11),
          ),
        ),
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
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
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
            style: TextStyle(
              color: muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentOrderCard(WorkOrder order) {
    final overdue = order.isOverdue;

    final Color statusColor = overdue
        ? const Color(0xFFE36A55)
        : order.status == WorkOrderStatus.completed
            ? const Color(0xFF159C85)
            : order.status == WorkOrderStatus.inProgress
                ? const Color(0xFFE39A32)
                : primary;

    final String statusText = overdue
        ? t('Myöhässä', 'Overdue')
        : order.status == WorkOrderStatus.completed
            ? t('Valmis', 'Completed')
            : order.status == WorkOrderStatus.inProgress
                ? t('Käynnissä', 'In progress')
                : t('Avoin', 'Open');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.assignment_outlined,
              color: statusColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  order.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${t('Määräpäivä', 'Due date')}: ${_dateText(order.dueDate)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyDashboardOrders() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFECEEF4),
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 42,
            color: primary,
          ),
          const SizedBox(height: 12),
          Text(
            t('Ei vielä työtehtäviä', 'No work orders yet'),
            style: TextStyle(
              color: dark,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            t(
              'Luodut työtehtävät näkyvät tässä automaattisesti.',
              'Created work orders will appear here automatically.',
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _dashboardMessage(String title, String details) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Color(0xFFE36A55),
              size: 42,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              details,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateText(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  Widget sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: dark,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget quickAction(
    IconData icon,
    String title,
    VoidCallback action,
  ) {
    return InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 19,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFECEEF4),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: primary, size: 27),
            const SizedBox(height: 9),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: dark,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget locations() {
    return const LocationsPage();
  }

  Widget equipment() {
    return simplePage(
      t('Laitteet', 'Equipment'),
      t(
        'Kaikki huollettavat laitteet.',
        'All maintained equipment.',
      ),
      Icons.precision_manufacturing,
      t('Ei vielä laitteita', 'No equipment yet'),
      t(
        'Laitteiden tiedot lisätään tähän myöhemmin.',
        'Equipment information will appear here later.',
      ),
    );
  }

  Widget reports() {
    return simplePage(
      t('Raportit', 'Reports'),
      t(
        'Huoltojen ja tarkastusten raportit.',
        'Maintenance and inspection reports.',
      ),
      Icons.description,
      t('Raportteja ei vielä ole', 'No reports yet'),
      t(
        'Valmiit työraportit näkyvät täällä.',
        'Completed work reports will appear here.',
      ),
    );
  }

  Widget simplePage(
    String title,
    String subtitle,
    IconData icon,
    String emptyTitle,
    String emptyText,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          title,
          style: TextStyle(
            color: dark,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        Text(subtitle, style: TextStyle(color: muted)),
        const SizedBox(height: 35),
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(icon, size: 48, color: primary),
              const SizedBox(height: 17),
              Text(
                emptyTitle,
                style: TextStyle(
                  color: dark,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                emptyText,
                textAlign: TextAlign.center,
                style: TextStyle(color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
