import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/kerawanan.dart';
import 'common.dart';

/// Pill kategori kerawanan; [kategori] null = data belum tersedia.
class KerawananPill extends StatelessWidget {
  const KerawananPill({super.key, required this.kategori, this.label});
  final String? kategori;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = SkkwColors.kerawananPill(kategori);
    return Pill(label: label ?? 'Belum tersedia', bg: bg, fg: fg);
  }
}

/// Pilihan jenis kerawanan (satu aktif pada satu waktu).
class JenisKerawananSwitch extends StatelessWidget {
  const JenisKerawananSwitch({super.key, required this.value, required this.onChanged});
  final JenisKerawanan value;
  final ValueChanged<JenisKerawanan> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: SkkwColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SkkwColors.line),
      ),
      child: Row(children: [
        for (final j in JenisKerawanan.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: j == value,
              label: j.judul,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onChanged(j),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: j == value ? SkkwColors.navy700 : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(j == value ? j.ikonTerpilih : j.ikon,
                        size: 18, color: j == value ? Colors.white : SkkwColors.inkMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        j.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: j == value ? Colors.white : SkkwColors.inkMuted,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Legenda choropleth; kategori dan rentang nilai berasal dari backend untuk jenis yang dipilih.
class KerawananLegend extends StatelessWidget {
  const KerawananLegend({super.key, required this.judul, required this.items});
  final String judul;
  final List<LegendaItem> items;

  @override
  Widget build(BuildContext context) {
    Widget row(Color c, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
        );
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SkkwColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SkkwColors.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(judul, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        for (final i in items) row(SkkwColors.kerawananColor(i.kategori), '${i.label} ${i.min}–${i.maks}'),
        row(SkkwColors.kerawananKosong, 'Belum tersedia'),
      ]),
    );
  }
}
