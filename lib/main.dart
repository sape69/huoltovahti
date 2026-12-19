
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/work_orders_page.dart';
import 'services/auth_service.dart';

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
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Kirjautumistilan tarkistaminen epäonnistui.'),
            ),
          );
        }

        if (snapshot.data == null) {
          return const LoginPage();
        }

        return const MainPage();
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

  String t(String fi, String en) => english ? en : fi;

  final Color primary = const Color(0xFF3157D5);
  final Color dark = const Color(0xFF17233C);
  final Color muted = const Color(0xFF778198);

  final List<Map<String, dynamic>> tasks = [
    {
      'title': 'Ilmanvaihdon tarkastus',
      'location': 'Kiinteistö A',
      'date': 'Tänään',
      'status': 'pending',
      'icon': Icons.air,
    },
    {
      'title': 'Palovaroittimien tarkastus',
      'location': 'Toimisto B',
      'date': 'Huomenna',
      'status': 'pending',
      'icon': Icons.sensors,
    },
    {
      'title': 'Laitteen määräaikaishuolto',
      'location': 'Kohde C',
      'date': 'Myöhässä',
      'status': 'late',
      'icon': Icons.build,
    },
  ];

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
              t('Ilmoitukset tulevat myöhemmin.', 'Notifications coming soon.'),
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

  Widget dashboard() {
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
          t(
            'Tässä yrityksesi huoltotilanne.',
            'Here is your maintenance overview.',
          ),
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: statisticCard(
                t('Avoimet työt', 'Open jobs'),
                '8',
                Icons.assignment_outlined,
                const Color(0xFF3157D5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: statisticCard(
                t('Myöhässä', 'Overdue'),
                '2',
                Icons.warning_amber_rounded,
                const Color(0xFFE36A55),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: statisticCard(
                t('Kohteet', 'Locations'),
                '12',
                Icons.location_on_outlined,
                const Color(0xFF159C85),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: statisticCard(
                t('Laitteet', 'Equipment'),
                '48',
                Icons.precision_manufacturing_outlined,
                const Color(0xFF9363D8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            sectionTitle(t('Seuraavat huollot', 'Upcoming maintenance')),
            TextButton(
              onPressed: () => setState(() => selectedIndex = 1),
              child: Text(t('Kaikki', 'See all')),
            ),
          ],
        ),
        ...tasks.map((task) => taskCard(task)),
        const SizedBox(height: 24),
        sectionTitle(t('Pikatoiminnot', 'Quick actions')),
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
                () => showMessage(
                  t(
                    'Kohteen luonti lisätään seuraavassa vaiheessa.',
                    'Location creation will be added next.',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: quickAction(
                Icons.description_outlined,
                t('Raportti', 'Report'),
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

  Widget statisticCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFECEEF4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 15),
          Text(
            value,
            style: TextStyle(
              color: dark,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );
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

  Widget taskCard(Map<String, dynamic> task) {
    final bool late = task['status'] == 'late';
    final Color color = late ? Colors.red : primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFECEEF4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(task['icon'], color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['title'],
                  style: TextStyle(
                    color: dark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  task['location'],
                  style: TextStyle(color: muted, fontSize: 11),
                ),
                const SizedBox(height: 5),
                Text(
                  task['date'],
                  style: TextStyle(
                    color: late ? Colors.red : primary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: muted),
        ],
      ),
    );
  }

  Widget quickAction(IconData icon, String title, VoidCallback action) {
    return InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 19, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFECEEF4)),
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
    return simplePage(
      t('Kohteet', 'Locations'),
      t('Yrityksen huoltokohteet.', 'Company maintenance locations.'),
      Icons.location_on,
      t('Ei vielä kohteita', 'No locations yet'),
      t(
        'Lisää ensimmäinen kohde myöhemmin.',
        'Add your first location soon.',
      ),
    );
  }

  Widget equipment() {
    return simplePage(
      t('Laitteet', 'Equipment'),
      t('Kaikki huollettavat laitteet.', 'All maintained equipment.'),
      Icons.precision_manufacturing,
      t('Ei vielä laitteita', 'No equipment yet'),
      t(
        'Lisää ensimmäinen laite myöhemmin.',
        'Add your first equipment soon.',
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
