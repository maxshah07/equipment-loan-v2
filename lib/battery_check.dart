import 'package:battery_plus/battery_plus.dart';

class BatteryCheck {
  Future<int> readBatteryLevel() async {
    final battery = Battery();
    return await battery.batteryLevel;
  }

  Future<bool?> canUseCamera() async {
    try {
      final int batteryLevel = await readBatteryLevel();
      return batteryLevel >= 15;
    } catch (e) {
      return null;
    }
  }
}
