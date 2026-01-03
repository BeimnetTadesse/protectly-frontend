import 'dart:io';

class ApiConfig {
  static String get baseUrl {
    if (Platform.isAndroid) {
      // If running on an emulator, use 10.0.2.2
      // If running on a real device, use your Mac IP
      // You can also detect this via IP or an environment variable
      return "http://192.168.206.61:8000"; // real device
    } else {
      return "http://10.0.2.2:8000"; // emulator
    }
  }
}
