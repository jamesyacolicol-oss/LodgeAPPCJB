import 'package:material_ui/material_ui.dart';

import 'lodge_store.dart';
import 'lodge_widgets.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: LodgeStore.instance,
    builder: (context, _) {
      final records = LodgeStore.instance.history;
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const LodgeBanner(
            title: 'Stay history',
            subtitle: 'Check in, checkout, room charges, and payment balances.',
            icon: Icons.history_rounded,
          ),
          if (records.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('Completed stays will appear here.'),
              ),
            ),
          ...records.map(
            (stay) => Card(
              child: ExpansionTile(
                leading: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFF1976D2),
                ),
                title: Text(
                  '${stay.room.name} · ${stay.room.guestName ?? 'Guest'}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Checked out ${_stamp(context, stay.checkedOutAt)} · ${formatStayDuration(stay.room.stayMinutes ?? 0)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Delete history record',
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: const Color(0xFFC62828),
                      onPressed: () => _confirmDelete(context, stay),
                    ),
                    const Icon(Icons.expand_more_rounded),
                  ],
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  _line('ROOM', stay.room.name),
                  _line('guest', stay.room.guestName ?? '—'),
                  _line(
                    'Check in',
                    stay.room.checkedInAt == null
                        ? '—'
                        : _stamp(context, stay.room.checkedInAt!),
                  ),
                  _line(
                    'Scheduled checkout',
                    stay.room.checkOutAt == null
                        ? '—'
                        : _stamp(context, stay.room.checkOutAt!),
                  ),
                  _line('Check out', _stamp(context, stay.checkedOutAt)),
                  _line(
                    'Stay duration',
                    formatStayDuration(stay.room.stayMinutes ?? 0),
                  ),
                  _line('Room charge', formatCurrency(stay.roomChargeCents)),
                  _line(
                    'Payments received',
                    formatCurrency(stay.paymentsReceivedCents),
                  ),
                  _line('Balance due', formatCurrency(stay.balanceDueCents)),
                ],
              ),
            ),
          ),
        ],
      );
    },
  );

  static Future<void> _confirmDelete(
    BuildContext context,
    StayHistoryRecord stay,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete history record?'),
        content: Text(
          'Remove the checkout record for ${stay.room.guestName ?? 'Guest'} in ${stay.room.name}? The guest stay details will remain in Guest.',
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
      LodgeStore.instance.deleteHistoryRecord(stay);
    }
  }

  static Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: Color(0xFF6B7A90))),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
  static String _stamp(BuildContext context, DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')} ${TimeOfDay.fromDateTime(value).format(context)}';
}
