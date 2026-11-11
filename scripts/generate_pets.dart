// ignore_for_file: prefer_interpolation_to_compose_strings, avoid_print
// Generator 20 pet original D'mals Signature.
//
// Satu tabel spesifikasi (_specs) → tiga keluaran:
//   1. assets/pets/<tier>_<slug>.svg            (gambar)
//   2. lib/minigame/pet_catalog.g.dart          (katalog di app)
//   3. supabase/migrations/20261111000100_seed_pets.sql (seed tabel `pets`)
//
// Jalankan dari root proyek:  dart run scripts/generate_pets.dart
// Gambar boleh ditimpa manual nanti (nama file sama) tanpa mengubah kode.
import 'dart:io';

// ── Palet hangat bertema roti (selaras brand cokelat/krem D'mals) ───────────
const _ink = '#3B2418';
const _crust = '#C68B59';
const _crustDark = '#8D5A35';
const _crumb = '#F6E3C5';
const _cream = '#FFF4E0';
const _choco = '#6B3E26';
const _cheese = '#F7C948';
const _cheeseDark = '#E0A82E';
const _pink = '#F4A7B9';
const _berry = '#C94F6D';
const _mint = '#A8DCC5';
const _gold = '#F2C14E';
const _goldDark = '#C98A1B';
const _flame = '#F08A3C';
const _syrup = '#B5651D';
const _blush = '#F28C8C';

class PetSpec {
  final String slug, name, tier, desc;
  final String Function() draw;
  const PetSpec(this.slug, this.name, this.tier, this.desc, this.draw);
}

// ── Bagian-bagian terparameter ──────────────────────────────────────────────
String _shadow([double rx = 34]) =>
    '<ellipse cx="64" cy="118" rx="$rx" ry="5" fill="$_ink" opacity=".12"/>';

String _face(double cx, double cy, {double gap = 13, double size = 1}) {
  final rx = 4.6 * size, ry = 5.6 * size;
  final l = cx - gap, r = cx + gap;
  return '<g>'
      '<ellipse cx="$l" cy="$cy" rx="$rx" ry="$ry" fill="$_ink"/>'
      '<ellipse cx="$r" cy="$cy" rx="$rx" ry="$ry" fill="$_ink"/>'
      '<circle cx="${l + 1.6 * size}" cy="${cy - 2 * size}" r="${1.8 * size}" fill="#fff"/>'
      '<circle cx="${r + 1.6 * size}" cy="${cy - 2 * size}" r="${1.8 * size}" fill="#fff"/>'
      '<ellipse cx="${l - 5}" cy="${cy + 8}" rx="4.5" ry="2.6" fill="$_blush" opacity=".55"/>'
      '<ellipse cx="${r + 5}" cy="${cy + 8}" rx="4.5" ry="2.6" fill="$_blush" opacity=".55"/>'
      '<path d="M${cx - 4} ${cy + 6} q2 3 4 0 q2 3 4 0" fill="none" stroke="$_ink" stroke-width="1.8" stroke-linecap="round"/>'
      '</g>';
}

String _feet(double y, {double spread = 14, String color = _crustDark}) =>
    '<ellipse cx="${64 - spread}" cy="$y" rx="7" ry="4.5" fill="$color"/>'
    '<ellipse cx="${64 + spread}" cy="$y" rx="7" ry="4.5" fill="$color"/>';

