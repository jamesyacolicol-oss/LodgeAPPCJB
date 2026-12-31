import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'lodge_storage.dart';

const quickStayHours = [3, 6, 12, 24];
const checkoutReminderOptions = <int>[];

int roomRateCents(int roomNumber, int hours) {
  final prices = roomNumber <= 8
      ? const [50000, 80000, 100000, 150000]
      : roomNumber <= 14
      ? const [40000, 60000, 80000, 120000]
      : const [30000, 50000, 70000, 100000];
  final index = hours <= 3
      ? 0
      : hours <= 6
      ? 1
      : hours <= 12
      ? 2
      : 3;
  return prices[index];
}

int calculateRoomPriceCents(int stayMinutes, {int roomNumber = 15}) {
  if (stayMinutes <= 0) return 0;
  for (final hours in quickStayHours) {
    if (stayMinutes <= hours * 60) return roomRateCents(roomNumber, hours);
  }
  final base = roomRateCents(roomNumber, 24);
  final rate = roomNumber <= 8
      ? 20000
      : roomNumber <= 14
      ? 15000
      : 10000;
  return base + ((stayMinutes - 24 * 60) * rate / 60).ceil();
}

String roomPriceDescription(int stayMinutes, {int roomNumber = 15}) {
  if (stayMinutes <= 0) return 'Choose a stay duration';
  final hours = quickStayHours.firstWhere(
    (h) => stayMinutes <= h * 60,
    orElse: () => 24,
  );
  final rate = roomNumber <= 8
      ? 200
      : roomNumber <= 14
      ? 150
      : 100;
  return '$hours hours: ${formatCurrency(roomRateCents(roomNumber, hours))}'
      '${stayMinutes > 24 * 60 ? ' + extensions \u20B1$rate/hour' : ''}';
}

String formatCurrency(int amountCents) =>
    '\u20B1${(amountCents / 100).toStringAsFixed(2)}';

String formatStayDuration(int minutes) {
  if (minutes < 60) return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  final hourLabel = '$hours ${hours == 1 ? 'hour' : 'hours'}';
  return remainder == 0
      ? hourLabel
      : '$hourLabel $remainder ${remainder == 1 ? 'minute' : 'minutes'}';
}

class GuestStayRecord {
  const GuestStayRecord({
    required this.roomName,
    required this.checkedInAt,
    required this.scheduledCheckOutAt,
    required this.checkedOutAt,
    required this.durationMinutes,
    required this.roomChargeCents,
    required this.paymentsReceivedCents,
  });

  final String roomName;
  final DateTime checkedInAt;
  final DateTime? scheduledCheckOutAt;
  final DateTime checkedOutAt;
  final int durationMinutes;
  final int roomChargeCents;
  final int paymentsReceivedCents;

  Map<String, Object?> toJson() => {
    'roomName': roomName,
    'checkedInAt': checkedInAt.toIso8601String(),
    'scheduledCheckOutAt': scheduledCheckOutAt?.toIso8601String(),
    'checkedOutAt': checkedOutAt.toIso8601String(),
    'durationMinutes': durationMinutes,
    'roomChargeCents': roomChargeCents,
    'paymentsReceivedCents': paymentsReceivedCents,
  };

  factory GuestStayRecord.fromJson(Map<String, dynamic> json) =>
      GuestStayRecord(
        roomName: json['roomName'] as String,
        checkedInAt: DateTime.parse(json['checkedInAt'] as String),
        scheduledCheckOutAt: _parseDateTime(json['scheduledCheckOutAt']),
        checkedOutAt: DateTime.parse(json['checkedOutAt'] as String),
        durationMinutes: json['durationMinutes'] as int,
        roomChargeCents: json['roomChargeCents'] as int,
        paymentsReceivedCents: json['paymentsReceivedCents'] as int,
      );
}

class GuestRecord {
  const GuestRecord({
    required this.id,
    required this.name,
    required this.phone,
    this.stays = const [],
  });

  final int id;
  final String name;
  final String phone;
  final List<GuestStayRecord> stays;

  factory GuestRecord.fromJson(Map<String, dynamic> json) => GuestRecord(
    id: json['id'] as int,
    name: json['name'] as String,
    phone: json['phone'] as String,
    stays: ((json['stays'] ?? const []) as List)
        .map((stay) => GuestStayRecord.fromJson(stay as Map<String, dynamic>))
        .toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'stays': stays.map((stay) => stay.toJson()).toList(),
  };

  GuestRecord withStay(GuestStayRecord stay) =>
      GuestRecord(id: id, name: name, phone: phone, stays: [stay, ...stays]);

  GuestRecord withName(String value) =>
      GuestRecord(id: id, name: value, phone: phone, stays: stays);
}

