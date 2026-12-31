import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'lodge_store.dart';
import 'lodge_widgets.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key, this.initialRoomId});

  final int? initialRoomId;

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  @override
  void initState() {
    super.initState();
    if (widget.initialRoomId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showAddPayment(context, roomId: widget.initialRoomId);
      });
    }
  }

  Future<void> _showAddPayment(BuildContext context, {int? roomId}) async {
    final rooms = LodgeStore.instance.rooms
        .where(
          (room) =>
              room.status == 'Occupied' &&
              room.guestName != null &&
              room.checkedInAt != null &&
              room.checkOutAt != null &&
              room.stayMinutes != null &&
              LodgeStore.instance.paymentsReceivedForStay(
                    room.id,
                    room.checkedInAt!,
                  ) <
                  calculateRoomPriceCents(
                    room.stayMinutes!,
                    roomNumber: room.id,
                  ),
        )
        .toList();
    if (rooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check in a guest before recording a payment.'),
        ),
      );
      return;
    }

    final payment = await showDialog<_PaymentRequest>(
      context: context,
      builder: (_) => _AddPaymentDialog(rooms: rooms, initialRoomId: roomId),
    );
    if (payment == null) return;

    try {
      LodgeStore.instance.addPayment(
        roomId: payment.roomId,
        amountTenderedCents: payment.amountTenderedCents,
      );
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not save payment.')),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _showEditPayment(
    BuildContext context,
    PaymentRecord payment,
  ) async {
    final room = LodgeStore.instance.activeRoomForPayment(payment);
    if (room == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only payments for a current occupied stay can be edited.',
          ),
        ),
      );
      return;
    }

    final amountTenderedCents = await showDialog<int>(
      context: context,
      builder: (_) => _EditPaymentDialog(payment: payment, room: room),
    );
    if (amountTenderedCents == null) return;

    try {
      LodgeStore.instance.updatePayment(payment.id, amountTenderedCents);
    } on ArgumentError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Could not update payment.')),
        );
      }
    } on StateError catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  Future<void> _confirmDeletePayment(
    BuildContext context,
    PaymentRecord payment,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete payment?'),
        content: Text(
          'Delete the ${formatCurrency(payment.amountReceivedCents)} payment for ${payment.roomName}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      LodgeStore.instance.deletePayment(payment.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'payment-add-fab',
        onPressed: () => _showAddPayment(context),
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Add Payment'),
      ),
      body: AnimatedBuilder(
        animation: LodgeStore.instance,
        builder: (context, _) {
          final now = DateTime.now();
          final payments = LodgeStore.instance.payments;
          final currentRooms = LodgeStore.instance.rooms
              .where(
                (room) =>
                    room.status == 'Occupied' &&
                    room.guestName != null &&
                    room.checkedInAt != null &&
                    room.stayMinutes != null,
              )
              .toList();
          final todayTotal = LodgeStore.instance.totalPaymentsForDay(now);
          final overallTotal = payments.fold<int>(
            0,
            (total, payment) => total + payment.amountReceivedCents,
          );

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const LodgeBanner(
                title: 'Room payments',
                subtitle: 'Record payments and review current balances.',
                icon: Icons.payments_rounded,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PaymentTotalCard(
                      title: "Today's total",
                      amountCents: todayTotal,
                      icon: Icons.today_rounded,
                      color: const Color(0xFF1976D2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PaymentTotalCard(
                      title: 'All payments',
                      amountCents: overallTotal,
                      icon: Icons.account_balance_wallet_rounded,
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'Current room charges',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (currentRooms.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCEBFA)),
                  ),
                  child: const Text(
                    'No guests are checked in. Room charges will appear here after check-in.',
                    style: TextStyle(color: Color(0xFF6B7A90)),
                  ),
                )
              else
                ...currentRooms.map(
                  (room) => _CurrentRoomChargeTile(room: room),
                ),
              const SizedBox(height: 18),
              Text(
                'Payment history (${payments.length})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (payments.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDCEBFA)),
                  ),
                  child: const Text(
                    'No payment history yet. Payments are available for checked-in guests.',
                    style: TextStyle(color: Color(0xFF6B7A90)),
                  ),
                )
              else
                ...payments.map(
                  (payment) => _PaymentListTile(
                    payment: payment,
                    canEdit: LodgeStore.instance.canEditPayment(payment),
                    onEdit: () => _showEditPayment(context, payment),
                    onDelete: () => _confirmDeletePayment(context, payment),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }
}

class _CurrentRoomChargeTile extends StatelessWidget {
  const _CurrentRoomChargeTile({required this.room});

  final RoomRecord room;

  @override
  Widget build(BuildContext context) {
    final price = calculateRoomPriceCents(
      room.stayMinutes ?? 0,
      roomNumber: room.id,
    );
    final received = LodgeStore.instance.paymentsReceivedForStay(
      room.id,
      room.checkedInAt!,
    );
    final balance = price > received ? price - received : 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFEAF3FF),
            child: Icon(Icons.bed_rounded, color: Color(0xFF1976D2)),
          ),
          title: Text(
            '${room.name} · ${room.guestName}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${room.stayDurationLabel} · ${formatCurrency(received)} received',
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrency(price),
                key: ValueKey('current-room-charge-${room.id}'),
                style: const TextStyle(
                  color: Color(0xFF1565C0),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                balance == 0 ? 'Paid' : '${formatCurrency(balance)} due',
                style: TextStyle(
                  color: balance == 0
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF9A6700),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentRequest {
  const _PaymentRequest({
    required this.roomId,
    required this.amountTenderedCents,
  });

  final int roomId;
  final int amountTenderedCents;
}

class _AddPaymentDialog extends StatefulWidget {
  const _AddPaymentDialog({required this.rooms, this.initialRoomId});

  final List<RoomRecord> rooms;
  final int? initialRoomId;

  @override
  State<_AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<_AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  late int _roomId = widget.rooms.any((room) => room.id == widget.initialRoomId)
      ? widget.initialRoomId!
      : widget.rooms.first.id;
  int _amountTenderedCents = 0;

  RoomRecord get _selectedRoom =>
      widget.rooms.firstWhere((room) => room.id == _roomId);

  int get _priceCents => calculateRoomPriceCents(
    _selectedRoom.stayMinutes ?? 0,
    roomNumber: _selectedRoom.id,
  );

  int get _alreadyReceived => LodgeStore.instance.paymentsReceivedForStay(
    _selectedRoom.id,
    _selectedRoom.checkedInAt!,
  );

  int get _remainingDue => _priceCents - _alreadyReceived;

  int get _amountApplied => _amountTenderedCents > _remainingDue
      ? _remainingDue
      : _amountTenderedCents;

  int get _changeDue => _amountTenderedCents - _amountApplied;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? _parseAmountCents(String value) {
    final normalized = value.trim().replaceAll(',', '');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final dollars = int.tryParse(parts.first);
    if (dollars == null) return null;
    final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return dollars * 100 + cents;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amountTenderedCents = _parseAmountCents(_amountController.text);
    if (amountTenderedCents == null) return;
    Navigator.pop(
      context,
      _PaymentRequest(
        roomId: _roomId,
        amountTenderedCents: amountTenderedCents,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add payment'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _roomId,
              decoration: const InputDecoration(
                labelText: 'Room',
                border: OutlineInputBorder(),
              ),
              items: widget.rooms
                  .map(
                    (room) => DropdownMenuItem(
                      value: room.id,
                      child: Text('${room.name} · ${room.guestName}'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _roomId = value;
                    _amountTenderedCents = 0;
                    _amountController.clear();
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Price',
                border: OutlineInputBorder(),
              ),
              child: Text(formatCurrency(_priceCents)),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Booked duration: ${_selectedRoom.stayDurationLabel}\n'
                'Check in: ${_selectedRoom.checkedInAt == null ? '—' : _formatDateTime(context, _selectedRoom.checkedInAt!)}\n'
                'Check out: ${_selectedRoom.checkOutAt == null ? '—' : _formatDateTime(context, _selectedRoom.checkOutAt!)}',
                style: const TextStyle(color: Color(0xFF526477), fontSize: 12),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${roomPriceDescription(_selectedRoom.stayMinutes!, roomNumber: _selectedRoom.id)}'
                '${_alreadyReceived > 0 ? ' · ${formatCurrency(_alreadyReceived)} already received' : ''}',
                style: const TextStyle(color: Color(0xFF6B7A90), fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Cash tendered',
                prefixText: '₱ ',
                hintText: '0.00',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final cents = _parseAmountCents(value ?? '');
                if (_remainingDue <= 0) {
                  return 'This stay is already fully paid.';
                }
                if (cents == null || cents <= 0) {
                  return 'Enter an amount greater than zero.';
                }
                return null;
              },
              onChanged: (value) {
                setState(
                  () => _amountTenderedCents = _parseAmountCents(value) ?? 0,
                );
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Change due: ${formatCurrency(_changeDue)}',
                style: TextStyle(
                  color: _changeDue > 0
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF526477),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Balance after payment: ${formatCurrency(_remainingDue > _amountApplied ? _remainingDue - _amountApplied : 0)}',
                style: const TextStyle(
                  color: Color(0xFF526477),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Payment date and time are recorded automatically.',
                style: TextStyle(color: Color(0xFF6B7A90), fontSize: 12),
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
        FilledButton(onPressed: _save, child: const Text('Save payment')),
      ],
    );
  }
}

class _EditPaymentDialog extends StatefulWidget {
  const _EditPaymentDialog({required this.payment, required this.room});

  final PaymentRecord payment;
  final RoomRecord room;

  @override
  State<_EditPaymentDialog> createState() => _EditPaymentDialogState();
}

class _EditPaymentDialogState extends State<_EditPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _amountController = TextEditingController(
    text:
        '${widget.payment.amountTenderedCents ~/ 100}.${(widget.payment.amountTenderedCents % 100).toString().padLeft(2, '0')}',
  );
  late int _amountTenderedCents = widget.payment.amountTenderedCents;

  int get _priceCents => calculateRoomPriceCents(
    widget.room.stayMinutes!,
    roomNumber: widget.room.id,
  );

  int get _otherPayments {
    final received = LodgeStore.instance.paymentsReceivedForStay(
      widget.room.id,
      widget.payment.stayStartedAt,
    );
    return received - widget.payment.amountReceivedCents;
  }

  int get _remainingDue => _priceCents - _otherPayments;

  int get _amountApplied => _amountTenderedCents > _remainingDue
      ? _remainingDue
      : _amountTenderedCents;

  int get _changeDue => _amountTenderedCents - _amountApplied;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int? _parseAmountCents(String value) {
    final normalized = value.trim().replaceAll(',', '');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final dollars = int.tryParse(parts.first);
    if (dollars == null) return null;
    final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return dollars * 100 + cents;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final amountTendered = _parseAmountCents(_amountController.text);
    if (amountTendered == null) return;
    Navigator.pop(context, amountTendered);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit payment'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Room',
                border: OutlineInputBorder(),
              ),
              child: Text('${widget.room.name} · ${widget.room.guestName}'),
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Price',
                border: OutlineInputBorder(),
              ),
              child: Text(formatCurrency(_priceCents)),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${roomPriceDescription(widget.room.stayMinutes!, roomNumber: widget.room.id)}'
                '${_otherPayments > 0 ? ' · ${formatCurrency(_otherPayments)} in other payments' : ''}',
                style: const TextStyle(color: Color(0xFF6B7A90), fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Cash tendered',
                prefixText: '₱ ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final cents = _parseAmountCents(value ?? '');
                if (cents == null || cents <= 0) {
                  return 'Enter an amount greater than zero.';
                }
                return null;
              },
              onChanged: (value) {
                setState(
                  () => _amountTenderedCents = _parseAmountCents(value) ?? 0,
                );
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Change due: ${formatCurrency(_changeDue)}',
                style: TextStyle(
                  color: _changeDue > 0
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFF526477),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Balance after payment: ${formatCurrency(_remainingDue > _amountApplied ? _remainingDue - _amountApplied : 0)}',
                style: const TextStyle(
                  color: Color(0xFF526477),
                  fontWeight: FontWeight.w700,
                ),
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
        FilledButton(onPressed: _save, child: const Text('Save changes')),
      ],
    );
  }
}

class _PaymentTotalCard extends StatelessWidget {
  const _PaymentTotalCard({
    required this.title,
    required this.amountCents,
    required this.icon,
    required this.color,
  });

  final String title;
  final int amountCents;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Color(0xFF6B7A90))),
          const SizedBox(height: 4),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              formatCurrency(amountCents),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentListTile extends StatelessWidget {
  const _PaymentListTile({
    required this.payment,
    required this.canEdit,
    required this.onEdit,
    required this.onDelete,
  });

  final PaymentRecord payment;
  final bool canEdit;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCEBFA)),
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFEAF3FF),
            child: Icon(Icons.payments_rounded, color: Color(0xFF1976D2)),
          ),
          title: Text(
            '${payment.roomName}${payment.guestName == null ? '' : ' · ${payment.guestName}'}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_formatDateTime(context, payment.paidAt)),
              Text(
                'Received: ${formatCurrency(payment.amountReceivedCents)}',
                style: const TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          trailing: PopupMenuButton<String>(
            tooltip: 'Payment actions',
            onSelected: (action) {
              if (action == 'edit') {
                onEdit();
              } else {
                onDelete();
              }
            },
            itemBuilder: (context) => [
              if (canEdit)
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
          onTap: () => _showPaymentDetails(context, payment),
        ),
      ),
    );
  }

  void _showPaymentDetails(BuildContext context, PaymentRecord payment) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment details'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PaymentDetailRow(label: 'Room', value: payment.roomName),
            if (payment.guestName != null)
              _PaymentDetailRow(label: 'Guest', value: payment.guestName!),
            _PaymentDetailRow(
              label: 'Paid at',
              value: _formatDateTime(context, payment.paidAt),
            ),
            _PaymentDetailRow(
              label: 'Stay length',
              value: formatStayDuration(payment.stayMinutes),
            ),
            _PaymentDetailRow(
              label: 'Price',
              value: formatCurrency(payment.priceCents),
            ),
            _PaymentDetailRow(
              label: 'Cash tendered',
              value: formatCurrency(payment.amountTenderedCents),
            ),
            _PaymentDetailRow(
              label: 'Applied to charge',
              value: formatCurrency(payment.amountReceivedCents),
            ),
            if (payment.changeCents > 0)
              _PaymentDetailRow(
                label: 'Change returned',
                value: formatCurrency(payment.changeCents),
              ),
            _PaymentDetailRow(
              label: payment.balanceDueAfterCents == 0
                  ? 'Payment status'
                  : 'Balance due',
              value: payment.balanceDueAfterCents == 0
                  ? 'Paid in full'
                  : formatCurrency(payment.balanceDueAfterCents),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _PaymentDetailRow extends StatelessWidget {
  const _PaymentDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF6B7A90)),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(BuildContext context, DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} at ${TimeOfDay.fromDateTime(value).format(context)}';
