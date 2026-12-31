import 'package:web/web.dart' as web;

const _storageKey = 'cbj_lodge_simulation_v1';

String? readLodgeData() => web.window.localStorage.getItem(_storageKey);

void writeLodgeData(String value) {
  web.window.localStorage.setItem(_storageKey, value);
}
