import 'package:material_ui/material_ui.dart';

import 'lodge_store.dart';
import 'lodge_widgets.dart';

class RoomPage extends StatelessWidget {
  const RoomPage({super.key});

  Future<void> _showAddRoom(BuildContext context) async {
    final room = await showDialog<RoomRecord>(
      context: context,
      builder: (_) => const _AddRoomDialog(),
    );
    if (room != null) {
      LodgeStore.instance.addRoom(
        name: room.name,
        date: room.date,
        time: room.time,
        status: room.status,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'room-add-fab',
        onPressed: () => _showAddRoom(context),
        icon: const Icon(Icons.add_home_rounded),
        label: const Text('Add Room'),
      ),
      body: AnimatedBuilder(
        animation: LodgeStore.instance,
        builder: (context, _) {
          final rooms = LodgeStore.instance.rooms;
          if (rooms.isEmpty) {
            return const Center(
              child: Text('No rooms yet. Add a room to get started.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: rooms.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const LodgeBanner(
                  title: 'Room overview',
                  subtitle: 'See availability and rates for every room.',
                  icon: Icons.bed_rounded,
                );
              }
              final room = rooms[index - 1];
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCEBFA)),
                ),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEAF3FF),
                    child: Icon(
                      Icons.meeting_room_rounded,
                      color: Color(0xFF1976D2),
                    ),
                  ),
                  title: Text(
                    room.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    room.status == 'Occupied'
                        ? '${room.guestName ?? 'Walk-in guest'} · ${room.date} at ${room.time}\n'
                              '3h ${formatCurrency(roomRateCents(room.id, 3))} · '
                              '6h ${formatCurrency(roomRateCents(room.id, 6))} · '
                              '12h ${formatCurrency(roomRateCents(room.id, 12))} · '
                              '24h ${formatCurrency(roomRateCents(room.id, 24))}'
                        : '${room.date} at ${room.time}\n'
                              '3h ${formatCurrency(roomRateCents(room.id, 3))} · '
                              '6h ${formatCurrency(roomRateCents(room.id, 6))} · '
                              '12h ${formatCurrency(roomRateCents(room.id, 12))} · '
                              '24h ${formatCurrency(roomRateCents(room.id, 24))}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _StatusPill(
                        status: room.status,
                        onPressed: room.status == 'Occupied'
                            ? null
                            : () {
                                final available = room.status == 'Unavailable';
                                LodgeStore.instance.setRoomAvailability(
                                  room.id,
                                  available: available,
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${room.name} marked ${available ? 'available' : 'not available'}.',
                                    ),
                                  ),
                                );
                              },
                      ),
                      IconButton(
                        tooltip: 'Delete room',
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: const Color(0xFF1976D2),
                        onPressed: () =>
                            LodgeStore.instance.deleteRoom(room.id),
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

class _AddRoomDialog extends StatefulWidget {
  const _AddRoomDialog();

  @override
  State<_AddRoomDialog> createState() => _AddRoomDialogState();
}

class _AddRoomDialogState extends State<_AddRoomDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _now = DateTime.now();
  late String _date = _formatDate(_now);
  late String _time = _formatTime(TimeOfDay.now());

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  static String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      RoomRecord(
        id: 0,
        name: _nameController.text.trim(),
        date: _date,
        time: _time,
        status: 'Vacant',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Room'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Room name',
                  hintText: 'Example: Room 101',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a room name.'
                    : null,
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date'),
                subtitle: Text(_date),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final selected = await showDatePicker(
                    context: context,
                    initialDate: _now,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (selected != null) {
                    setState(() => _date = _formatDate(selected));
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Time'),
                subtitle: Text(_time),
                trailing: const Icon(Icons.access_time_rounded),
                onTap: () async {
                  final selected = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (selected != null) {
                    setState(() => _time = _formatTime(selected));
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Add Room')),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, this.onPressed});

  final String status;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final occupied = status == 'Occupied';
    final available = status == 'Vacant';
    final label = occupied
        ? 'Occupied'
        : available
        ? 'Available'
        : 'Not available';
    final color = occupied
        ? const Color(0xFFFFF3CD)
        : available
        ? const Color(0xFFE8F5E9)
        : const Color(0xFFFFEBEE);
    final foreground = occupied
        ? const Color(0xFF9A6700)
        : available
        ? const Color(0xFF2E7D32)
        : const Color(0xFFC62828);
    if (occupied) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }
    return ActionChip(
      avatar: Icon(
        available ? Icons.check_circle_outline_rounded : Icons.block_rounded,
        size: 17,
        color: foreground,
      ),
      label: Text(label),
      onPressed: onPressed,
      backgroundColor: color,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: foreground,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