String _ears(String type, String color, {String inner = _pink}) {
  switch (type) {
    case 'cat':
      return '<path d="M34 50 L38 24 L56 40 Z" fill="$color"/><path d="M94 50 L90 24 L72 40 Z" fill="$color"/>'
          '<path d="M39 44 L41 31 L50 39 Z" fill="$inner"/><path d="M89 44 L87 31 L78 39 Z" fill="$inner"/>';
    case 'mouse':
      return '<circle cx="36" cy="46" r="13" fill="$color"/><circle cx="92" cy="46" r="13" fill="$color"/>'
          '<circle cx="36" cy="46" r="7" fill="$inner"/><circle cx="92" cy="46" r="7" fill="$inner"/>';
    case 'bunny':
      return '<ellipse cx="48" cy="24" rx="8" ry="22" fill="$color" transform="rotate(-12 48 24)"/>'
          '<ellipse cx="80" cy="24" rx="8" ry="22" fill="$color" transform="rotate(12 80 24)"/>'
          '<ellipse cx="48" cy="26" rx="3.5" ry="15" fill="$inner" transform="rotate(-12 48 26)"/>'
          '<ellipse cx="80" cy="26" rx="3.5" ry="15" fill="$inner" transform="rotate(12 80 26)"/>';
    case 'fox':
      return '<path d="M30 58 L30 26 L54 44 Z" fill="$color"/><path d="M98 58 L98 26 L74 44 Z" fill="$color"/>'
          '<path d="M35 50 L35 35 L47 44 Z" fill="$_cream"/><path d="M93 50 L93 35 L81 44 Z" fill="$_cream"/>';
    case 'horns':
      return '<path d="M44 40 Q38 22 46 16 Q46 30 52 38 Z" fill="$color"/><path d="M84 40 Q90 22 82 16 Q82 30 76 38 Z" fill="$color"/>';
  }
  return '';
}

String _sprinkles(List<List<num>> pos) {
  const colors = [_berry, _mint, _cheese, '#7FB3E8', _pink];
  final b = StringBuffer();
  for (var i = 0; i < pos.length; i++) {
    final p = pos[i];
    b.write('<rect x="${p[0]}" y="${p[1]}" width="7" height="2.6" rx="1.3" '
        'fill="${colors[i % colors.length]}" transform="rotate(${p[2]} ${p[0]} ${p[1]})"/>');
  }
  return b.toString();
}

String _crown(double cx, double y, {double s = 1}) {
  final w = 26 * s, h = 16 * s;
  final x = cx - w / 2;
  return '<path d="M$x ${y + h} L$x ${y + 4 * s} L${x + w * .25} ${y + 10 * s} L$cx $y '
      'L${x + w * .75} ${y + 10 * s} L${x + w} ${y + 4 * s} L${x + w} ${y + h} Z" '
      'fill="$_gold" stroke="$_goldDark" stroke-width="2" stroke-linejoin="round"/>'
      '<circle cx="$cx" cy="${y + 11 * s}" r="${2.6 * s}" fill="$_berry"/>';
}

String _aura() =>
    '<circle cx="64" cy="66" r="56" fill="none" stroke="$_gold" stroke-width="3" '
    'stroke-dasharray="4 7" stroke-linecap="round" opacity=".55"/>';

String _wing(String side, String color, String edge) {
  // side: 'l' | 'r'
  final p = side == 'l'
      ? 'M38 70 Q10 56 8 34 Q22 44 30 42 Q24 54 40 60 Z'
      : 'M90 70 Q118 56 120 34 Q106 44 98 42 Q104 54 88 60 Z';
  return '<path d="$p" fill="$color" stroke="$edge" stroke-width="2" stroke-linejoin="round"/>';
}

// ── Gambar tiap pet ──────────────────────────────────────────────────────────
String _tawarin() =>
    _shadow() +
    _feet(112) +
    '<path d="M30 110 V62 Q22 58 24 46 Q28 30 48 32 Q64 22 80 32 Q100 30 104 46 Q106 58 98 62 V110 Z" fill="$_crust"/>'
        '<path d="M37 104 V60 Q31 56 33 47 Q36 38 50 40 Q64 32 78 40 Q92 38 95 47 Q97 56 91 60 V104 Z" fill="$_crumb"/>' +
    _face(64, 72);

