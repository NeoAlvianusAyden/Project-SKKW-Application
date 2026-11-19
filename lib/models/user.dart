import '../core/utils.dart';

class UserRegion {
  final int id;
  final String name;
  final int riskScore;
  final String riskStatus;

  UserRegion({required this.id, required this.name, required this.riskScore, required this.riskStatus});

  factory UserRegion.fromJson(Map<String, dynamic> j) => UserRegion(
        id: toInt(j['id']),
        name: j['name'].toString(),
        riskScore: toInt(j['risk_score']),
        riskStatus: (j['risk_status'] ?? '').toString().toLowerCase(),
      );
}

class AppUser {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final UserRegion? region;

  AppUser({required this.id, required this.name, this.email, this.phone, this.region});

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: toInt(j['id']),
        name: j['name'].toString(),
        email: j['email']?.toString(),
        phone: j['phone']?.toString(),
        region: j['region'] is Map ? UserRegion.fromJson(Map<String, dynamic>.from(j['region'])) : null,
      );
}
