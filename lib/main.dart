import 'package:material_ui/material_ui.dart';

import 'guest.dart';
import 'history.dart';
import 'lodge_store.dart';
import 'payment.dart';
import 'room.dart';
import 'walkin.dart';

final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LodgeStore.instance.load();
  runApp(const LodgeApp());
}

class LodgeApp extends StatelessWidget {
  const LodgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _scaffoldMessengerKey,
      title: 'CBJ Lodge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087E8B),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF1F7FB),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFDCEAF3)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD6E5EF)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFDDF5EF),
          height: 66,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 10,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w800
                  : FontWeight.w500,
            ),
          ),
        ),
      ),
      home: const LodgeHome(),
    );
  }
}

class LodgeHome extends StatefulWidget {
  const LodgeHome({super.key});

  @override
  State<LodgeHome> createState() => _LodgeHomeState();
}

class _LodgeHomeState extends State<LodgeHome> {
  int _selectedIndex = 0;

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final titles = const [
      'Dashboard',
      'Guest',
      'Room',
      'Walk-in',
      'Payment',
      'History',
    ];

    final sidebar = LodgeSidebar(
      selectedIndex: _selectedIndex,
      onSelect: _selectPage,
    );

    return Scaffold(
      drawer: isWide ? null : sidebar,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              onDestinationSelected: _selectPage,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline_rounded),
                  selectedIcon: Icon(Icons.people_rounded),
                  label: 'Guests',
                ),
                NavigationDestination(
                  icon: Icon(Icons.meeting_room_outlined),
                  selectedIcon: Icon(Icons.meeting_room_rounded),
                  label: 'Rooms',
                ),
                NavigationDestination(
                  icon: Icon(Icons.login_outlined),
                  selectedIcon: Icon(Icons.login_rounded),
                  label: 'Check in',
                ),
                NavigationDestination(
                  icon: Icon(Icons.payments_outlined),
                  selectedIcon: Icon(Icons.payments_rounded),
                  label: 'Payments',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_rounded),
                  label: 'History',
                ),
              ],
            ),
      body: Row(
        children: [
          if (isWide) sidebar,
          Expanded(
            child: Column(
              children: [
                AppBar(
                  title: Text(titles[_selectedIndex]),
                  foregroundColor: Colors.white,
                  flexibleSpace: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1266C5), Color(0xFF08A884)],
                      ),
                    ),
                  ),
                  automaticallyImplyLeading: !isWide,
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      DashboardPage(onNavigate: _selectPage),
                      const GuestPage(),
                      const RoomPage(),
                      const WalkInPage(),
                      const PaymentPage(),
                      const HistoryPage(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LodgeSidebar extends StatelessWidget {
  const LodgeSidebar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1266C5), Color(0xFF087E8B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 24, 18, 30),
              child: Row(
                children: [
                  Icon(Icons.bed_rounded, color: Colors.white, size: 30),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'CBJ Lodge',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _SidebarItem(
              icon: Icons.dashboard_rounded,
              label: 'Dashboard',
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
            _SidebarItem(
              icon: Icons.people_alt_rounded,
              label: 'Guest',
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
            _SidebarItem(
              icon: Icons.meeting_room_rounded,
              label: 'Room',
              selected: selectedIndex == 2,
              onTap: () => onSelect(2),
            ),
            _SidebarItem(
              icon: Icons.login_rounded,
              label: 'Walk-in',
              selected: selectedIndex == 3,
              onTap: () => onSelect(3),
            ),
            _SidebarItem(
              icon: Icons.payments_rounded,
              label: 'Payment',
              selected: selectedIndex == 4,
              onTap: () => onSelect(4),
            ),
            _SidebarItem(
              icon: Icons.history_rounded,
              label: 'History',
              selected: selectedIndex == 5,
              onTap: () => onSelect(5),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected ? const Color(0xFF1565C0) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 21),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LodgeStore.instance,
      builder: (context, _) {
        final store = LodgeStore.instance;
        final rooms = store.rooms;
        final vacant = rooms.where((room) => room.status == 'Vacant').length;
        final occupied = rooms
            .where((room) => room.status == 'Occupied')
            .length;
        final occupancy = rooms.isEmpty ? 0.0 : occupied / rooms.length;
        final today = DateTime.now();
        final todayReceived = store.totalPaymentsForDay(today);
        final overallReceived = store.payments.fold<int>(
          0,
          (total, payment) => total + payment.amountReceivedCents,
        );
        final dateLabel =
            '${_weekday(today.weekday)}, ${_month(today.month)} ${today.day}, ${today.year}';

        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1266C5), Color(0xFF08A884)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 520;
                  final intro = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: const TextStyle(
                          color: Color(0xFFDCEBFA),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Welcome to CBJ Lodge',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Here is what is happening at your lodge today.',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  );
                  final addRoom = FilledButton.icon(
                    onPressed: () => widget.onNavigate(3),
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Walk-in guest'),
                    style: FilledButton.styleFrom(
                      foregroundColor: const Color(0xFF1565C0),
                      backgroundColor: Colors.white,
                    ),
                  );

                  if (narrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [intro, const SizedBox(height: 18), addRoom],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: intro),
                      const SizedBox(width: 16),
                      addRoom,
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 800
                    ? 3
                    : constraints.maxWidth >= 520
                    ? 2
                    : 1;
                const gap = 12.0;
                final width =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Total rooms',
                        value: '${rooms.length}',
                        icon: Icons.meeting_room_rounded,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Occupied',
                        value: '$occupied',
                        icon: Icons.bed_rounded,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Vacant',
                        value: '$vacant',
                        icon: Icons.check_circle_rounded,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Guests',
                        value: '${store.guests.length}',
                        icon: Icons.people_alt_rounded,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Paid today',
                        value: formatCurrency(todayReceived),
                        icon: Icons.today_rounded,
                      ),
                    ),
                    SizedBox(
                      width: width,
                      child: _StatCard(
                        title: 'Total received',
                        value: formatCurrency(overallReceived),
                        icon: Icons.account_balance_wallet_rounded,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final stacked = constraints.maxWidth < 700;
                final occupancyCard = _OccupancyCard(
                  occupied: occupied,
                  vacant: vacant,
                  occupancy: occupancy,
                  onViewRooms: () => widget.onNavigate(2),
                );
                final roomsCard = _RoomOverviewCard(
                  rooms: rooms.reversed.take(4).toList(),
                  onViewAll: () => widget.onNavigate(2),
                );
                if (stacked) {
                  return Column(
                    children: [
                      occupancyCard,
                      const SizedBox(height: 14),
                      roomsCard,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: occupancyCard),
                    const SizedBox(width: 14),
                    Expanded(child: roomsCard),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            _RecentGuestsCard(
              guests: store.guests.take(3).toList(),
              onViewAll: () => widget.onNavigate(1),
            ),
          ],
        );
      },
    );
  }

  String _weekday(int weekday) => const [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ][weekday - 1];

  String _month(int month) => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][month - 1];
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF1976D2)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Color(0xFF1565C0),
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(title, style: const TextStyle(color: Color(0xFF6B7A90))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.child,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _OccupancyCard extends StatelessWidget {
  const _OccupancyCard({
    required this.occupied,
    required this.vacant,
    required this.occupancy,
    required this.onViewRooms,
  });

  final int occupied;
  final int vacant;
  final double occupancy;
  final VoidCallback onViewRooms;

  @override
  Widget build(BuildContext context) {
    return _DashboardPanel(
      title: 'Occupancy overview',
      actionLabel: 'Rooms',
      onAction: onViewRooms,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(occupancy * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFF1565C0),
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 7),
                child: Text(
                  'occupancy',
                  style: TextStyle(color: Color(0xFF6B7A90)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: occupancy,
              minHeight: 10,
              backgroundColor: const Color(0xFFEAF3FF),
              color: const Color(0xFF1976D2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _LegendDot(label: 'Occupied', count: occupied),
              ),
              Expanded(
                child: _LegendDot(label: 'Vacant', count: vacant),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.circle, size: 10, color: Color(0xFF1976D2)),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            '$label ($count)',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF526477)),
          ),
        ),
      ],
    );
  }
}

