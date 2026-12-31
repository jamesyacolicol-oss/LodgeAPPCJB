import 'lodge_storage_stub.dart'
    if (dart.library.html) 'lodge_storage_web.dart'
    as storage;

String? readLodgeData() => storage.readLodgeData();

void writeLodgeData(String value) => storage.writeLodgeData(value);
