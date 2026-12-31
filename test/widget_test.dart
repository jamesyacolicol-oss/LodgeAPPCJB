import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:cbjlodgemobileapp/lodge_store.dart';
import 'package:cbjlodgemobileapp/main.dart';

void main() {
  testWidgets('dashboard and in-memory guest and room forms work', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const LodgeApp());
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('CBJ Lodge'), findsOneWidget);
    expect(find.text('Occupancy overview'), findsOneWidget);

    await tester.tap(find.text('Guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Guest'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Test Guest');
    await tester.enterText(find.byType(TextField).at(1), '09171234567');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test Guest'), findsOneWidget);
    await tester.tap(find.text('Test Guest'));
    await tester.pumpAndSettle();
    expect(find.text('Guest details'), findsOneWidget);
    expect(find.text('No active room assignment'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Room'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Room'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Room 303');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Room 303'), findsOneWidget);

    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Room payments'), findsOneWidget);
    expect(find.text('Current room charges'), findsOneWidget);
    expect(find.text('₱1200.00'), findsOneWidget);
    await tester.tap(find.text('Add Payment'));
    await tester.pumpAndSettle();
    expect(find.text('Price'), findsOneWidget);
    expect(find.text('Room 303 · null'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('₱1200.00'),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '1500');
    await tester.pumpAndSettle();
    expect(find.text('Change due: ₱300.00'), findsOneWidget);
    await tester.tap(find.text('Save payment'));
    await tester.pumpAndSettle();
    expect(LodgeStore.instance.payments.single.amountReceivedCents, 120000);
    expect(LodgeStore.instance.payments.single.amountTenderedCents, 150000);
    expect(LodgeStore.instance.payments.single.changeCents, 30000);
    expect(find.text("Today's total"), findsOneWidget);
    expect(find.text('₱1200.00'), findsNWidgets(3));
    await tester.tap(find.textContaining('Room 102 · John Dela Cruz').last);
    await tester.pumpAndSettle();
    expect(find.text('Payment details'), findsOneWidget);
    expect(find.text('Paid in full'), findsOneWidget);
    expect(find.text('₱300.00'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dashboard').first);
    await tester.pumpAndSettle();
    expect(find.text('Paid today'), findsOneWidget);
    expect(find.text('Total received'), findsOneWidget);
    expect(find.text('₱1200.00'), findsNWidgets(2));
    await tester.tap(find.text('Payment').first);
    await tester.pumpAndSettle();
    final paymentHistoryTile = find
        .textContaining('Room 102 · John Dela Cruz')
        .last;
    await tester.ensureVisible(paymentHistoryTile);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Payment actions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '250');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(LodgeStore.instance.payments.single.amountReceivedCents, 25000);

    final unavailableRoom = LodgeStore.instance.rooms.firstWhere(
      (room) => room.status == 'Vacant',
    );
    expect(
      () => LodgeStore.instance.addPayment(
        roomId: unavailableRoom.id,
        amountTenderedCents: 100,
      ),
      throwsStateError,
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Payment actions').last);
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    await tester.pumpAndSettle();
    expect(LodgeStore.instance.payments, isEmpty);

    await tester.tap(find.text('Walk-in'));
    await tester.pumpAndSettle();
    expect(find.text('Room 101'), findsOneWidget);
    await tester.tap(find.text('Check in walk-in guest'));
    await tester.pumpAndSettle();
    final scheduledCheckout = tester
        .widget<Text>(find.byKey(const ValueKey('scheduled-checkout-time')))
        .data;
    expect(scheduledCheckout, contains('PM'));
    expect(find.text('Checkout date'), findsOneWidget);
    expect(find.text('Checkout time'), findsOneWidget);
    final initialCheckout = tester
        .widget<FormField<DateTime>>(find.byType(FormField<DateTime>))
        .initialValue!;
    await tester.tap(find.text(scheduledCheckout!.split(' at ').last));
    await tester.pumpAndSettle();
    expect(find.text('Checkout time (PM)'), findsOneWidget);
    final manualCheckoutMinute = initialCheckout.hour == 23 ? 0 : 30;
    await tester.enterText(
      find.byKey(const ValueKey('checkout-hour')),
      TimeOfDay.fromDateTime(initialCheckout).hourOfPeriod.toString(),
    );
    await tester.enterText(
      find.byKey(const ValueKey('checkout-minute')),
      manualCheckoutMinute.toString().padLeft(2, '0'),
    );
    await tester.tap(find.text('Set time'));
    await tester.pumpAndSettle();
    final manuallySetCheckout = DateTime(
      initialCheckout.year,
      initialCheckout.month,
      initialCheckout.day,
      initialCheckout.hour,
      manualCheckoutMinute,
    );

    await tester.enterText(find.byType(TextField).at(0), 'Walk-in Guest');
    await tester.enterText(find.byType(TextField).at(1), '12345678901');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enter 11 digits starting with 09.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '09123456789');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Walk-in Guest'), findsOneWidget);
    expect(find.text('Current stays (2)'), findsOneWidget);
    final walkInRoom = LodgeStore.instance.rooms.firstWhere(
      (room) => room.name == 'Room 101',
    );
    expect(walkInRoom.checkOutAt, manuallySetCheckout);
    expect(walkInRoom.checkOutAt!.hour, inInclusiveRange(13, 23));
    expect(walkInRoom.checkOutAt!.isAfter(walkInRoom.checkedInAt!), isTrue);
    if (walkInRoom.checkOutAt!.hour < 23) {
      final currentCheckout = walkInRoom.checkOutAt!;
      final extendedCheckout = currentCheckout.hour < 22
          ? DateTime(
              currentCheckout.year,
              currentCheckout.month,
              currentCheckout.day,
              currentCheckout.hour + 1,
            )
          : DateTime(
              currentCheckout.year,
              currentCheckout.month,
              currentCheckout.day,
              23,
            );
      LodgeStore.instance.extendStay(walkInRoom.id, extendedCheckout);
      await tester.pump();
      expect(find.text('CHECKOUT TIME UPDATED'), findsOneWidget);
    }

    final updatedWalkInRoom = LodgeStore.instance.rooms.firstWhere(
      (room) => room.id == walkInRoom.id,
    );
    await tester.tap(find.text('Payment'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(
            find.byKey(ValueKey('current-room-charge-${walkInRoom.id}')),
          )
          .data,
      formatCurrency(calculateRoomPriceCents(updatedWalkInRoom.stayMinutes!)),
    );

    await tester.tap(find.text('Guest'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Walk-in Guest'));
    await tester.pumpAndSettle();
    expect(find.text('Current room'), findsOneWidget);
    expect(find.text('Room 101'), findsWidgets);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Room'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Walk-in Guest · 09123456789'), findsOneWidget);

    await tester.tap(find.text('Dashboard').first);
    await tester.pumpAndSettle();
    expect(
      LodgeStore.instance.guests.map((guest) => guest.name),
      contains('Test Guest'),
    );
    expect(find.text('Room 303'), findsOneWidget);

    final reminderCheckIn = DateTime(2030, 1, 1, 12);
    final reminderCheckout = DateTime(2030, 1, 1, 15);
    final reminderRoomId = LodgeStore.instance.rooms
        .firstWhere((room) => room.name == 'Room 201')
        .id;
    LodgeStore.instance.checkInWalkIn(
      name: 'Reminder Guest',
      phone: '09123456780',
      roomId: reminderRoomId,
      checkOutAt: reminderCheckout,
      checkedInAt: reminderCheckIn,
    );
    expect(
      LodgeStore.instance.checkOutReminders(
        reminderCheckout.subtract(const Duration(minutes: 16)),
      ),
      isEmpty,
    );
    expect(
      LodgeStore.instance
          .checkOutReminders(
            reminderCheckout.subtract(const Duration(minutes: 15)),
          )
          .single
          .name,
      'Room 201',
    );
    expect(
      LodgeStore.instance.checkOutReminders(
        reminderCheckout.subtract(const Duration(minutes: 14)),
      ),
      isEmpty,
    );

    LodgeStore.instance.extendStay(
      reminderRoomId,
      DateTime(2030, 1, 1, 18, 30),
    );
    final extendedReminderRoom = LodgeStore.instance.rooms.firstWhere(
      (room) => room.id == reminderRoomId,
    );
    expect(extendedReminderRoom.reminderLeadMinutes, 15);
    expect(
      LodgeStore.instance
          .checkOutReminders(DateTime(2030, 1, 1, 18, 15))
          .single
          .name,
      'Room 201',
    );

    final tenMinuteRoomId = LodgeStore.instance.rooms
        .firstWhere((room) => room.name == 'Room 202')
        .id;
    LodgeStore.instance.checkInWalkIn(
      name: 'Ten Minute Reminder Guest',
      phone: '09123456781',
      roomId: tenMinuteRoomId,
      checkOutAt: DateTime(2030, 1, 1, 16),
      reminderLeadMinutes: 10,
      checkedInAt: reminderCheckIn,
    );
    expect(
      LodgeStore.instance.checkOutReminders(DateTime(2030, 1, 1, 15, 49)),
      isEmpty,
    );
    expect(
      LodgeStore.instance
          .checkOutReminders(DateTime(2030, 1, 1, 15, 50))
          .single
          .name,
      'Room 202',
    );

    final overnightRoomId = LodgeStore.instance.rooms
        .firstWhere((room) => room.name == 'Room 303')
        .id;
    LodgeStore.instance.checkInWalkIn(
      name: 'Overnight Guest',
      phone: '09123456782',
      roomId: overnightRoomId,
      checkOutAt: DateTime(2030, 1, 2, 14, 30),
      checkedInAt: DateTime(2030, 1, 1, 12),
    );
    expect(
      LodgeStore.instance.rooms
          .firstWhere((room) => room.id == overnightRoomId)
          .checkOutAt,
      DateTime(2030, 1, 2, 14, 30),
    );
    expect(calculateRoomPriceCents(60), 120000);
    expect(calculateRoomPriceCents(75), 120000);
    expect(calculateRoomPriceCents(180), 120000);
    expect(calculateRoomPriceCents(1440), 120000);
    expect(calculateRoomPriceCents(1470), 125000);
    expect(calculateRoomPriceCents(1500), 130000);

    expect(
      LodgeStore.instance
          .checkOutDueNotifications(DateTime(2030, 1, 1, 18, 30))
          .map((room) => room.name),
      contains('Room 201'),
    );
    expect(
      LodgeStore.instance.checkOutDueNotifications(
        DateTime(2030, 1, 1, 18, 31),
      ),
      isEmpty,
    );
    LodgeStore.instance.extendStay(reminderRoomId, DateTime(2030, 1, 1, 20));
    expect(
      LodgeStore.instance.checkOutDueNotifications(
        DateTime(2030, 1, 1, 19, 59),
      ),
      isEmpty,
    );
    expect(
      LodgeStore.instance
          .checkOutDueNotifications(DateTime(2030, 1, 1, 20))
          .map((room) => room.name),
      contains('Room 201'),
    );
  });
}
