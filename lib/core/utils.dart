import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

double toDouble(dynamic v) => v == null ? 0 : double.parse(v.toString());
double? toDoubleOrNull(dynamic v) => v == null ? null : double.tryParse(v.toString());
int toInt(dynamic v) => v == null ? 0 : (num.tryParse(v.toString()) ?? 0).round();

Future<void> telepon112() => launchUrl(Uri.parse('tel:112'));

Future<void> bukaArah(double lat, double lng) => launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'),
      mode: LaunchMode.externalApplication,
    );

DateTime? parseDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();

String formatTanggal(DateTime? d) =>
    d == null ? '-' : DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(d);

String waktuRelatif(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
  if (diff.inHours < 24) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  return DateFormat('d MMM yyyy', 'id_ID').format(d);
}

/// Ray casting point-in-polygon; sama dengan WilayahService di backend.
bool titikDalamPoligon(LatLng titik, List<LatLng> poligon) {
  var di = false;
  for (var i = 0, j = poligon.length - 1; i < poligon.length; j = i++) {
    final a = poligon[i];
    final b = poligon[j];
    if ((a.latitude > titik.latitude) != (b.latitude > titik.latitude) &&
        titik.longitude < (b.longitude - a.longitude) * (titik.latitude - a.latitude) / (b.latitude - a.latitude) + a.longitude) {
      di = !di;
    }
  }
  return di;
}

/// Ambil posisi GPS; melempar pesan (String) yang siap ditampilkan jika gagal.
/// [izinkanPosisiTerakhir] false = jangan pakai posisi lama bila fix GPS gagal (dipakai form laporan).
Future<Position> ambilLokasi({bool izinkanPosisiTerakhir = true}) async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw 'Layanan lokasi (GPS) belum aktif.';
  }
  var perm = await Geolocator.checkPermission();
  if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
  if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
    throw 'Izin lokasi ditolak. Aktifkan di pengaturan aplikasi.';
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  } catch (_) {
    final last = izinkanPosisiTerakhir ? await Geolocator.getLastKnownPosition() : null;
    if (last != null) return last;
    throw 'Lokasi belum didapat. Coba di tempat terbuka.';
  }
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFF8E1B12) : null,
      behavior: SnackBarBehavior.floating,
    ));
}
