import 'package:material_ui/material_ui.dart';

import 'lodge_store.dart';
import 'lodge_widgets.dart';

class GuestPage extends StatelessWidget {
  const GuestPage({super.key});

  Future<void> _showAddGuest(BuildContext context) async {
    final guest = await showDialog<GuestRecord>(
      context: context,
      builder: (_) => const _AddGuestDialog(),
    );
    if (guest != null) LodgeStore.instance.addGuest(guest.name, 'N/A');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'guest-add-fab',
        onPressed: () => _showAddGuest(context),
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Guest'),
      ),
      body: AnimatedBuilder(
        animation: LodgeStore.instance,
        builder: (context, _) {
          final guests = LodgeStore.instance.guests;
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: guests.isEmpty ? 2 : guests.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const LodgeBanner(
                  title: 'Guest directory',
                  subtitle:
                      'Guest names and stay times, together in one place.',
                  icon: Icons.people_alt_rounded,
                );
              }
              if (guests.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('No guests yet. Add a guest to get started.'),
                );
              }
              final guest = guests[index - 1];
              final activeRoom = LodgeStore.instance.roomForGuest(guest.id);
              final previousStay = guest.stays.isEmpty
                  ? null
                  : guest.stays.first;
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCEBFA)),
                ),
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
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
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      activeRoom == null
                          ? previousStay == null
                                ? 'No active stay'
                                : 'Last stay ${previousStay.roomName} · ${formatStayDuration(previousStay.durationMinutes)}\n'
                                      'Check in ${_formatDateTime(context, previousStay.checkedInAt)} · '
                                      'Check out ${_formatDateTime(context, previousStay.checkedOutAt)}'
                          : 'Staying in ${activeRoom.name} · ${activeRoom.stayDurationLabel}\n'
                                'Check in ${activeRoom.checkedInAt == null ? '—' : _formatDateTime(context, activeRoom.checkedInAt!)} · '
                                'Check out ${activeRoom.checkOutAt == null ? 'not scheduled' : _formatDateTime(context, activeRoom.checkOutAt!)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => GuestDetailPage(guestId: guest.id),
                        ),
                      );
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFF718096),
                        ),
                        IconButton(
                          tooltip: 'Delete guest',
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: const Color(0xFF1976D2),
                          onPressed: () => _confirmDeleteGuest(context, guest),
                        ),
                      ],
                    ),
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

class GuestDetailPage extends StatelessWidget {
  const GuestDetailPage({super.key, required this.guestId});

  final int guestId;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: LodgeStore.instance,
      builder: (context, _) {
        GuestRecord? guest;
        for (final record in LodgeStore.instance.guests) {
          if (record.id == guestId) {
            guest = record;
            break;
          }
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF5F9FF),
          appBar: AppBar(
            title: const Text('Guest details'),
            foregroundColor: Colors.white,
            flexibleSpace: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1266C5), Color(0xFF08A884)],
                ),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Delete guest',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: guest == null
                    ? null
                    : () => _confirmDeleteGuest(
                        context,
                        guest!,
                        closeAfterDelete: true,
                      ),
              ),
            ],
          ),
          body: guest == null
              ? const Center(child: Text('This guest is no longer available.'))
              : _GuestDetailsContent(
                  guest: guest,
                  room: LodgeStore.instance.roomForGuest(guest.id),
                ),
        );
      },
    );
  }
}

Future<void> _confirmDeleteGuest(
  BuildContext context,
  GuestRecord guest, {
  bool closeAfterDelete = false,
}) async {
  final shouldDelete = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete guest?'),
      content: Text('Delete ${guest.name} and their saved guest stay details?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (shouldDelete == true) {
    LodgeStore.instance.deleteGuest(guest.id);
    if (closeAfterDelete && context.mounted) Navigator.pop(context);
  }
}

class _GuestDetailsContent extends StatelessWidget {
  const _GuestDetailsContent({required this.guest, required this.room});

  final GuestRecord guest;
  final RoomRecord? room;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1266C5), Color(0xFF08A884)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x261565C0),
                blurRadius: 16,
                offset: Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: Text(
                  guest.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF1976D2),
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room == null ? 'GUEST PROFILE' : 'CURRENTLY STAYING',
                      style: const TextStyle(
                        color: Color(0xFFD7E9FF),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      guest.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          room == null
                              ? Icons.person_outline_rounded
                              : Icons.meeting_room_outlined,
                          size: 15,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            room?.name ?? 'Registered guest',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (room != null || guest.stays.isNotEmpty) ...[
          const SizedBox(height: 16),
          _DetailsSection(
            title:
                'Check-in history (${guest.stays.length + (room == null ? 0 : 1)})',
            icon: Icons.history_rounded,
            child: Column(
              children:
                  guest.stays
                      .map<Widget>(
                        (stay) => Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2F8FC),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stay.roomName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'Check in: ${_formatDateTime(context, stay.checkedInAt)}',
                              ),
                              Text(
                                'Scheduled checkout: ${stay.scheduledCheckOutAt == null ? '—' : _formatDateTime(context, stay.scheduledCheckOutAt!)}',
                              ),
                              Text(
                                'Check out: ${_formatDateTime(context, stay.checkedOutAt)}',
                              ),
                              Text(
                                'Stay duration: ${formatStayDuration(stay.durationMinutes)}',
                              ),
                              Text(
                                'Room charge: ${formatCurrency(stay.roomChargeCents)}',
                              ),
                              Text(
                                'Payments received: ${formatCurrency(stay.paymentsReceivedCents)}',
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList()
                    ..insertAll(
                      0,
                      room == null
                          ? const <Widget>[]
                          : [_ActiveRoomDetails(room: room!)],
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF1976D2)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ActiveRoomDetails extends StatelessWidget {
  const _ActiveRoomDetails({required this.room});

  final RoomRecord room;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                room.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Occupied',
                style: TextStyle(
                  color: Color(0xFF9A6700),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _RoomMetric(
              label: 'CHECKED IN',
              value: room.checkedInAt == null
                  ? 'Not recorded'
                  : _formatDateTime(context, room.checkedInAt!),
            ),
            _RoomMetric(label: 'STAY LENGTH', value: room.stayDurationLabel),
          ],
        ),
        if (room.checkOutAt != null) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3FF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFD5E7FC)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  color: Color(0xFF1976D2),
                  size: 23,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CHECK OUT',
                        style: TextStyle(
                          color: Color(0xFF526477),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _formatDateTime(context, room.checkOutAt!),
                        style: const TextStyle(
                          color: Color(0xFF1565C0),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _RoomMetric extends StatelessWidget {
  const _RoomMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 140, maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F9FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF6B7A90),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

String _formatDateTime(BuildContext context, DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} at ${TimeOfDay.fromDateTime(value).format(context)}';

class _AddGuestDialog extends StatefulWidget {
  const _AddGuestDialog();

  @override
  State<_AddGuestDialog> createState() => _AddGuestDialogState();
}

class _AddGuestDialogState extends State<_AddGuestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      GuestRecord(id: 0, name: _nameController.text.trim(), phone: 'N/A'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Guest'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Guest name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a guest name.'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Add Guest')),
      ],
    );
  }
}
