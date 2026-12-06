import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/models.dart';
import 'accessory_bodies.dart';
import 'pet_bodies.dart';

class _Pal {
  final String m1, m2, mid, dark, belly;
  const _Pal(this.m1, this.m2, this.mid, this.dark, this.belly);
}

const Map<String, _Pal> _asli = {
  'kucing': _Pal('#FFC08A', '#E5884A', '#E5884A', '#C9682F', '#FFF1E3'),
  'kelinci': _Pal('#FFFFFF', '#E9E2F0', '#FFFFFF', '#B9AEC9', '#FFFFFF'),
  'anjing': _Pal('#F2C894', '#C98A50', '#D9A066', '#8A5230', '#FFF8EF'),
  'penguin': _Pal('#4A587F', '#1F2742', '#2A3352', '#2A3352', '#FFFFFF'),
  'beruang': _Pal('#C48D5E', '#8A5934', '#9C6A42', '#9C6A42', '#D9A97C'),
  'rubah': _Pal('#FF9F55', '#D9621F', '#D9621F', '#3A2A2A', '#FFF6EC'),
  'unicorn': _Pal('#FFFFFF', '#E6DAFA', '#EFE7FD', '#B79CF0', '#FFFFFF'),
};

/// Skin dari desain. `skin_*` adalah id item di server.
const Map<String, _Pal> _skin = {
  'salju': _Pal('#FFFFFF', '#E4DEEC', '#EEE9F4', '#B9AEC9', '#FFFFFF'),
  'arang': _Pal('#6B6878', '#3E3B4A', '#4F4C5C', '#2A2833', '#CFCAD8'),
  'abu': _Pal('#C9CED8', '#8F96A6', '#A5ACBA', '#6E7484', '#F1F2F6'),
  'cokelat': _Pal('#B98A62', '#7A4E2E', '#8F5F3A', '#5A3A22', '#EBD3B8'),
  'karamel': _Pal('#EBB27A', '#B9783E', '#C98C54', '#8A5230', '#FBE8D2'),
  'stroberi': _Pal('#FFC6D6', '#F28AA8', '#F5A0B8', '#D9467A', '#FFF0F4'),
  'mint': _Pal('#BDEBDD', '#6FC1A8', '#86CDB7', '#3E9A80', '#F0FBF7'),
  'lavender': _Pal('#DCCFF7', '#A48FE0', '#B8A6EA', '#7A5AF8', '#F3EEFF'),
  'galaksi': _Pal('#8C7BE8', '#3E2E7A', '#5B47A6', '#2B2443', '#D9D2FF'),
};

/// id skin server ("skin_salju") -> kunci palet ("salju"). "asli" tetap "asli".
String skinKey(String id) => id.startsWith('skin_') ? id.substring(5) : id;

/// Warna pratinjau skin (untuk bulatan di Lemari): [terang, gelap].
List<Color> skinSwatch(String id, {String species = 'kucing'}) {
  final k = skinKey(id);
  final p = _skin[k] ?? _asli[species] ?? _asli['kucing']!;
  return [_c(p.m1), _c(p.mid)];
}

Color _c(String hex) => Color(int.parse('FF${hex.substring(1)}', radix: 16));

final Map<String, String> _petCache = {};

String petSvg(String species, String skin) {
  final sp = petBodies.containsKey(species) ? species : 'kucing';
  final sk = skinKey(skin);
  return _petCache.putIfAbsent('$sp|$sk', () {
    final base = _asli[sp]!;
    final over = _skin[sk];
    final p = over == null
        ? base
        : _Pal(over.m1, over.m2, sp == 'kelinci' ? over.m1 : over.mid, over.dark, over.belly);
    final body = petBodies[sp]!
        .replaceAll('@M1@', p.m1)
        .replaceAll('@M2@', p.m2)
        .replaceAll('@MID@', p.mid)
        .replaceAll('@DARK@', p.dark)
        .replaceAll('@BELLY@', p.belly);
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 180 170">'
        '<defs>'
        '<radialGradient id="pm-x" cx="0.38" cy="0.3" r="0.82"><stop offset="0" stop-color="${p.m1}"/><stop offset="1" stop-color="${p.m2}"/></radialGradient>'
        '<radialGradient id="pc-x" cx="0.38" cy="0.3" r="0.85"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#E9E2F0"/></radialGradient>'
        '</defs>'
        '<ellipse cx="90" cy="163" rx="54" ry="6" fill="#231C3D" fill-opacity="0.12"/>'
        '$body</svg>';
  });
}