class PaymentRecord {
  const PaymentRecord({
    required this.id,
    required this.roomId,
    required this.roomName,
    required this.priceCents,
    required this.amountReceivedCents,
    int? amountTenderedCents,
    int? changeCents,
    required this.stayMinutes,
    required this.stayStartedAt,
    required this.balanceDueAfterCents,
    required this.paidAt,
    this.guestName,
  }) : amountTenderedCents = amountTenderedCents ?? amountReceivedCents,
       changeCents = changeCents ?? 0;

  final int id;
  final int roomId;
  final String roomName;
  final String? guestName;
  final int priceCents;
  final int amountReceivedCents;
  final int amountTenderedCents;
  final int changeCents;
  final int stayMinutes;
  final DateTime stayStartedAt;
  final int balanceDueAfterCents;
  final DateTime paidAt;

  int get amountCents => amountReceivedCents;

  factory PaymentRecord.fromJson(Map<String, dynamic> json) {
    final paidAt = DateTime.parse(json['paidAt'] as String);
    final legacyAmount = json['amountCents'] as int? ?? 0;
    final priceCents = json['priceCents'] as int? ?? legacyAmount;
    final amountReceivedCents =
        json['amountReceivedCents'] as int? ?? legacyAmount;
    return PaymentRecord(
      id: json['id'] as int,
      roomId: json['roomId'] as int,
      roomName: json['roomName'] as String,
      guestName: json['guestName'] as String?,
      priceCents: priceCents,
      amountReceivedCents: amountReceivedCents,
      amountTenderedCents:
          json['amountTenderedCents'] as int? ?? amountReceivedCents,
      changeCents: json['changeCents'] as int? ?? 0,
      stayMinutes: json['stayMinutes'] as int? ?? 0,
      stayStartedAt: _parseDateTime(json['stayStartedAt']) ?? paidAt,
      balanceDueAfterCents:
          json['balanceDueAfterCents'] as int? ??
          (priceCents > amountReceivedCents
              ? priceCents - amountReceivedCents
              : 0),
      paidAt: paidAt,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'roomId': roomId,
    'roomName': roomName,
    'guestName': guestName,
    'priceCents': priceCents,
    'amountReceivedCents': amountReceivedCents,
    'amountTenderedCents': amountTenderedCents,
    'changeCents': changeCents,
    'stayMinutes': stayMinutes,
    'stayStartedAt': stayStartedAt.toIso8601String(),
    'balanceDueAfterCents': balanceDueAfterCents,
    'paidAt': paidAt.toIso8601String(),
  };
}

class RoomRecord {
  const RoomRecord({
    required this.id,
    required this.name,
    required this.date,
    required this.time,
    required this.status,
    this.guestName,
    this.guestPhone,
    this.guestId,
    this.checkedInAt,
    this.checkOutAt,
    this.stayMinutes,
    this.reminderLeadMinutes = 15,
    this.reminderSent = false,
    this.checkoutDueNotified = false,
  });

  final int id;
  final String name;
  final String date;
  final String time;
  final String status;
  final String? guestName;
  final String? guestPhone;
  final int? guestId;
  final DateTime? checkedInAt;
  final DateTime? checkOutAt;
  final int? stayMinutes;
  final int reminderLeadMinutes;

  String get stayDurationLabel =>
      stayMinutes == null ? 'Not set' : formatStayDuration(stayMinutes!);
  final bool reminderSent;
  final bool checkoutDueNotified;

  factory RoomRecord.fromJson(Map<String, dynamic> json) => RoomRecord(
    id: json['id'] as int,
    name: _normalizeLegacyRoomName(json['name'] as String, json['id'] as int),
    date: json['date'] as String,
    time: json['time'] as String,
    status: json['status'] as String,
    guestName: json['guestName'] as String?,
    guestPhone: json['guestPhone'] as String?,
    guestId: json['guestId'] as int?,
    checkedInAt: _parseDateTime(json['checkedInAt']),
    checkOutAt: _parseDateTime(json['checkOutAt']),
    stayMinutes: json['stayMinutes'] as int?,
    reminderLeadMinutes: json['reminderLeadMinutes'] as int? ?? 15,
    reminderSent: json['reminderSent'] as bool? ?? false,
    checkoutDueNotified: json['checkoutDueNotified'] as bool? ?? false,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'date': date,
    'time': time,
    'status': status,
    'guestName': guestName,
    'guestPhone': guestPhone,
    'guestId': guestId,
    'checkedInAt': checkedInAt?.toIso8601String(),
    'checkOutAt': checkOutAt?.toIso8601String(),
    'stayMinutes': stayMinutes,
    'reminderLeadMinutes': reminderLeadMinutes,
    'reminderSent': reminderSent,
    'checkoutDueNotified': checkoutDueNotified,
  };