String _sprinkla() =>
    _shadow() +
    '<path d="M100 82 Q118 80 116 98" fill="none" stroke="$_pink" stroke-width="6" stroke-linecap="round"/>' +
    _sprinkles([
      [108, 86, 30],
      [113, 94, 70]
    ]) +
    '<path fill-rule="evenodd" d="M64 32 a42 40 0 1 0 0.1 0 Z M64 52 a10 8 0 1 1 -0.1 0 Z" fill="$_crust"/>'
        '<path fill-rule="evenodd" d="M30 70 Q24 40 64 36 Q104 40 98 70 Q94 80 86 74 Q78 82 70 76 Q62 84 54 76 Q46 82 40 74 Q34 82 30 70 Z M64 52 a10 8 0 1 1 -0.1 0 Z" fill="$_pink"/>' +
    _sprinkles([
      [40, 52, -20],
      [50, 44, 30],
      [80, 44, -40],
      [88, 56, 15],
      [76, 66, 60],
      [46, 64, -50]
    ]) +
    _face(64, 90, gap: 12);

String _paopao() =>
    _shadow(38) +
    '<ellipse cx="64" cy="80" rx="44" ry="36" fill="$_cream" stroke="#EAD7B8" stroke-width="2"/>'
        '<path d="M52 48 Q64 38 76 48 M58 46 Q64 54 70 46 M64 44 V52" fill="none" stroke="#E2CBA6" stroke-width="2.4" stroke-linecap="round"/>'
        '<circle cx="64" cy="58" r="3.5" fill="$_berry"/>' +
    _face(64, 82);

String _mocacing() =>
    _shadow() +
    '<path d="M96 96 Q122 92 112 66" fill="none" stroke="$_choco" stroke-width="8" stroke-linecap="round"/>' +
    _ears('cat', _choco) +
    '<ellipse cx="64" cy="78" rx="38" ry="36" fill="$_choco"/>'
        '<ellipse cx="64" cy="90" rx="22" ry="18" fill="#8A5A3C"/>'
        '<path d="M44 46 q6 6 12 0 M72 46 q6 6 12 0" fill="none" stroke="$_cream" stroke-width="3" stroke-linecap="round"/>' +
    _feet(112, color: '#4E2C1A') +
    _face(64, 76) +
    '<path d="M34 80 h-12 M34 86 h-11 M94 80 h12 M94 86 h11" stroke="$_cream" stroke-width="1.6" stroke-linecap="round"/>';

String _kejumi() =>
    _shadow() +
    '<path d="M98 98 Q120 104 118 84 Q116 72 106 76" fill="none" stroke="$_pink" stroke-width="3.5" stroke-linecap="round"/>' +
    _ears('mouse', _cheese) +
    '<path d="M24 108 L64 40 L104 108 Z" fill="$_cheese" stroke="$_cheeseDark" stroke-width="3" stroke-linejoin="round"/>'
        '<circle cx="52" cy="98" r="5" fill="$_cheeseDark"/><circle cx="84" cy="100" r="3.5" fill="$_cheeseDark"/><circle cx="72" cy="58" r="3" fill="$_cheeseDark"/>' +
    _feet(112, color: _cheeseDark) +
    _face(64, 80, gap: 11) +
    '<circle cx="64" cy="86" r="2.4" fill="$_berry"/>';

String _wafelo() {
  final g = StringBuffer();
  for (var i = 0; i < 3; i++) {
    final v = 46 + i * 18;
    g.write(
        '<path d="M$v 40 V104 M28 ${v + 6} H100" stroke="$_cheeseDark" stroke-width="3" opacity=".7"/>');
  }
  return _shadow() +
      _feet(112, color: _cheeseDark) +
      '<rect x="26" y="36" width="76" height="72" rx="16" fill="$_cheese"/>' +
      g.toString() +
      '<path d="M54 36 Q58 30 68 32 Q78 30 80 38 Q82 46 74 44 Q72 50 66 46 Q58 48 56 42 Z" fill="$_cream"/>' +
      '<rect x="40" y="62" width="48" height="26" rx="13" fill="$_cheese"/>' +
      _face(64, 72, gap: 12);
}