class PetView extends StatelessWidget {
  const PetView({super.key, required this.species, this.skin = 'asli', this.size = 180});
  final String species;
  final String skin;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        petSvg(species, skin),
        width: size,
        height: size * 170 / 180,
        semanticsLabel: 'Pet $species',
      );
}

/// id item di server -> nama gambar di desain.
const Map<String, String> _itemArt = {
  'topi_kupluk': 'beanie',
  'pita': 'pitarambut',
  'topi_koboi': 'baret',
  'topi_penyihir': 'penyihir',
  'mahkota': 'mahkota',
  'kacamata_bulat': 'bulat',
  'kumis_palsu': 'kumis',
  'kacamata_hati': 'hati',
  'kacamata_hitam': 'hitam',
  'syal': 'syal',
  'dasi_kupu': 'pita',
  'kalung_lonceng': 'lonceng',
  'kalung_mutiara': 'mutiara',
  'kaos_polos': 'kaos',
  'overall': 'sweater',
  'hoodie': 'hoodie',
  'kimono': 'jas',
  'jubah_super': 'jubah',
  'jas': 'vampir', // Baju Vampir (id server 'jas'); kimono tetap pakai gambar 'jas'
  'sandal_jepit': 'selop',
  'sepatu_kets': 'sneaker',
  'sepatu_bot': 'bot',
  'sepatu_roda': 'roda',
};

String? artIdFor(String? itemId) {
  if (itemId == null || itemId.isEmpty) return null;
  final a = _itemArt[itemId] ?? itemId;
  return accessoryBodies.containsKey(a) ? a : null;
}

final Map<String, String> _accCache = {};

String _accSvg(String art, bool thumb) {
  return _accCache.putIfAbsent('$art|$thumb', () {
    var vb = '0 0 180 170';
    if (thumb) {
      final b = accessoryThumbBox[accessorySlot[art] ?? ''];
      if (b != null) vb = b.join(' ');
    }
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$vb">${accessoryBodies[art]}</svg>';
  });
}

class AccessoryView extends StatelessWidget {
  const AccessoryView({super.key, required this.itemId, this.size = 190, this.thumb = false});
  final String? itemId;
  final double size;
  final bool thumb;

  @override
  Widget build(BuildContext context) {
    final art = artIdFor(itemId);
    if (art == null) return const SizedBox.shrink();
    return SvgPicture.string(
      _accSvg(art, thumb),
      width: thumb ? 64 : size,
      height: thumb ? 42 : size * 170 / 180,
    );
  }
}

/// Pet lengkap dengan aksesori yang dipakai (urutan tumpukan sama dengan desain).
class DressedPet extends StatelessWidget {
  const DressedPet({super.key, required this.species, required this.outfit, this.skin, this.size = 190});
  final String species;
  final Outfit outfit;
  final String? skin; // menimpa outfit.skin (untuk pratinjau)
  final double size;

  @override
  Widget build(BuildContext context) {
    final h = size * 170 / 180;
    Widget acc(String? id) => id == null ? const SizedBox.shrink() : AccessoryView(itemId: id, size: size);
    return SizedBox(
      width: size,
      height: h,
      child: Stack(clipBehavior: Clip.none, children: [
        PetView(species: species, skin: skin ?? outfit.skin, size: size),
        acc(outfit.body),
        acc(outfit.feet),
        acc(outfit.neck),
        acc(outfit.head),
        acc(outfit.face),
      ]),
    );
  }
}