class _RoomOverviewCard extends StatelessWidget {
  const _RoomOverviewCard({required this.rooms, required this.onViewAll});

  final List<RoomRecord> rooms;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return _DashboardPanel(
      title: 'Room overview',
      actionLabel: 'View all',
      onAction: onViewAll,
      child: rooms.isEmpty
          ? const Text('No rooms have been added.')
          : Column(
              children: rooms
                  .map(
                    (room) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.meeting_room_outlined,
                            color: Color(0xFF1976D2),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              room.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _DashboardStatusPill(status: room.status),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class _RecentGuestsCard extends StatelessWidget {
  const _RecentGuestsCard({required this.guests, required this.onViewAll});

  final List<GuestRecord> guests;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return _DashboardPanel(
      title: 'Guests',
      actionLabel: 'Manage guests',
      onAction: onViewAll,
      child: guests.isEmpty
          ? const Text('No guests have been added yet.')
          : Wrap(
              spacing: 12,
              runSpacing: 12,
              children: guests.map((guest) {
                return SizedBox(
                  width: 240,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFEAF3FF),
                      child: Text(
                        guest.name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF1976D2),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      guest.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Guest profile',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _DashboardStatusPill extends StatelessWidget {
  const _DashboardStatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final occupied = status == 'Occupied';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: occupied ? const Color(0xFFFFF3CD) : const Color(0xFFE8F5E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: occupied ? const Color(0xFF9A6700) : const Color(0xFF2E7D32),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