String _pretzi() =>
    _shadow(30) +
    '<path d="M40 104 Q20 70 44 52 Q64 40 64 70 Q64 40 84 52 Q108 70 88 104" fill="none" stroke="$_crustDark" stroke-width="15" stroke-linecap="round"/>'
        '<path d="M44 102 Q68 70 84 102" fill="none" stroke="$_crustDark" stroke-width="15" stroke-linecap="round"/>'
        '<path d="M40 104 Q20 70 44 52 Q64 40 64 70 Q64 40 84 52 Q108 70 88 104" fill="none" stroke="$_crust" stroke-width="9" stroke-linecap="round"/>'
        '<g fill="#fff"><rect x="36" y="64" width="3" height="3"/><rect x="88" y="62" width="3" height="3"/><rect x="58" y="58" width="3" height="3"/><rect x="70" y="56" width="3" height="3"/><rect x="50" y="96" width="3" height="3"/></g>'
        '<circle cx="64" cy="84" r="16" fill="$_crust"/>' +
    _face(64, 84, gap: 7, size: .75);

String _mufitopi() =>
    _shadow(30) +
    '<path d="M34 72 L42 112 H86 L94 72 Z" fill="$_pink"/>'
        '<path d="M46 74 L50 112 M58 74 L60 112 M70 74 L68 112 M82 74 L78 112" stroke="$_berry" stroke-width="2" opacity=".5"/>'
        '<path d="M28 74 Q24 46 50 42 Q64 30 78 42 Q104 46 100 74 Z" fill="$_choco"/>'
        '<rect x="46" y="18" width="36" height="24" rx="4" fill="$_ink"/><rect x="38" y="38" width="52" height="7" rx="3.5" fill="$_ink"/><rect x="46" y="32" width="36" height="5" fill="$_berry"/>' +
    _face(64, 88, gap: 11, size: .9);

String _kukichip() =>
    _shadow(36) +
    _feet(112) +
    '<path d="M64 26 Q86 24 98 40 Q110 56 104 78 Q98 100 76 108 Q52 112 36 98 Q20 84 24 62 Q28 34 64 26 Z" fill="$_crust"/>'
        '<g fill="$_choco"><circle cx="44" cy="48" r="5"/><circle cx="84" cy="44" r="4"/><circle cx="96" cy="70" r="5"/><circle cx="36" cy="82" r="4"/><circle cx="64" cy="102" r="4.5"/><circle cx="88" cy="94" r="3.5"/></g>' +
    _face(64, 70);

String _bagetto() =>
    _shadow(44) +
    '<g transform="rotate(-18 64 74)">'
        '<rect x="12" y="52" width="104" height="44" rx="22" fill="$_crust"/>'
        '<path d="M30 62 l8 -6 M50 62 l8 -6 M70 62 l8 -6 M90 62 l8 -6" stroke="$_crumb" stroke-width="4" stroke-linecap="round"/>'
        '</g>'
        '<ellipse cx="34" cy="108" rx="6" ry="4" fill="$_crustDark"/><ellipse cx="92" cy="98" rx="6" ry="4" fill="$_crustDark"/>' +
    _face(66, 78, gap: 11);

// ── Rare ────────────────────────────────────────────────────────────────────
String _kroci() =>
    _shadow() +
    '<g transform="translate(0 18)">' +
    _wing('l', _crumb, _crust) +
    _wing('r', _crumb, _crust) +
    '</g>' +
    '<path d="M22 88 Q22 46 64 40 Q106 46 106 88 Q94 74 82 80 Q74 70 64 78 Q54 70 46 80 Q34 74 22 88 Z" fill="$_crust"/>'
        '<path d="M40 50 Q46 66 46 80 M64 42 V78 M88 50 Q82 66 82 80" stroke="$_crustDark" stroke-width="2.5" fill="none" opacity=".6"/>'
        '<ellipse cx="64" cy="94" rx="30" ry="18" fill="$_crust"/>'
        '<path d="M58 70 L64 78 L70 70 Z" fill="$_flame"/>'
        '<path d="M52 110 v6 m-4 0 h8 M76 110 v6 m-4 0 h8" stroke="$_flame" stroke-width="3" stroke-linecap="round"/>' +
    _face(64, 60, gap: 12);

