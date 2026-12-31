import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'lodge_store.dart';
import 'lodge_widgets.dart';
import 'payment.dart';

class WalkInPage extends StatelessWidget {
  const WalkInPage({super.key});

  Future<void> _showCheckInDialog(BuildContext context) async {
    final availableRooms = LodgeStore.instance.rooms
        .where((room) => room.status == 'Vacant')
        .toList();
    if (availableRooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no vacant rooms right now.')),
      );
      return;
    }

    final request = await showDialog<_WalkInRequest>(
      context: context,
      builder: (_) => _WalkInDialog(availableRooms: availableRooms),
    );
    if (request == null) return;

    try {
      final checkedInGuestName = LodgeStore.instance.checkInWalkIn(
        name: request.name,
        phone: request.phone,
        roomId: request.roomId,
        checkOutAt: request.checkOutAt,

        checkedInAt: request.checkedInAt,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '$checkedInGuestName checked in to ${request.roomName}.',
            ),
          ),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Invalid walk-in details.')),
        );
      }
    }
  }

  Future<void> _extendStay(
    BuildContext context,
    RoomRecord room,
    DateTime checkOutAt,
  ) async {
    LodgeStore.instance.extendStay(room.id, checkOutAt);
    final stayMinutes = checkOutAt
        .difference(room.checkedInAt ?? checkOutAt)
        .inMinutes;
    final newPrice = formatCurrency(
      calculateRoomPriceCents(stayMinutes, roomNumber: room.id),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${room.name} extended. New total: $newPrice · checkout ${_formatDateTime(context, checkOutAt)}.',
        ),
      ),
    );
  }

  Future<void> _editStay(BuildContext context, RoomRecord room) async {
    final availableRooms = LodgeStore.instance.rooms
        .where(
          (candidate) =>
              candidate.id == room.id || candidate.status == 'Vacant',
        )
        .toList();
    final updated = await showDialog<_EditedStay>(
      context: context,
      builder: (_) =>
          _EditWalkInDialog(room: room, availableRooms: availableRooms),
    );
    if (updated == null) return;
    try {
      LodgeStore.instance.editWalkInStay(
        room.id,
        newRoomId: updated.roomId,
        guestName: updated.guestName,
        checkOutAt: updated.checkOutAt,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${room.name} guest stay updated.')),
        );
      }
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not update stay.')),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _confirmDeleteStay(BuildContext context, RoomRecord room) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this stay?'),
        content: Text(
          'Delete the stay in ${room.name}? The room will become vacant.',
        ),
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
      LodgeStore.instance.deleteActiveStay(room.id);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('${room.name} stay deleted.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      body: AnimatedBuilder(
        animation: LodgeStore.instance,
        builder: (context, _) {
          final rooms = LodgeStore.instance.rooms;
          final vacantRooms = rooms
              .where((room) => room.status == 'Vacant')
              .toList();
          final occupiedRooms = rooms
              .where((room) => room.status == 'Occupied')
              .toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const LodgeBanner(
                title: 'Walk-in check-in',
                subtitle: 'Choose a room, guest, and stay duration.',
                icon: Icons.login_rounded,
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFDCEBFA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Walk-in check-in',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Choose an available room and a quick stay duration.',
                      style: TextStyle(color: Color(0xFF6B7A90)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF2E7D32),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${vacantRooms.length} vacant room${vacantRooms.length == 1 ? '' : 's'}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (vacantRooms.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: vacantRooms
                            .map((room) => _VacantRoomChip(name: room.name))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: vacantRooms.isEmpty
                          ? null
                          : () => _showCheckInDialog(context),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Check in walk-in guest'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Current stays (${occupiedRooms.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (occupiedRooms.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCEBFA)),
                  ),
                  child: const Text('No guests are currently checked in.'),
                )
              else
                ...occupiedRooms.map(
                  (room) => _ActiveStayCard(
                    room: room,
                    onEdit: () => _editStay(context, room),
                    onRecordPayment: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PaymentPage(initialRoomId: room.id),
                      ),
                    ),
                    onDelete: () => _confirmDeleteStay(context, room),
                    onExtend: (checkOutAt) =>
                        _extendStay(context, room, checkOutAt),
                    onCheckOut: () {
                      final start = room.checkedInAt ?? DateTime.now();
                      final minutes =
                          room.stayMinutes ??
                          DateTime.now().difference(start).inMinutes;
                      final charge = calculateRoomPriceCents(
                        minutes,
                        roomNumber: room.id,
                      );
                      final received = LodgeStore.instance
                          .paymentsReceivedForStay(room.id, start);
                      if (received < charge) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Payment required: ${formatCurrency(charge - received)} balance due for ${room.name}.',
                            ),
                          ),
                        );
                        return;
                      }
                      LodgeStore.instance.checkOut(room.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${room.name} is now vacant.')),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 16),
              const Text(
                'Room rates: 3, 6, 12, or 24 hours. Extensions are charged per hour.',
                style: TextStyle(color: Color(0xFF6B7A90), fontSize: 12),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _WalkInRequest {
  const _WalkInRequest({
    required this.name,
    required this.phone,
    required this.roomId,
    required this.roomName,
    required this.checkOutAt,
    required this.checkedInAt,
  });

  final String name;
  final String phone;
  final int roomId;
  final String roomName;
  final DateTime checkOutAt;
  final DateTime checkedInAt;
}

class _WalkInDialog extends StatefulWidget {
  const _WalkInDialog({required this.availableRooms});

  final List<RoomRecord> availableRooms;

  @override
  State<_WalkInDialog> createState() => _WalkInDialogState();
}

class _WalkInDialogState extends State<_WalkInDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late int _roomId = widget.availableRooms.first.id;
  final DateTime _checkInAt = DateTime.now();
  DateTime? _selectedCheckout;
  int _selectedHours = 3;

  @override
  void initState() {
    super.initState();
    _selectedCheckout = _checkInAt.add(const Duration(hours: 3));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final checkOutAt = _selectedCheckout;
    if (checkOutAt == null) return;
    final room = widget.availableRooms.firstWhere(
      (availableRoom) => availableRoom.id == _roomId,
    );
    Navigator.pop(
      context,
      _WalkInRequest(
        name: _nameController.text.trim(),
        phone: 'N/A',
        roomId: room.id,
        roomName: room.name,
        checkOutAt: checkOutAt,
        checkedInAt: _checkInAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Walk-in guest'),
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
                  labelText: 'guest name',
                  hintText: 'Leave blank for Anonymous',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _roomId,
                decoration: const InputDecoration(
                  labelText: 'ROOM',
                  border: OutlineInputBorder(),
                ),
                items: widget.availableRooms
                    .map(
                      (room) => DropdownMenuItem(
                        value: room.id,
                        child: Text('${room.name}  ·  Vacant'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _roomId = value);
                },
              ),
              const Text('Quick stay duration'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: quickStayHours
                    .map(
                      (hours) => ChoiceChip(
                        label: Text('$hours hours'),
                        selected: _selectedHours == hours,
                        onSelected: (_) => setState(() {
                          _selectedHours = hours;
                          _selectedCheckout = _checkInAt.add(
                            Duration(hours: hours),
                          );
                        }),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              FormField<DateTime>(
                key: ValueKey(_checkInAt),
                initialValue: _selectedCheckout,
                validator: (value) {
                  if (value == null) {
                    return 'Choose a checkout time.';
                  }
                  if (!value.isAfter(_checkInAt)) {
                    return 'Checkout must be after check-in.';
                  }
                  return null;
                },
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final current = _selectedCheckout ?? _checkInAt;
                              final selected = await showDatePicker(
                                context: context,
                                initialDate: DateTime(
                                  current.year,
                                  current.month,
                                  current.day,
                                ),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (selected == null) return;
                              final checkoutAt = DateTime(
                                selected.year,
                                selected.month,
                                selected.day,
                                current.hour,
                                current.minute,
                              );
                              setState(() => _selectedCheckout = checkoutAt);
                              field.didChange(checkoutAt);
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Checkout date',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(Icons.calendar_month_rounded),
                              ),
                              child: Text(
                                _selectedCheckout == null
                                    ? 'Choose date'
                                    : _formatDate(_selectedCheckout!),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final selected = await _showCheckoutTimePicker(
                                context,
                                TimeOfDay.fromDateTime(
                                  _selectedCheckout ??
                                      _defaultCheckout(_checkInAt),
                                ),
                              );
                              if (selected == null) return;
                              final current = _selectedCheckout ?? _checkInAt;
                              final checkoutAt = DateTime(
                                current.year,
                                current.month,
                                current.day,
                                selected.hour,
                                selected.minute,
                              );
                              setState(() => _selectedCheckout = checkoutAt);
                              field.didChange(checkoutAt);
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Checkout time',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(Icons.access_time_rounded),
                              ),
                              child: Text(
                                _selectedCheckout == null
                                    ? 'Choose time'
                                    : TimeOfDay.fromDateTime(_selectedCheckout!)
                                          .format(context),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (field.errorText != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        field.errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_selectedCheckout != null &&
                        _selectedCheckout!.isAfter(_checkInAt)) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Total payment · '
                        '${roomPriceDescription(_selectedCheckout!.difference(_checkInAt).inMinutes, roomNumber: _roomId)}',
                        style: const TextStyle(
                          color: Color(0xFF526477),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatCurrency(
                          calculateRoomPriceCents(
                            _selectedCheckout!.difference(_checkInAt).inMinutes,
                            roomNumber: _roomId,
                          ),
                        ),
                        key: const ValueKey('walk-in-estimated-price'),
                        style: const TextStyle(
                          color: Color(0xFF1565C0),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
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
        FilledButton(onPressed: _save, child: const Text('Check in')),
      ],
    );
  }
}

DateTime _defaultCheckout(DateTime checkInAt) {
  return checkInAt.add(const Duration(hours: 3));
}

Future<TimeOfDay?> _showCheckoutTimePicker(
  BuildContext context,
  TimeOfDay initialTime,
) => showDialog<TimeOfDay>(
  context: context,
  builder: (_) => _CheckoutTimeDialog(initialTime: initialTime),
);

class _CheckoutTimeDialog extends StatefulWidget {
  const _CheckoutTimeDialog({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_CheckoutTimeDialog> createState() => _CheckoutTimeDialogState();
}

class _CheckoutTimeDialogState extends State<_CheckoutTimeDialog> {
  late final _hourController = TextEditingController(
    text:
        (widget.initialTime.hourOfPeriod == 0
                ? 1
                : widget.initialTime.hourOfPeriod)
            .toString(),
  );
  late final _minuteController = TextEditingController(
    text: widget.initialTime.minute.toString().padLeft(2, '0'),
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final hour = int.parse(_hourController.text);
    final minute = int.parse(_minuteController.text);
    Navigator.pop(context, TimeOfDay(hour: hour + 12, minute: minute));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Checkout time (PM)'),
      content: Form(
        key: _formKey,
        child: Row(
          children: [
            Expanded(
              child: TextFormField(
                key: const ValueKey('checkout-hour'),
                controller: _hourController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: const InputDecoration(
                  labelText: 'Hour',
                  suffixText: 'PM',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final hour = int.tryParse(value ?? '');
                  return hour == null || hour < 1 || hour > 11
                      ? 'Enter 1–11'
                      : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                key: const ValueKey('checkout-minute'),
                controller: _minuteController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: const InputDecoration(
                  labelText: 'Minute',
                  hintText: '00',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final minute = int.tryParse(value ?? '');
                  return minute == null || minute < 0 || minute > 59
                      ? 'Enter 0–59'
                      : null;
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Set time')),
      ],
    );
  }
}

String _formatDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String _formatDateTime(BuildContext context, DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} at ${TimeOfDay.fromDateTime(value).format(context)}';

class _VacantRoomChip extends StatelessWidget {
  const _VacantRoomChip({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: const Icon(
        Icons.meeting_room_rounded,
        size: 18,
        color: Color(0xFF2E7D32),
      ),
      label: Text(name),
      backgroundColor: const Color(0xFFE8F5E9),
      side: BorderSide.none,
    );
  }
}

class _EditedStay {
  const _EditedStay({
    required this.roomId,
    required this.guestName,
    required this.checkOutAt,
  });
  final int roomId;
  final String guestName;
  final DateTime checkOutAt;
}

class _EditWalkInDialog extends StatefulWidget {
  const _EditWalkInDialog({required this.room, required this.availableRooms});
  final RoomRecord room;
  final List<RoomRecord> availableRooms;

  @override
  State<_EditWalkInDialog> createState() => _EditWalkInDialogState();
}

class _EditWalkInDialogState extends State<_EditWalkInDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.room.guestName ?? '',
  );
  late int _selectedRoomId = widget.room.id;
  late DateTime _checkOutAt =
      widget.room.checkOutAt ?? DateTime.now().add(const Duration(hours: 3));

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final checkIn = widget.room.checkedInAt;
    if (checkIn == null || !_checkOutAt.isAfter(checkIn)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Checkout must be later than check-in.')),
      );
      return;
    }
    Navigator.pop(
      context,
      _EditedStay(
        roomId: _selectedRoomId,
        guestName: _nameController.text.trim(),
        checkOutAt: _checkOutAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Edit ${widget.room.name} stay'),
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
                labelText: 'guest name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a guest name.'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _selectedRoomId,
              decoration: const InputDecoration(
                labelText: 'ROOM',
                border: OutlineInputBorder(),
              ),
              items: widget.availableRooms
                  .map(
                    (room) => DropdownMenuItem<int>(
                      value: room.id,
                      child: Text(room.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedRoomId = value);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Check in'),
              subtitle: Text(
                widget.room.checkedInAt == null
                    ? 'Not recorded'
                    : _formatDateTime(context, widget.room.checkedInAt!),
              ),
              leading: const Icon(Icons.login_rounded),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Checkout date'),
              subtitle: Text(_formatDate(_checkOutAt)),
              trailing: const Icon(Icons.calendar_month_rounded),
              onTap: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate: DateTime(
                    _checkOutAt.year,
                    _checkOutAt.month,
                    _checkOutAt.day,
                  ),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (selected != null) {
                  setState(() {
                    _checkOutAt = DateTime(
                      selected.year,
                      selected.month,
                      selected.day,
                      _checkOutAt.hour,
                      _checkOutAt.minute,
                    );
                  });
                }
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Checkout time'),
              subtitle: Text(
                TimeOfDay.fromDateTime(_checkOutAt).format(context),
              ),
              trailing: const Icon(Icons.access_time_rounded),
              onTap: () async {
                final selected = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.fromDateTime(_checkOutAt),
                );
                if (selected != null) {
                  setState(() {
                    _checkOutAt = DateTime(
                      _checkOutAt.year,
                      _checkOutAt.month,
                      _checkOutAt.day,
                      selected.hour,
                      selected.minute,
                    );
                  });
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
      FilledButton(onPressed: _save, child: const Text('Save changes')),
    ],
  );
}

class _ActiveStayCard extends StatefulWidget {
  const _ActiveStayCard({
    required this.room,
    required this.onEdit,
    required this.onRecordPayment,
    required this.onDelete,
    required this.onExtend,
    required this.onCheckOut,
  });

  final RoomRecord room;
  final VoidCallback onEdit;
  final VoidCallback onRecordPayment;
  final VoidCallback onDelete;
  final ValueChanged<DateTime> onExtend;
  final VoidCallback onCheckOut;

  @override
  State<_ActiveStayCard> createState() => _ActiveStayCardState();
}

class _ActiveStayCardState extends State<_ActiveStayCard> {
  Timer? _highlightTimer;
  bool _checkoutUpdated = false;

  @override
  void didUpdateWidget(covariant _ActiveStayCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.checkOutAt != widget.room.checkOutAt) {
      _checkoutUpdated = true;
      _highlightTimer?.cancel();
      _highlightTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _checkoutUpdated = false);
      });
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final roomCharge = calculateRoomPriceCents(
      room.stayMinutes ?? 0,
      roomNumber: room.id,
    );
    final paymentsReceived = room.checkedInAt == null
        ? 0
        : LodgeStore.instance.paymentsReceivedForStay(
            room.id,
            room.checkedInAt!,
          );
    final balanceDue = roomCharge > paymentsReceived
        ? roomCharge - paymentsReceived
        : 0;
    final checkout = room.checkOutAt;
    final remaining = checkout?.difference(DateTime.now());
    final checkoutDue = remaining != null && remaining <= Duration.zero;
    final remainingText = remaining == null
        ? 'Checkout time unavailable'
        : checkoutDue
        ? 'Checkout time reached'
        : 'Checkout in ${remaining.inHours}h ${remaining.inMinutes.remainder(60)}m';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bed_rounded, color: Color(0xFFF9A825)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  room.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _OccupiedPill(),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            room.guestName ?? 'Guest not recorded',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          if (room.checkedInAt != null)
            Text(
              'Check in: ${_formatDateTime(context, room.checkedInAt!)}',
              style: const TextStyle(color: Color(0xFF6B7A90)),
            ),
          const SizedBox(height: 4),
          Text(
            'Stay length: ${room.stayDurationLabel}',
            style: const TextStyle(color: Color(0xFF526477)),
          ),
          if (room.stayMinutes != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(
                'Total payment: ${formatCurrency(calculateRoomPriceCents(room.stayMinutes!, roomNumber: room.id))}',
                style: const TextStyle(
                  color: Color(0xFF1565C0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(height: 6),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _checkoutUpdated
                  ? const Color(0xFFE5F1FF)
                  : checkoutDue
                  ? const Color(0xFFFFF1F0)
                  : const Color(0xFFF7FAFE),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _checkoutUpdated
                    ? const Color(0xFF1976D2)
                    : checkoutDue
                    ? const Color(0xFFE9A7A2)
                    : const Color(0xFFE8EFF7),
              ),
              boxShadow: _checkoutUpdated
                  ? const [
                      BoxShadow(
                        color: Color(0x331976D2),
                        blurRadius: 12,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              children: [
                Icon(
                  _checkoutUpdated
                      ? Icons.notifications_active_rounded
                      : checkoutDue
                      ? Icons.notification_important_rounded
                      : Icons.schedule_rounded,
                  color: checkoutDue && !_checkoutUpdated
                      ? const Color(0xFFC62828)
                      : const Color(0xFF1976D2),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _checkoutUpdated
                            ? 'CHECKOUT TIME UPDATED'
                            : checkoutDue
                            ? 'CHECKOUT DUE'
                            : 'SCHEDULED CHECKOUT',
                        style: TextStyle(
                          color: checkoutDue && !_checkoutUpdated
                              ? const Color(0xFFC62828)
                              : const Color(0xFF526477),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.15),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          checkout == null
                              ? 'Not scheduled'
                              : _formatDateTime(context, checkout),
                          key: ValueKey(checkout),
                          style: const TextStyle(
                            color: Color(0xFF1565C0),
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        remainingText,
                        style: const TextStyle(
                          color: Color(0xFF6B7A90),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_checkoutUpdated)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF2E7D32),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: widget.onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
              if (balanceDue > 0)
                OutlinedButton.icon(
                  onPressed: widget.onRecordPayment,
                  icon: const Icon(Icons.payments_outlined),
                  label: const Text('Record payment'),
                )
              else
                const Chip(
                  avatar: Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
                  label: Text('Paid'),
                  backgroundColor: Color(0xFFE8F5E9),
                ),
              OutlinedButton.icon(
                onPressed: () => _showExtensionOptions(context),
                icon: const Icon(Icons.more_time_rounded),
                label: const Text('Extend stay'),
              ),
              TextButton.icon(
                onPressed: widget.onCheckOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Check out'),
              ),
              TextButton.icon(
                onPressed: widget.onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Delete'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showExtensionOptions(BuildContext context) async {
    final room = widget.room;
    final currentCheckout = room.checkOutAt;
    final checkedInAt = room.checkedInAt;
    if (currentCheckout == null || checkedInAt == null) return;

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(
        currentCheckout.year,
        currentCheckout.month,
        currentCheckout.day,
      ),
      firstDate: DateTime(
        currentCheckout.year,
        currentCheckout.month,
        currentCheckout.day,
      ),
      lastDate: DateTime(2100),
    );
    if (selectedDate == null || !context.mounted) return;

    final selectedDayMatchesCheckout =
        selectedDate.year == currentCheckout.year &&
        selectedDate.month == currentCheckout.month &&
        selectedDate.day == currentCheckout.day;
    final initialTime = selectedDayMatchesCheckout
        ? TimeOfDay(
            hour: currentCheckout.hour < 23 ? currentCheckout.hour + 1 : 23,
            minute: currentCheckout.hour < 23 ? 0 : currentCheckout.minute,
          )
        : const TimeOfDay(hour: 13, minute: 0);
    final selectedTime = await _showCheckoutTimePicker(context, initialTime);
    if (selectedTime == null || !context.mounted) return;

    final selectedCheckout = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );
    final minutesAfterMidnight =
        selectedCheckout.hour * 60 + selectedCheckout.minute;
    if (!selectedCheckout.isAfter(currentCheckout) ||
        minutesAfterMidnight < 13 * 60 ||
        minutesAfterMidnight > 23 * 60) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Choose a later checkout between 1:00 PM and 11:00 PM.',
          ),
        ),
      );
      return;
    }

    widget.onExtend(selectedCheckout);
  }
}

class _OccupiedPill extends StatelessWidget {
  const _OccupiedPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Occupied',
        style: TextStyle(color: Color(0xFF9A6700), fontWeight: FontWeight.w700),
      ),
    );
  }
}