  RoomRecord checkedIn({
    required String guestName,
    required String guestPhone,
    required int guestId,
    required DateTime checkedInAt,
    required DateTime checkOutAt,
    required int reminderLeadMinutes,
  }) => RoomRecord(
    id: id,
    name: name,
    date: _dateString(checkedInAt),
    time: _timeString(checkedInAt),
    status: 'Occupied',
    guestName: guestName,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    stayMinutes: checkOutAt.difference(checkedInAt).inMinutes,
    checkOutAt: checkOutAt,
    reminderLeadMinutes: reminderLeadMinutes,
  );

  static String _dateString(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  static String _timeString(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

  RoomRecord withExtendedStay(DateTime checkOutAt) => RoomRecord(
    id: id,
    name: name,
    date: date,
    time: time,
    status: status,
    guestName: guestName,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    stayMinutes: checkedInAt == null
        ? stayMinutes
        : checkOutAt.difference(checkedInAt!).inMinutes,
    checkOutAt: checkOutAt,
    reminderLeadMinutes: reminderLeadMinutes,
  );

  RoomRecord withGuestName(String value) => RoomRecord(
    id: id,
    name: name,
    date: date,
    time: time,
    status: status,
    guestName: value,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    checkOutAt: checkOutAt,
    stayMinutes: stayMinutes,
    reminderLeadMinutes: reminderLeadMinutes,
  );

  RoomRecord withStatus(String value) => RoomRecord(
    id: id,
    name: name,
    date: date,
    time: time,
    status: value,
    guestName: guestName,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    checkOutAt: checkOutAt,
    stayMinutes: stayMinutes,
    reminderLeadMinutes: reminderLeadMinutes,
  );

  RoomRecord checkedOut() =>
      RoomRecord(id: id, name: name, date: date, time: time, status: 'Vacant');

  RoomRecord withReminderSent() => RoomRecord(
    id: id,
    name: name,
    date: date,
    time: time,
    status: status,
    guestName: guestName,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    checkOutAt: checkOutAt,
    stayMinutes: stayMinutes,
    reminderLeadMinutes: reminderLeadMinutes,
    reminderSent: true,
    checkoutDueNotified: checkoutDueNotified,
  );

  RoomRecord withCheckoutDueNotified() => RoomRecord(
    id: id,
    name: name,
    date: date,
    time: time,
    status: status,
    guestName: guestName,
    guestPhone: guestPhone,
    guestId: guestId,
    checkedInAt: checkedInAt,
    checkOutAt: checkOutAt,
    stayMinutes: stayMinutes,
    reminderLeadMinutes: reminderLeadMinutes,
    reminderSent: reminderSent,
    checkoutDueNotified: true,
  );
}

class StayHistoryRecord {
  const StayHistoryRecord({
    required this.room,
    required this.checkedOutAt,
    required this.roomChargeCents,
    required this.paymentsReceivedCents,
  });
  final RoomRecord room;
  final DateTime checkedOutAt;
  final int roomChargeCents;
  final int paymentsReceivedCents;
  int get balanceDueCents => roomChargeCents > paymentsReceivedCents
      ? roomChargeCents - paymentsReceivedCents
      : 0;
  Map<String, Object?> toJson() => {
    'room': room.toJson(),
    'checkedOutAt': checkedOutAt.toIso8601String(),
    'roomChargeCents': roomChargeCents,
    'paymentsReceivedCents': paymentsReceivedCents,
  };
  factory StayHistoryRecord.fromJson(Map<String, dynamic> j) =>
      StayHistoryRecord(
        room: RoomRecord.fromJson(j['room'] as Map<String, dynamic>),
        checkedOutAt: DateTime.parse(j['checkedOutAt'] as String),
        roomChargeCents: j['roomChargeCents'] as int,
        paymentsReceivedCents: j['paymentsReceivedCents'] as int,
      );
}

DateTime? _parseDateTime(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

String _normalizeLegacyRoomName(String name, int id) {
  const legacyNames = {'Room 101', 'Room 102', 'Room 201', 'Room 202'};
  if (id >= 1 && id <= 4 && legacyNames.contains(name)) {
    return 'ROOM ${id.toString().padLeft(3, '0')}';
  }
  return name;
}

class LodgeStore extends ChangeNotifier {
  LodgeStore._();

  static final LodgeStore instance = LodgeStore._();

  final List<GuestRecord> _guests = [];

  final List<RoomRecord> _rooms = List.generate(
    20,
    (index) => RoomRecord(
      id: index + 1,
      name: 'ROOM ${(index + 1).toString().padLeft(3, '0')}',
      date: _today,
      time: '12:00',
      status: 'Vacant',
    ),
  );
  final List<StayHistoryRecord> _history = [];
  final List<PaymentRecord> _payments = [];

  int _nextGuestId = 1;
  int _nextRoomId = 21;
  int _nextPaymentId = 1;
  bool _loaded = false;

  static String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  List<GuestRecord> get guests => List.unmodifiable(_guests);
  List<RoomRecord> get rooms => List.unmodifiable(_rooms);
  List<PaymentRecord> get payments => List.unmodifiable(_payments);
  List<StayHistoryRecord> get history => List.unmodifiable(_history);

  List<PaymentRecord> paymentsForDay(DateTime day) {
    final dailyPayments = _payments
        .where(
          (payment) =>
              payment.paidAt.year == day.year &&
              payment.paidAt.month == day.month &&
              payment.paidAt.day == day.day,
        )
        .toList();
    dailyPayments.sort((left, right) => right.paidAt.compareTo(left.paidAt));
    return List.unmodifiable(dailyPayments);
  }

  int totalPaymentsForDay(DateTime day) =>
      paymentsForDay(day)
          .fold(0, (total, payment) => total + payment.amountReceivedCents);

  int paymentsReceivedForStay(int roomId, DateTime stayStartedAt) => _payments
      .where(
        (payment) =>
            payment.roomId == roomId && payment.stayStartedAt == stayStartedAt,
      )
      .fold(0, (total, payment) => total + payment.amountReceivedCents);

  Future<void> load() async {
    if (_loaded) return;

    final storedData = readLodgeData();
    if (storedData != null) {
      final decoded = jsonDecode(storedData);
      if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
        throw const FormatException(
          'Saved lodge data has an unsupported format.',
        );
      }

      final savedGuests = decoded['guests'];
      final savedRooms = decoded['rooms'];
      final savedPayments = decoded['payments'] ?? const [];
      if (savedGuests is! List ||
          savedRooms is! List ||
          savedPayments is! List) {
        throw const FormatException('Saved lodge data is incomplete.');
      }

      _guests
        ..clear()
        ..addAll(
          savedGuests.map(
            (record) => GuestRecord.fromJson(record as Map<String, dynamic>),
          ),
        );
      _rooms
        ..clear()
        ..addAll(
          savedRooms.map(
            (record) => RoomRecord.fromJson(record as Map<String, dynamic>),
          ),
        );
      final demoGuestIds = _guests
          .where(
            (guest) =>
                (guest.name == 'Maria Santos' &&
                    guest.phone == '09171234567') ||
                (guest.name == 'John Dela Cruz' &&
                    guest.phone == '09182345678'),
          )
          .map((guest) => guest.id)
          .toSet();
      _guests.removeWhere((guest) => demoGuestIds.contains(guest.id));
      for (var index = 0; index < _rooms.length; index++) {
        final room = _rooms[index];
        if (room.guestId != null && demoGuestIds.contains(room.guestId)) {
          _rooms[index] = room.checkedOut();
        }
      }
      if (_rooms.length == 4 &&
          _rooms.every(
            (room) =>
                room.id >= 1 &&
                room.id <= 4 &&
                room.name == 'ROOM ${room.id.toString().padLeft(3, '0')}',
          )) {
        _rooms.addAll(
          List.generate(
            16,
            (index) => RoomRecord(
              id: index + 5,
              name: 'ROOM ${(index + 5).toString().padLeft(3, '0')}',
              date: _today,
              time: '12:00',
              status: 'Vacant',
            ),
          ),
        );
      }
      _history
        ..clear()
        ..addAll(
          ((decoded['history'] ?? const []) as List).map(
            (r) => StayHistoryRecord.fromJson(r as Map<String, dynamic>),
          ),
        );
      for (final stay in _history) {
        final guestIndex = _guests.indexWhere(
          (guest) =>
              (stay.room.guestId != null && guest.id == stay.room.guestId) ||
              guest.name == stay.room.guestName,
        );
        if (guestIndex == -1 || stay.room.checkedInAt == null) continue;
        final guest = _guests[guestIndex];
        if (guest.stays.any(
          (record) => record.checkedInAt == stay.room.checkedInAt,
        )) {
          continue;
        }
        _guests[guestIndex] = guest.withStay(
          GuestStayRecord(
            roomName: stay.room.name,
            checkedInAt: stay.room.checkedInAt!,
            scheduledCheckOutAt: stay.room.checkOutAt,
            checkedOutAt: stay.checkedOutAt,
            durationMinutes: stay.room.stayMinutes ?? 0,
            roomChargeCents: stay.roomChargeCents,
            paymentsReceivedCents: stay.paymentsReceivedCents,
          ),
        );
      }
      _payments
        ..clear()
        ..addAll(
          savedPayments.map(
            (record) => PaymentRecord.fromJson(record as Map<String, dynamic>),
          ),
        );
      _nextGuestId = decoded['nextGuestId'] as int? ?? 1;
      _nextRoomId = decoded['nextRoomId'] as int? ?? 21;
      if (_rooms.length >= 20 && _nextRoomId < 21) _nextRoomId = 21;
      _nextPaymentId = decoded['nextPaymentId'] as int? ?? 1;
      for (final payment in _payments) {
        if (payment.id >= _nextPaymentId) _nextPaymentId = payment.id + 1;
      }
    }

    _loaded = true;
    _persist();
    notifyListeners();
  }

  void _persist() {
    if (!_loaded) return;
    writeLodgeData(
      jsonEncode({
        'version': 1,
        'nextGuestId': _nextGuestId,
        'nextRoomId': _nextRoomId,
        'nextPaymentId': _nextPaymentId,
        'guests': _guests.map((guest) => guest.toJson()).toList(),
        'rooms': _rooms.map((room) => room.toJson()).toList(),
        'payments': _payments.map((payment) => payment.toJson()).toList(),
        'history': _history.map((stay) => stay.toJson()).toList(),
      }),
    );
  }

  RoomRecord? roomForGuest(int guestId) {
    for (final room in _rooms) {
      if (room.guestId == guestId && room.status == 'Occupied') return room;
    }
    return null;
  }

  void addGuest(String name, String phone) {
    _guests.insert(
      0,
      GuestRecord(id: _nextGuestId++, name: name, phone: phone),
    );
    _persist();
    notifyListeners();
  }

  void deleteGuest(int id) {
    final room = roomForGuest(id);
    if (room != null) {
      final roomIndex = _rooms.indexWhere((record) => record.id == room.id);
      if (roomIndex != -1) _rooms[roomIndex] = room.checkedOut();
    }
    _guests.removeWhere((guest) => guest.id == id);
    _persist();
    notifyListeners();
  }

  void addRoom({
    required String name,
    required String date,
    required String time,
    required String status,
  }) {
    _rooms.add(
      RoomRecord(
        id: _nextRoomId++,
        name: name,
        date: date,
        time: time,
        status: status,
      ),
    );
    _persist();
    notifyListeners();
  }

  void addPayment({
    required int roomId,
    required int amountTenderedCents,
    DateTime? paidAt,
  }) {
    final roomIndex = _rooms.indexWhere((room) => room.id == roomId);
    if (roomIndex == -1 || _rooms[roomIndex].status != 'Occupied') {
      throw StateError('That room is not currently occupied.');
    }

    final room = _rooms[roomIndex];
    final stayStartedAt = room.checkedInAt;
    final stayMinutes = room.stayMinutes;
    if (stayStartedAt == null ||
        stayMinutes == null ||
        room.guestName == null) {
      throw StateError('This room does not have a complete active stay.');
    }
    final priceCents = calculateRoomPriceCents(
      stayMinutes,
      roomNumber: room.id,
    );
    final alreadyReceived = paymentsReceivedForStay(room.id, stayStartedAt);
    final remainingDue = priceCents - alreadyReceived;
    if (remainingDue <= 0) {
      throw StateError('This stay is already fully paid.');
    }
    if (amountTenderedCents <= 0) {
      throw ArgumentError('Cash tendered must be greater than zero.');
    }
    final amountReceivedCents = amountTenderedCents > remainingDue
        ? remainingDue
        : amountTenderedCents;
    final changeCents = amountTenderedCents - amountReceivedCents;

    _payments.insert(
      0,
      PaymentRecord(
        id: _nextPaymentId++,
        roomId: room.id,
        roomName: room.name,
        guestName: room.guestName,
        priceCents: priceCents,
        amountReceivedCents: amountReceivedCents,
        amountTenderedCents: amountTenderedCents,
        changeCents: changeCents,
        stayMinutes: stayMinutes,
        stayStartedAt: stayStartedAt,
        balanceDueAfterCents: remainingDue - amountReceivedCents,
        paidAt: paidAt ?? DateTime.now(),
      ),
    );
    _persist();
    notifyListeners();
  }

  RoomRecord? activeRoomForPayment(PaymentRecord payment) {
    final roomIndex = _rooms.indexWhere((room) => room.id == payment.roomId);
    if (roomIndex == -1) return null;
    final room = _rooms[roomIndex];
    if (room.status != 'Occupied' ||
        room.checkedInAt != payment.stayStartedAt ||
        room.stayMinutes == null) {
      return null;
    }
    return room;
  }

  bool canEditPayment(PaymentRecord payment) =>
      activeRoomForPayment(payment) != null;

  void updatePayment(int paymentId, int amountTenderedCents) {
    final paymentIndex = _payments.indexWhere(
      (payment) => payment.id == paymentId,
    );
    if (paymentIndex == -1) throw StateError('Payment record was not found.');

    final payment = _payments[paymentIndex];
    final room = activeRoomForPayment(payment);
    if (room == null) {
      throw StateError(
        'Only payments for a current checked-in stay can be edited.',
      );
    }
    final stayMinutes = room.stayMinutes!;
    final priceCents = calculateRoomPriceCents(
      stayMinutes,
      roomNumber: room.id,
    );
    final alreadyReceived = paymentsReceivedForStay(
      room.id,
      payment.stayStartedAt,
    );
    final otherPayments = alreadyReceived - payment.amountReceivedCents;
    final remainingDue = priceCents - otherPayments;
    if (amountTenderedCents <= 0) {
      throw ArgumentError('Cash tendered must be greater than zero.');
    }
    final amountReceivedCents = amountTenderedCents > remainingDue
        ? remainingDue
        : amountTenderedCents;
    final changeCents = amountTenderedCents - amountReceivedCents;

    _payments[paymentIndex] = PaymentRecord(
      id: payment.id,
      roomId: room.id,
      roomName: room.name,
      guestName: room.guestName,
      priceCents: priceCents,
      amountReceivedCents: amountReceivedCents,
      amountTenderedCents: amountTenderedCents,
      changeCents: changeCents,
      stayMinutes: stayMinutes,
      stayStartedAt: payment.stayStartedAt,
      balanceDueAfterCents: remainingDue - amountReceivedCents,
      paidAt: payment.paidAt,
    );
    _recalculatePaymentBalances(
      roomId: room.id,
      stayStartedAt: payment.stayStartedAt,
      priceCents: priceCents,
      stayMinutes: stayMinutes,
    );
    _persist();
    notifyListeners();
  }

  void deletePayment(int paymentId) {
    final paymentIndex = _payments.indexWhere(
      (payment) => payment.id == paymentId,
    );
    if (paymentIndex == -1) return;

    final deletedPayment = _payments.removeAt(paymentIndex);
    final roomIndex = _rooms.indexWhere(
      (room) =>
          room.id == deletedPayment.roomId &&
          room.status == 'Occupied' &&
          room.checkedInAt == deletedPayment.stayStartedAt &&
          room.stayMinutes != null,
    );
    final room = roomIndex == -1 ? null : _rooms[roomIndex];
    _recalculatePaymentBalances(
      roomId: deletedPayment.roomId,
      stayStartedAt: deletedPayment.stayStartedAt,
      priceCents: room == null
          ? deletedPayment.priceCents
          : calculateRoomPriceCents(room.stayMinutes!, roomNumber: room.id),
      stayMinutes: room?.stayMinutes ?? deletedPayment.stayMinutes,
    );
    _persist();
    notifyListeners();
  }

  void _recalculatePaymentBalances({
    required int roomId,
    required DateTime stayStartedAt,
    required int priceCents,
    required int stayMinutes,
  }) {
    final indexes =
        [
          for (var index = 0; index < _payments.length; index++)
            if (_payments[index].roomId == roomId &&
                _payments[index].stayStartedAt == stayStartedAt)
              index,
        ]..sort(
          (left, right) =>
              _payments[left].paidAt.compareTo(_payments[right].paidAt),
        );

    var balance = priceCents;
    for (final index in indexes) {
      final payment = _payments[index];
      balance -= payment.amountReceivedCents;
      if (balance < 0) balance = 0;
      _payments[index] = PaymentRecord(
        id: payment.id,
        roomId: payment.roomId,
        roomName: payment.roomName,
        guestName: payment.guestName,
        priceCents: priceCents,
        amountReceivedCents: payment.amountReceivedCents,
        amountTenderedCents: payment.amountTenderedCents,
        changeCents: payment.changeCents,
        stayMinutes: stayMinutes,
        stayStartedAt: payment.stayStartedAt,
        balanceDueAfterCents: balance,
        paidAt: payment.paidAt,
      );
    }
  }

  void deleteRoom(int id) {
    _rooms.removeWhere((room) => room.id == id);
    _persist();
    notifyListeners();
  }

  void setRoomAvailability(int roomId, {required bool available}) {
    final index = _rooms.indexWhere((room) => room.id == roomId);
    if (index == -1) return;
    final room = _rooms[index];
    if (room.status == 'Occupied') return;
    _rooms[index] = room.withStatus(available ? 'Vacant' : 'Unavailable');
    _persist();
    notifyListeners();
  }

  String checkInWalkIn({
    required String name,
    required String phone,
    required int roomId,
    required DateTime checkOutAt,
    int reminderLeadMinutes = 15,
    DateTime? checkedInAt,
  }) {
    final roomIndex = _rooms.indexWhere((room) => room.id == roomId);
    if (roomIndex == -1 || _rooms[roomIndex].status != 'Vacant') {
      throw StateError('That room is no longer available.');
    }

    final now = checkedInAt ?? DateTime.now();
    if (!checkOutAt.isAfter(now)) {
      throw ArgumentError('Checkout must be later than check-in.');
    }

    final guestName = name.trim().isEmpty
        ? _nextAnonymousGuestName()
        : name.trim();
    final guest = GuestRecord(
      id: _nextGuestId++,
      name: guestName,
      phone: phone,
    );
    _guests.insert(0, guest);
    _rooms[roomIndex] = _rooms[roomIndex].checkedIn(
      guestName: guest.name,
      guestPhone: guest.phone,
      guestId: guest.id,
      checkedInAt: now,
      checkOutAt: checkOutAt,
      reminderLeadMinutes: reminderLeadMinutes,
    );
    _persist();
    notifyListeners();
    return guest.name;
  }

  String _nextAnonymousGuestName() {
    var largestNumber = 0;
    final expression = RegExp(r'^Anonymous\s+(\d+)$', caseSensitive: false);
    for (final guest in _guests) {
      final match = expression.firstMatch(guest.name.trim());
      final number = match == null ? null : int.tryParse(match.group(1)!);
      if (number != null && number > largestNumber) largestNumber = number;
    }
    return 'Anonymous ${largestNumber + 1}';
  }

  void extendStay(int roomId, DateTime checkOutAt) {
    final index = _rooms.indexWhere((room) => room.id == roomId);
    if (index == -1 || _rooms[index].status != 'Occupied') return;
    final room = _rooms[index];
    if (room.checkedInAt == null ||
        !checkOutAt.isAfter(room.checkOutAt ?? room.checkedInAt!)) {
      throw ArgumentError('Choose a later checkout time.');
    }
    _rooms[index] = room.withExtendedStay(checkOutAt);
    _persist();
    notifyListeners();
  }

  void editWalkInStay(
    int roomId, {
    required int newRoomId,
    required String guestName,
    required DateTime checkOutAt,
  }) {
    final index = _rooms.indexWhere((room) => room.id == roomId);
    if (index == -1 || _rooms[index].status != 'Occupied') {
      throw StateError('That stay is no longer active.');
    }
    final room = _rooms[index];
    final checkedInAt = room.checkedInAt;
    final cleanName = guestName.trim();
    if (cleanName.isEmpty) throw ArgumentError('Enter a guest name.');
    if (checkedInAt == null || !checkOutAt.isAfter(checkedInAt)) {
      throw ArgumentError('Checkout must be later than check-in.');
    }
    final destinationIndex = _rooms.indexWhere(
      (candidate) => candidate.id == newRoomId,
    );
    if (destinationIndex == -1 ||
        (newRoomId != room.id && _rooms[destinationIndex].status != 'Vacant')) {
      throw StateError('That room is no longer available.');
    }
    final destination = _rooms[destinationIndex];
    if (room.guestId != null) {
      final guestIndex = _guests.indexWhere(
        (guest) => guest.id == room.guestId,
      );
      if (guestIndex != -1) {
        _guests[guestIndex] = _guests[guestIndex].withName(cleanName);
      }
    }
    final updatedRoom = RoomRecord(
      id: destination.id,
      name: destination.name,
      date: room.date,
      time: room.time,
      status: 'Occupied',
      guestName: cleanName,
      guestPhone: room.guestPhone,
      guestId: room.guestId,
      checkedInAt: checkedInAt,
      checkOutAt: checkOutAt,
      stayMinutes: checkOutAt.difference(checkedInAt).inMinutes,
    );
    if (destination.id != room.id) _rooms[index] = room.checkedOut();
    _rooms[destinationIndex] = updatedRoom;
    final newPrice = calculateRoomPriceCents(
      updatedRoom.stayMinutes ?? 0,
      roomNumber: destination.id,
    );
    for (
      var paymentIndex = 0;
      paymentIndex < _payments.length;
      paymentIndex++
    ) {
      final payment = _payments[paymentIndex];
      if (payment.roomId != room.id || payment.stayStartedAt != checkedInAt) {
        continue;
      }
      _payments[paymentIndex] = PaymentRecord(
        id: payment.id,
        roomId: destination.id,
        roomName: destination.name,
        guestName: cleanName,
        priceCents: newPrice,
        amountReceivedCents: payment.amountReceivedCents,
        amountTenderedCents: payment.amountTenderedCents,
        changeCents: payment.changeCents,
        stayMinutes: updatedRoom.stayMinutes ?? 0,
        stayStartedAt: payment.stayStartedAt,
        balanceDueAfterCents: payment.balanceDueAfterCents,
        paidAt: payment.paidAt,
      );
    }
    _recalculatePaymentBalances(
      roomId: destination.id,
      stayStartedAt: checkedInAt,
      priceCents: newPrice,
      stayMinutes: updatedRoom.stayMinutes ?? 0,
    );
    _persist();
    notifyListeners();
  }

  void checkOut(int roomId, {DateTime? at}) {
    final index = _rooms.indexWhere((room) => room.id == roomId);
    if (index == -1 || _rooms[index].status != 'Occupied') return;
    final room = _rooms[index];
    final duration = (at ?? DateTime.now())
        .difference(room.checkedInAt ?? (at ?? DateTime.now()))
        .inMinutes;
    final charge = calculateRoomPriceCents(
      room.stayMinutes ?? duration,
      roomNumber: room.id,
    );
    final stay = RoomRecord(
      id: room.id,
      name: room.name,
      date: room.date,
      time: room.time,
      status: room.status,
      guestName: room.guestName,
      guestPhone: room.guestPhone,
      guestId: room.guestId,
      checkedInAt: room.checkedInAt,
      checkOutAt: room.checkOutAt,
      stayMinutes: duration,
    );
    _history.insert(
      0,
      StayHistoryRecord(
        room: stay,
        checkedOutAt: at ?? DateTime.now(),
        roomChargeCents: charge,
        paymentsReceivedCents: room.checkedInAt == null
            ? 0
            : paymentsReceivedForStay(room.id, room.checkedInAt!),
      ),
    );
    if (room.guestId != null && room.checkedInAt != null) {
      final guestIndex = _guests.indexWhere(
        (guest) => guest.id == room.guestId,
      );
      if (guestIndex != -1) {
        _guests[guestIndex] = _guests[guestIndex].withStay(
          GuestStayRecord(
            roomName: room.name,
            checkedInAt: room.checkedInAt!,
            scheduledCheckOutAt: room.checkOutAt,
            checkedOutAt: at ?? DateTime.now(),
            durationMinutes: duration,
            roomChargeCents: charge,
            paymentsReceivedCents: paymentsReceivedForStay(
              room.id,
              room.checkedInAt!,
            ),
          ),
        );
      }
    }
    _rooms[index] = room.checkedOut();
    _persist();
    notifyListeners();
  }

  void deleteHistoryRecord(StayHistoryRecord stay) {
    _history.removeWhere(
      (record) =>
          record.room.id == stay.room.id &&
          record.room.checkedInAt == stay.room.checkedInAt &&
          record.checkedOutAt == stay.checkedOutAt,
    );
    _persist();
    notifyListeners();
  }

  void deleteActiveStay(int roomId) {
    final index = _rooms.indexWhere((room) => room.id == roomId);
    if (index == -1 || _rooms[index].status != 'Occupied') return;
    _rooms[index] = _rooms[index].checkedOut();
    _persist();
    notifyListeners();
  }

  List<RoomRecord> checkOutReminders(DateTime now) {
    final reminders = <RoomRecord>[];
    for (var index = 0; index < _rooms.length; index++) {
      final room = _rooms[index];
      final checkout = room.checkOutAt;
      if (room.status != 'Occupied' || checkout == null || room.reminderSent) {
        continue;
      }

      final remaining = checkout.difference(now);
      if (remaining > Duration.zero &&
          remaining <= Duration(minutes: room.reminderLeadMinutes)) {
        reminders.add(room);
        _rooms[index] = room.withReminderSent();
      }
    }
    if (reminders.isNotEmpty) {
      _persist();
      notifyListeners();
    }
    return reminders;
  }

  List<RoomRecord> checkOutDueNotifications(DateTime now) {
    final dueRooms = <RoomRecord>[];
    for (var index = 0; index < _rooms.length; index++) {
      final room = _rooms[index];
      final checkout = room.checkOutAt;
      if (room.status != 'Occupied' ||
          checkout == null ||
          room.checkoutDueNotified ||
          now.isBefore(checkout)) {
        continue;
      }

      dueRooms.add(room);
      _rooms[index] = room.withCheckoutDueNotified();
    }

    if (dueRooms.isNotEmpty) {
      _persist();
      notifyListeners();
    }
    return dueRooms;
  }
}