String _kelimaka() =>
    _shadow() +
    _ears('bunny', _pink, inner: _cream) +
    '<ellipse cx="64" cy="58" rx="40" ry="16" fill="$_pink"/>'
        '<rect x="26" y="66" width="76" height="12" rx="6" fill="$_cream"/>'
        '<ellipse cx="64" cy="92" rx="40" ry="18" fill="$_pink"/>'
        '<path d="M28 70 q6 4 12 0 q6 4 12 0 q6 4 12 0 q6 4 12 0 q6 4 12 0 q6 4 12 0" fill="none" stroke="#E98AA2" stroke-width="2"/>'
        '<circle cx="104" cy="92" r="7" fill="$_cream"/>' +
    _feet(112, color: '#E98AA2') +
    _face(64, 88, gap: 12) +
    '<path d="M88 46 q6 -8 12 0 q-6 6 -12 0" fill="$_berry"/>';

String _pankenaga() =>
    _shadow(40) +
    '<path d="M100 96 Q122 96 118 76 L124 72 L114 70" fill="none" stroke="$_crust" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>' +
    '<g transform="translate(0 22)">' +
    _wing('l', '#E7B07A', _crustDark) +
    '</g>' +
    _ears('horns', _cream) +
    '<ellipse cx="64" cy="100" rx="40" ry="12" fill="$_crust"/><ellipse cx="64" cy="94" rx="40" ry="10" fill="$_crumb"/>'
        '<ellipse cx="64" cy="84" rx="38" ry="12" fill="$_crust"/><ellipse cx="64" cy="78" rx="38" ry="10" fill="$_crumb"/>'
        '<ellipse cx="64" cy="62" rx="32" ry="24" fill="$_crust"/>'
        '<path d="M40 54 Q64 40 88 54 Q86 62 80 60 Q78 70 72 64 Q66 72 60 64 Q52 70 48 60 Q42 62 40 54 Z" fill="$_syrup"/>'
        '<rect x="56" y="42" width="16" height="9" rx="2" fill="$_cheese"/>' +
    _face(64, 68, gap: 11);

String _eklarubi() =>
    _shadow(40) +
    '<path d="M98 92 Q126 86 120 56 Q112 72 98 74 Z" fill="$_flame"/><path d="M116 62 Q120 58 120 56 Q110 66 112 68 Z" fill="$_cream"/>' +
    _ears('fox', _flame) +
    '<rect x="18" y="54" width="92" height="50" rx="25" fill="$_crust"/>'
        '<path d="M22 70 Q20 52 44 52 H84 Q108 52 106 70 Q100 76 92 70 Q84 78 76 70 Q68 78 60 70 Q52 78 44 70 Q36 78 28 70 Z" fill="$_choco"/>'
        '<path d="M46 88 Q64 104 82 88 Q64 98 46 88 Z" fill="$_cream"/>' +
    _feet(110, spread: 26) +
    _face(64, 80, gap: 13);

String _mochilon() =>
    _shadow(36) +
    '<path d="M94 96 Q120 98 118 78 Q116 64 104 68 Q96 74 104 80 Q110 80 108 76" fill="none" stroke="$_mint" stroke-width="7" stroke-linecap="round"/>'
        '<path d="M22 96 Q16 54 56 42 Q96 34 104 72 Q110 104 64 108 Q28 110 22 96 Z" fill="$_mint"/>'
        '<path d="M34 60 Q44 50 54 54 M70 46 Q82 44 90 52" stroke="#86C3A9" stroke-width="3" fill="none" stroke-linecap="round"/>'
        '<circle cx="38" cy="72" r="5" fill="$_pink" opacity=".7"/><circle cx="86" cy="92" r="4" fill="$_pink" opacity=".7"/>' +
    _feet(112, spread: 18, color: '#86C3A9') +
    _face(64, 78, gap: 15, size: 1.25);

// ── Legend ──────────────────────────────────────────────────────────────────
String _brionaga() =>
    _aura() +
    _shadow(38) +
    '<path d="M98 100 Q124 98 120 74 L126 68 L114 68" fill="none" stroke="$_goldDark" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>' +
    _wing('l', _gold, _goldDark) +
    _wing('r', _gold, _goldDark) +
    _ears('horns', _cream) +
    '<circle cx="64" cy="54" r="22" fill="$_gold"/>'
        '<ellipse cx="64" cy="88" rx="36" ry="26" fill="$_gold"/>'
        '<path d="M34 80 Q64 66 94 80 M38 96 Q64 84 90 96" stroke="$_goldDark" stroke-width="2.5" fill="none" opacity=".6"/>'
        '<circle cx="56" cy="44" r="5" fill="#fff" opacity=".45"/>' +
    _crown(64, 22, s: .8) +
    _feet(112, color: _goldDark) +
    _face(64, 58, gap: 10, size: .9);

String _paiBara() =>
    _aura() +
    _shadow(36) +
    '<path d="M40 64 Q4 54 6 22 Q20 36 30 34 Q22 48 44 56 Z" fill="$_flame" stroke="#D9622B" stroke-width="2"/>'
        '<path d="M88 64 Q124 54 122 22 Q108 36 98 34 Q106 48 84 56 Z" fill="$_flame" stroke="#D9622B" stroke-width="2"/>'
        '<path d="M56 30 Q58 12 64 8 Q66 20 72 14 Q76 24 70 32 Z" fill="$_flame"/><path d="M60 30 Q62 20 66 18 Q68 26 68 32 Z" fill="$_cheese"/>'
        '<path d="M26 82 Q26 36 64 32 Q102 36 102 82 Z" fill="$_crust"/>'
        '<path d="M22 82 H106 L98 108 H30 Z" fill="$_crustDark"/>'
        '<path d="M28 84 q6 6 12 0 q6 6 12 0 q6 6 12 0 q6 6 12 0 q6 6 12 0 q6 6 12 0 q6 6 12 0" fill="none" stroke="$_crust" stroke-width="4"/>'
        '<path d="M40 44 L52 76 M64 34 V76 M88 44 L76 76" stroke="$_crustDark" stroke-width="3" opacity=".5"/>'
        '<path d="M58 70 L64 78 L70 70 Z" fill="$_cheese"/>' +
    _face(64, 58, gap: 13);

String _lapicorn() =>
    _aura() +
    _shadow() +
    '<path d="M60 30 L66 4 L72 30 Z" fill="$_gold" stroke="$_goldDark" stroke-width="2" stroke-linejoin="round"/>'
        '<path d="M62 22 L70 18 M62 14 L69 11" stroke="$_goldDark" stroke-width="1.6"/>' +
    _ears('cat', _cream, inner: _pink) +
    '<rect x="26" y="34" width="76" height="76" rx="18" fill="$_cream"/>'
        '<rect x="26" y="58" width="76" height="12" fill="$_pink"/><rect x="26" y="70" width="76" height="12" fill="$_crumb"/><rect x="26" y="82" width="76" height="12" fill="$_mint"/>'
        '<path d="M26 52 Q24 34 44 34 H84 Q104 34 102 52 Q96 58 90 52 Q82 60 76 52 Q68 60 62 52 Q54 60 48 52 Q40 60 32 52 Z" fill="#B9A6E8"/>'
        '<path d="M100 40 Q118 52 108 74 Q120 84 104 98" fill="none" stroke="#B9A6E8" stroke-width="7" stroke-linecap="round"/>' +
    _feet(112, color: '#E9D3B0') +
    _face(64, 66, gap: 13, size: .9);

String _tartaruga() =>
    _aura() +
    _shadow(40) +
    '<ellipse cx="22" cy="92" rx="14" ry="11" fill="$_mint"/>'
        '<ellipse cx="34" cy="108" rx="9" ry="6" fill="#86C3A9"/><ellipse cx="94" cy="108" rx="9" ry="6" fill="#86C3A9"/>'
        '<path d="M110 96 L122 100 L110 102 Z" fill="#86C3A9"/>'
        '<rect x="32" y="82" width="80" height="22" rx="8" fill="$_crust"/><path d="M34 84 h76" stroke="$_cream" stroke-width="4"/>'
        '<rect x="42" y="62" width="60" height="22" rx="8" fill="$_pink"/><path d="M44 64 h56" stroke="$_cream" stroke-width="4"/>'
        '<rect x="52" y="44" width="40" height="20" rx="8" fill="$_cream"/>'
        '<circle cx="72" cy="40" r="6" fill="$_berry"/><path d="M72 34 q4 -6 8 -4" stroke="#5F8F4E" stroke-width="2" fill="none"/>'
        '<path d="M52 96 h4 M66 96 h4 M80 96 h4 M94 96 h4 M58 74 h4 M74 74 h4 M88 74 h4" stroke="$_gold" stroke-width="3" stroke-linecap="round"/>' +
    _crown(22, 70, s: .55) +
    _face(22, 92, gap: 5.5, size: .6);

String _rajaPanggang() {
  final mane = StringBuffer();
  for (var i = 0; i < 12; i++) {
    mane.write(
        '<ellipse cx="64" cy="22" rx="9" ry="14" fill="${i.isEven ? _flame : _syrup}" '
        'transform="rotate(${i * 30} 64 70)"/>');
  }
  return _aura() +
      _shadow(36) +
      mane.toString() +
      '<path d="M32 108 V64 Q26 58 30 46 Q36 34 52 38 Q64 30 76 38 Q92 34 98 46 Q102 58 96 64 V108 Z" fill="$_crustDark"/>'
          '<path d="M38 102 V62 Q34 56 37 49 Q42 42 54 45 Q64 39 74 45 Q86 42 91 49 Q94 56 90 62 V102 Z" fill="#E2A868"/>'
          '<path d="M46 92 l36 0 M50 98 l28 0" stroke="$_crustDark" stroke-width="2" opacity=".35"/>'
          '<ellipse cx="64" cy="84" rx="10" ry="7" fill="$_cream"/><path d="M60 80 L64 84 L68 80 Z" fill="$_ink"/>' +
      _crown(64, 18) +
      _face(64, 68, gap: 13);
}

// ── Tabel spesifikasi (sumber tunggal) ──────────────────────────────────────
const _specs = <PetSpec>[
  PetSpec('tawarin', 'Tawarin', 'common',
      'Roti tawar berkaki yang suka jalan-jalan.', _tawarin),
  PetSpec('sprinkla', 'Sprinkla', 'common',
      'Donat berekor sprinkle warna-warni.', _sprinkla),
  PetSpec('paopao', 'Paopao', 'common', 'Bakpao bulat yang empuk dan hangat.',
      _paopao),
  PetSpec('mocacing', 'Mocacing', 'common',
      'Kucing cokelat yang hobi tidur siang.', _mocacing),
  PetSpec('kejumi', 'Kejumi', 'common', 'Tikus keju yang tak pernah lapar.',
      _kejumi),
  PetSpec('wafelo', 'Wafelo', 'common', 'Wafel kotak dengan mentega di kepala.',
      _wafelo),
  PetSpec(
      'pretzi', 'Pretzi', 'common', 'Pretzel mungil bertabur garam.', _pretzi),
  PetSpec('mufitopi', 'Mufitopi', 'common', 'Muffin cokelat bertopi tinggi.',
      _mufitopi),
  PetSpec('kukichip', 'Kukichip', 'common', 'Cookie choco-chip yang renyah.',
      _kukichip),
  PetSpec('bagetto', 'Bagetto', 'common', 'Baguette kecil yang selalu siaga.',
      _bagetto),
  PetSpec(
      'kroci', 'Kroci', 'rare', 'Burung croissant bersayap renyah.', _kroci),
  PetSpec('kelimaka', 'Kelimaka', 'rare', 'Kelinci macaron berisi krim manis.',
      _kelimaka),
  PetSpec('pankenaga', 'Pankenaga', 'rare',
      'Naga pancake kecil bermandi sirup.', _pankenaga),
  PetSpec('eklarubi', 'Eklarubi', 'rare', 'Rubah eclair berlapis cokelat.',
      _eklarubi),
  PetSpec(
      'mochilon', 'Mochilon', 'rare', 'Bunglon mochi yang kenyal.', _mochilon),
  PetSpec('brionaga', 'Brionaga', 'legend', 'Naga brioche emas penjaga oven.',
      _brionaga),
  PetSpec('pai-bara', 'Pai Bara', 'legend',
      'Burung api dari pai yang baru matang.', _paiBara),
  PetSpec('lapicorn', 'Lapicorn', 'legend',
      'Unicorn kue lapis berwarna pelangi.', _lapicorn),
  PetSpec('tartaruga', 'Tartaruga', 'legend',
      'Kura-kura tart bertingkat yang bijak.', _tartaruga),
  PetSpec('raja-panggang', 'Raja Panggang', 'legend',
      'Singa roti panggang bermahkota.', _rajaPanggang),
];

String _fileName(PetSpec s) => '${s.tier}_${s.slug.replaceAll('-', '_')}.svg';

void main() {
  final assetDir = Directory('assets/pets')..createSync(recursive: true);
  for (final s in _specs) {
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">'
        '<title>${s.name}</title>${s.draw()}</svg>\n';
    File('${assetDir.path}/${_fileName(s)}').writeAsStringSync(svg);
  }

  final dart = StringBuffer()
    ..writeln(
        '// GENERATED by scripts/generate_pets.dart — jangan diedit manual.')
    ..writeln("import 'minigame_models.dart';")
    ..writeln()
    ..writeln('const kPetCatalog = <PetSpecies>[');
  for (var i = 0; i < _specs.length; i++) {
    final s = _specs[i];
    dart.writeln(
        "  PetSpecies(id: ${i + 1}, slug: '${s.slug}', name: '${s.name}', "
        "tier: PetTier.${s.tier}, image: 'assets/pets/${_fileName(s)}', "
        "description: '${s.desc}'),");
  }
  dart.writeln('];');
  File('lib/minigame/pet_catalog.g.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync(dart.toString());

  final sql = StringBuffer()
    ..writeln('-- GENERATED by scripts/generate_pets.dart — seed katalog pet.')
    ..writeln('insert into public.pets (id, slug, name, tier, image) values');
  for (var i = 0; i < _specs.length; i++) {
    final s = _specs[i];
    sql.write(
        "  (${i + 1}, '${s.slug}', '${s.name}', '${s.tier}', 'assets/pets/${_fileName(s)}')");
    sql.writeln(i == _specs.length - 1 ? '' : ',');
  }
  sql.writeln(
      'on conflict (id) do update set slug = excluded.slug, name = excluded.name,');
  sql.writeln('  tier = excluded.tier, image = excluded.image;');
  File('supabase/migrations/20261111000100_seed_pets.sql')
    ..createSync(recursive: true)
    ..writeAsStringSync(sql.toString());

  stdout.writeln('Generated ${_specs.length} pets.');
}
