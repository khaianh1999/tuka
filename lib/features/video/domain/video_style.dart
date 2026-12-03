// ============================================================================
// VideoStyle – "chất" riêng của từng mẫu video
// ----------------------------------------------------------------------------
// Trước đây mọi mẫu chỉ khác nhau ở số giây mỗi ảnh nên video ra y hệt nhau.
// Mỗi mẫu giờ có một bộ phong cách:
//   layout      cách đặt ảnh: tràn khung / nền mờ / polaroid / khung trang trí
//   motion      chuyển động trong cảnh: Ken Burns, lùi dần, lia ngang, đứng yên
//   transitions danh sách hiệu ứng xfade, dùng lần lượt giữa các cảnh
//   grade       chỉnh màu ảnh: ấm, rực, hoài cổ, dịu, lạnh, đen trắng
//   particles   lớp hạt chuyển động phủ video: hoa đào/mai rơi, đèn lồng bay,
//               tuyết, tim, confetti, bóng bay, kim tuyến...
//   captions    chú thích "Tháng 3 · 2026" trên từng ảnh (kể lại cả năm)
//   intro/outro cảnh mở đầu (tên dịp + năm) và cảnh kết (lời nhắn)
//
// Nguồn: preset trong code theo id mẫu (32 mẫu hiện có) hoặc theo dịp lễ, rồi
// ghi đè bằng trường `style` của document videoTemplates (Firestore), vd:
//   "style": { "layout": "polaroid", "particles": "snow",
//              "transitions": ["slideleft", "slideright"], "grade": "vintage",
//              "motion": "kenburns", "titleFont": "GreatVibes",
//              "captions": true, "introTitle": "Năm {year}",
//              "introSubtitle": "của nhà mình", "outroFallback": "Chúc mừng năm mới",
//              "accent": "#E8B931", "paper": "#FFF6E5", "deep": "#5A0B12" }
// Nhờ vậy thêm mẫu mới chỉ cần thêm dữ liệu, không cần cập nhật app.
// {year} trong chữ = năm xuất hiện nhiều nhất trong các ảnh đã chọn.
// ============================================================================

import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';

enum PhotoLayout {
  /// Ảnh phủ kín khung 9:16 (cắt giữa).
  fullBleed('Tràn khung'),

  /// Ảnh hiện trọn vẹn, nền là chính ảnh đó làm mờ.
  blurFit('Nền mờ'),

  /// Ảnh in kiểu polaroid nghiêng nhẹ trên nền giấy, chú thích viết tay.
  polaroid('Polaroid'),

  /// Ảnh trong khung viền vàng trên nền màu dịp lễ, có họa tiết góc.
  framed('Khung trang trí');

  const PhotoLayout(this.label);
  final String label;
}

enum MotionStyle {
  /// Phóng to chậm (cảnh chẵn) / lùi dần (cảnh lẻ) – kiểu Ken Burns.
  kenBurns('Ken Burns'),
  zoomOut('Lùi dần'),

  /// Lia ngang, đổi chiều mỗi cảnh.
  pan('Lia ngang'),

  /// Phóng to rất nhẹ, hợp với polaroid/khung.
  gentle('Nhẹ nhàng'),
  still('Đứng yên');

  const MotionStyle(this.label);
  final String label;
}

enum ColorGrade { none, warm, vivid, vintage, soft, cool, mono }

enum ParticleKind {
  none(''),
  peach('Hoa đào rơi'),
  apricot('Hoa mai rơi'),
  lanterns('Đèn lồng bay'),
  sparkles('Kim tuyến lấp lánh'),
  fireworks('Pháo hoa'),
  snow('Tuyết rơi'),
  hearts('Tim bay'),
  confetti('Giấy màu'),
  balloons('Bóng bay'),
  phoenix('Hoa phượng rơi'),
  stars('Sao lấp lánh'),
  petals('Cánh hoa rơi');

  const ParticleKind(this.label);
  final String label;

  /// Hạt bay lên (đèn lồng, bóng bay...) hay rơi xuống.
  bool get rises => switch (this) {
        lanterns || sparkles || hearts || balloons || stars || fireworks => true,
        _ => false,
      };
}

/// Tên hiệu ứng xfade -> nhãn tiếng Việt (màn Chi tiết mẫu).
const kTransitionLabels = <String, String>{
  'fade': 'Mờ dần',
  'dissolve': 'Tan dần',
  'fadeblack': 'Mờ qua đen',
  'fadewhite': 'Lóe sáng',
  'slideleft': 'Lướt ngang',
  'slideright': 'Lướt ngang',
  'slideup': 'Lướt lên',
  'smoothleft': 'Trượt mềm',
  'smoothright': 'Trượt mềm',
  'smoothup': 'Trượt mềm',
  'circleopen': 'Mở tròn',
  'circlecrop': 'Thu tròn',
  'radial': 'Quét tròn',
  'wipeleft': 'Gạt ngang',
  'wipeup': 'Gạt lên',
  'zoomin': 'Phóng vào',
  'diagtl': 'Chéo góc',
  'hblur': 'Nhòe ngang',
  'pixelize': 'Điểm ảnh',
};

@immutable
class VideoStyle {
  const VideoStyle({
    this.layout = PhotoLayout.blurFit,
    this.motion = MotionStyle.kenBurns,
    this.transitions = const ['fade'],
    this.grade = ColorGrade.none,
    this.particles = ParticleKind.none,
    this.titleFont = 'NotoSerifDisplay',
    this.captionFont = 'BeVietnamPro',
    this.captions = true,
    this.accent = const Color(0xFFE8B931),
    this.paper = const Color(0xFFFFF6E5),
    this.deep = const Color(0xFF3A0A0E),
    this.introTitle = 'Năm {year}',
    this.introSubtitle = 'Một năm của nhà mình',
    this.outroFallback = 'Chúc mừng năm mới',
  });

  final PhotoLayout layout;
  final MotionStyle motion;
  final List<String> transitions;
  final ColorGrade grade;
  final ParticleKind particles;

  /// Font chữ mở đầu/kết thúc (font thư pháp tải từ Storage, hoặc font đóng gói).
  final String titleFont;

  /// Font chú thích tháng trên ảnh.
  final String captionFont;
  final bool captions;

  /// Màu nhấn (chữ, viền), màu giấy (nền polaroid), màu nền đậm (khung).
  final Color accent;
  final Color paper;
  final Color deep;
  final String introTitle;
  final String introSubtitle;

  /// Chữ cảnh cuối khi người dùng để trống lời nhắn.
  final String outroFallback;

  /// Thay `{year}` trong chữ mở đầu/kết thúc bằng năm của bộ ảnh.
  static String withYear(String text, int year) => text.replaceAll('{year}', '$year');

  /// Hiệu ứng chuyển cảnh thứ [k] (0 = giữa cảnh mở đầu và ảnh đầu tiên).
  String transitionAt(int k) => transitions.isEmpty ? 'fade' : transitions[k % transitions.length];

  /// Các nhãn hiệu ứng chuyển cảnh, bỏ trùng.
  List<String> get transitionLabels => {for (final t in transitions) kTransitionLabels[t] ?? t}.toList();

  VideoStyle copyWith({
    PhotoLayout? layout,
    MotionStyle? motion,
    List<String>? transitions,
    ColorGrade? grade,
    ParticleKind? particles,
    String? titleFont,
    String? captionFont,
    bool? captions,
    Color? accent,
    Color? paper,
    Color? deep,
    String? introTitle,
    String? introSubtitle,
    String? outroFallback,
  }) =>
      VideoStyle(
        layout: layout ?? this.layout,
        motion: motion ?? this.motion,
        transitions: transitions ?? this.transitions,
        grade: grade ?? this.grade,
        particles: particles ?? this.particles,
        titleFont: titleFont ?? this.titleFont,
        captionFont: captionFont ?? this.captionFont,
        captions: captions ?? this.captions,
        accent: accent ?? this.accent,
        paper: paper ?? this.paper,
        deep: deep ?? this.deep,
        introTitle: introTitle ?? this.introTitle,
        introSubtitle: introSubtitle ?? this.introSubtitle,
        outroFallback: outroFallback ?? this.outroFallback,
      );

  /// Phong cách của một mẫu: preset theo id -> preset theo dịp -> ghi đè từ [data].
  static VideoStyle resolve({
    required String templateId,
    String? occasion,
    Map<String, dynamic>? data,
  }) {
    final base = _byTemplate[templateId] ?? _byOccasion(occasion, templateId);
    return data == null || data.isEmpty ? base : base._merge(data);
  }

  VideoStyle _merge(Map<String, dynamic> m) {
    T? pick<T extends Enum>(List<T> values, Object? v) {
      if (v is! String) return null;
      final key = v.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
      for (final e in values) {
        if (e.name.toLowerCase() == key) return e;
      }
      return null;
    }

    Color? color(Object? v) {
      if (v is! String) return null;
      final hex = v.replaceFirst('#', '');
      final n = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
      return n == null ? null : Color(n);
    }

    String? str(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
    final tr = m['transitions'];
    return copyWith(
      layout: pick(PhotoLayout.values, m['layout']),
      motion: pick(MotionStyle.values, m['motion']),
      transitions: tr is List && tr.whereType<String>().isNotEmpty ? tr.whereType<String>().toList() : null,
      grade: pick(ColorGrade.values, m['grade']),
      particles: pick(ParticleKind.values, m['particles']),
      titleFont: str(m['titleFont']),
      captionFont: str(m['captionFont']),
      captions: m['captions'] is bool ? m['captions'] as bool : null,
      accent: color(m['accent']),
      paper: color(m['paper']),
      deep: color(m['deep']),
      introTitle: str(m['introTitle']),
      introSubtitle: m['introSubtitle'] is String ? m['introSubtitle'] as String : null,
      outroFallback: str(m['outroFallback']),
    );
  }

  // ---------------------------------------------------------------------------
  // Preset theo dịp (dùng cho mẫu mới chưa có preset riêng). Bố cục xoay vòng
  // theo id để 3 mẫu cùng dịp không giống nhau.
  // ---------------------------------------------------------------------------
  static VideoStyle _byOccasion(String? occasion, String templateId) {
    final o = occasion ?? '';
    final base = switch (o) {
      _ when o.startsWith('tet') => _tet,
      _ when o.startsWith('trung-thu') => _trungThu,
      _ when o.startsWith('giang-sinh') => _giangSinh,
      _ when o.startsWith('valentine') => _valentine,
      _ when o.startsWith('phu-nu-8-3') => _p83,
      _ when o.startsWith('phu-nu-20-10') => _p2010,
      _ when o.startsWith('tot-nghiep') => _totNghiep,
      _ when o.startsWith('khai-giang') => _khaiGiang,
      _ when o.startsWith('nha-giao') => _nhaGiao,
      _ when o.startsWith('sinh-nhat') => _sinhNhat,
      _ => const VideoStyle(outroFallback: 'Cảm ơn vì đã cùng nhau'),
    };
    final h = templateId.codeUnits.fold<int>(0, (a, c) => (a * 31 + c) & 0x7fffffff);
    const layouts = [PhotoLayout.blurFit, PhotoLayout.polaroid, PhotoLayout.framed];
    const motions = [MotionStyle.kenBurns, MotionStyle.gentle, MotionStyle.pan];
    return base.copyWith(layout: layouts[h % 3], motion: motions[(h ~/ 3) % 3]);
  }

  static const _tet = VideoStyle(
    particles: ParticleKind.peach,
    grade: ColorGrade.warm,
    titleFont: 'DancingScript',
    accent: Color(0xFFE8B931),
    paper: Color(0xFFFFF6E5),
    deep: Color(0xFF5A0B12),
  );
  static const _trungThu = VideoStyle(
    particles: ParticleKind.lanterns,
    grade: ColorGrade.warm,
    titleFont: 'Charm',
    transitions: ['fade', 'circleopen'],
    accent: Color(0xFFFFD56B),
    paper: Color(0xFFFBF1DC),
    deep: Color(0xFF1B2A4A),
    introTitle: 'Trung thu',
    introSubtitle: 'Rằm tháng Tám · {year}',
    outroFallback: 'Trung thu đoàn viên',
  );
  static const _giangSinh = VideoStyle(
    particles: ParticleKind.snow,
    grade: ColorGrade.cool,
    titleFont: 'GreatVibes',
    transitions: ['fadewhite', 'dissolve'],
    accent: Color(0xFFD4AF37),
    paper: Color(0xFFFAFAF7),
    deep: Color(0xFF1E5631),
    introTitle: 'Giáng sinh',
    introSubtitle: 'Mùa an lành {year}',
    outroFallback: 'Giáng sinh an lành',
  );
  static const _valentine = VideoStyle(
    particles: ParticleKind.hearts,
    grade: ColorGrade.soft,
    titleFont: 'GreatVibes',
    transitions: ['dissolve', 'circleopen'],
    accent: Color(0xFFE84A72),
    paper: Color(0xFFFFF1F3),
    deep: Color(0xFF8E1B3A),
    introTitle: 'Gửi người thương',
    introSubtitle: 'Valentine {year}',
    outroFallback: 'Yêu thương',
  );
  static const _p83 = VideoStyle(
    particles: ParticleKind.petals,
    grade: ColorGrade.soft,
    titleFont: 'AlexBrush',
    transitions: ['dissolve', 'smoothleft'],
    accent: Color(0xFFF4A7B9),
    paper: Color(0xFFFFF8FA),
    deep: Color(0xFF6B3A63),
    introTitle: 'Mừng 8/3',
    introSubtitle: 'Gửi những người phụ nữ thân yêu',
    outroFallback: 'Luôn xinh đẹp và hạnh phúc',
  );
  static const _p2010 = VideoStyle(
    particles: ParticleKind.petals,
    grade: ColorGrade.soft,
    titleFont: 'AlexBrush',
    transitions: ['fade', 'smoothup'],
    accent: Color(0xFFF4A7B9),
    paper: Color(0xFFFFF8FA),
    deep: Color(0xFF5B3A6B),
    introTitle: 'Mừng 20/10',
    introSubtitle: 'Cảm ơn vì luôn bên cạnh',
    outroFallback: 'Chúc mừng ngày Phụ nữ Việt Nam',
  );
  static const _totNghiep = VideoStyle(
    particles: ParticleKind.phoenix,
    grade: ColorGrade.vintage,
    titleFont: 'Charmonman',
    transitions: ['slideleft', 'fade'],
    accent: Color(0xFFE2492F),
    paper: Color(0xFFFFFDF7),
    deep: Color(0xFF5B4B8A),
    introTitle: 'Tốt nghiệp',
    introSubtitle: 'Khóa {year} · hẹn gặp lại',
    outroFallback: 'Hẹn gặp lại',
  );
  static const _khaiGiang = VideoStyle(
    particles: ParticleKind.balloons,
    grade: ColorGrade.vivid,
    titleFont: 'Pacifico',
    transitions: ['smoothup', 'wipeleft'],
    accent: Color(0xFFF2C94C),
    paper: Color(0xFFFFFFFF),
    deep: Color(0xFF2F80ED),
    introTitle: 'Năm học mới',
    introSubtitle: 'Ngày đầu đến trường',
    outroFallback: 'Chào năm học mới',
  );
  static const _nhaGiao = VideoStyle(
    particles: ParticleKind.petals,
    grade: ColorGrade.warm,
    titleFont: 'Charm',
    transitions: ['fade', 'wipeup'],
    accent: Color(0xFFF4C542),
    paper: Color(0xFFFBF8F1),
    deep: Color(0xFF2E4A3F),
    introTitle: 'Tri ân thầy cô',
    introSubtitle: 'Ngày Nhà giáo Việt Nam 20/11',
    outroFallback: 'Con cảm ơn thầy cô',
  );
  static const _sinhNhat = VideoStyle(
    particles: ParticleKind.confetti,
    grade: ColorGrade.vivid,
    titleFont: 'Pacifico',
    transitions: ['slideleft', 'slideright'],
    accent: Color(0xFFFFB84D),
    paper: Color(0xFFFFF7EE),
    deep: Color(0xFF4A2C6B),
    introTitle: 'Mừng sinh nhật',
    introSubtitle: 'Những khoảnh khắc đáng nhớ',
    outroFallback: 'Sinh nhật vui vẻ',
  );

  // ---------------------------------------------------------------------------
  // Preset riêng cho 32 mẫu đang có trên Firestore.
  // ---------------------------------------------------------------------------
  static final Map<String, VideoStyle> _byTemplate = {
    // --- Tết: 5 mẫu, mỗi mẫu một bố cục / chuyển động / hiệu ứng riêng ------
    'dao-no': _tet.copyWith(
      layout: PhotoLayout.blurFit,
      motion: MotionStyle.kenBurns,
      transitions: ['fade', 'dissolve'],
      particles: ParticleKind.peach,
      grade: ColorGrade.warm,
      titleFont: 'DancingScript',
      introTitle: 'Năm {year}',
      introSubtitle: 'Một năm của nhà mình',
    ),
    'den-do-don-xuan': _tet.copyWith(
      layout: PhotoLayout.framed,
      motion: MotionStyle.zoomOut,
      transitions: ['circleopen', 'radial', 'fadeblack'],
      particles: ParticleKind.lanterns,
      grade: ColorGrade.warm,
      titleFont: 'Pattaya',
      introTitle: 'Đón xuân',
      introSubtitle: 'Một năm rực rỡ của nhà mình',
    ),
    'giao-thua': _tet.copyWith(
      layout: PhotoLayout.fullBleed,
      motion: MotionStyle.pan,
      transitions: ['fadewhite', 'zoomin', 'smoothup'],
      particles: ParticleKind.fireworks,
      grade: ColorGrade.vivid,
      titleFont: 'NotoSerifDisplay',
      deep: const Color(0xFF0B0F24),
      introTitle: 'Giao thừa',
      introSubtitle: 'Khoảnh khắc năm {year}',
    ),
    'sum-vay': _tet.copyWith(
      layout: PhotoLayout.polaroid,
      motion: MotionStyle.gentle,
      transitions: ['slideleft', 'slideright'],
      particles: ParticleKind.apricot,
      grade: ColorGrade.vintage,
      titleFont: 'Charm',
      captionFont: 'BadScript',
      paper: const Color(0xFFF6E7C8),
      introTitle: 'Sum vầy',
      introSubtitle: 'Cả nhà mình, năm {year}',
    ),
    'gui-bo-me': _tet.copyWith(
      layout: PhotoLayout.blurFit,
      motion: MotionStyle.zoomOut,
      transitions: ['dissolve', 'fadeblack'],
      particles: ParticleKind.sparkles,
      grade: ColorGrade.soft,
      titleFont: 'BadScript',
      introTitle: 'Gửi bố mẹ',
      introSubtitle: 'Một năm con ở xa',
      outroFallback: 'Con nhớ nhà',
    ),

    // --- Trung thu ------------------------------------------------------------
    'trang-ram':
        _trungThu.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns, particles: ParticleKind.stars),
    'ong-sao': _trungThu.copyWith(
        layout: PhotoLayout.framed,
        motion: MotionStyle.zoomOut,
        particles: ParticleKind.lanterns,
        transitions: ['circleopen', 'radial']),
    'ruoc-den': _trungThu.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        particles: ParticleKind.lanterns,
        captionFont: 'BadScript',
        transitions: ['slideleft', 'slideright']),

    // --- Giáng sinh -------------------------------------------------------------
    'gs-cay-thong':
        _giangSinh.copyWith(layout: PhotoLayout.framed, motion: MotionStyle.zoomOut, particles: ParticleKind.sparkles),
    'gs-tuyet-roi':
        _giangSinh.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns, particles: ParticleKind.snow),
    'gs-hop-qua': _giangSinh.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        particles: ParticleKind.snow,
        captionFont: 'BadScript',
        transitions: ['slideleft', 'slideright']),

    // --- Valentine --------------------------------------------------------------
    'val-tim-hong': _valentine.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns),
    'val-thu-tay': _valentine.copyWith(layout: PhotoLayout.framed, motion: MotionStyle.zoomOut, titleFont: 'MsMadi'),
    'val-polaroid': _valentine.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        captionFont: 'BadScript',
        transitions: ['slideleft', 'slideright']),

    // --- 8/3 ----------------------------------------------------------------------
    'p83-tulip': _p83.copyWith(layout: PhotoLayout.framed, motion: MotionStyle.zoomOut),
    'p83-doa-hoa': _p83.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns),
    'p83-gui-me': _p83.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        captionFont: 'BadScript',
        introTitle: 'Gửi mẹ',
        introSubtitle: 'Mừng ngày 8/3'),

    // --- Tốt nghiệp -------------------------------------------------------------
    'tn-hoa-phuong':
        _totNghiep.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns, grade: ColorGrade.warm),
    'tn-luu-but': _totNghiep.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        captionFont: 'BadScript',
        introTitle: 'Lưu bút',
        transitions: ['slideleft', 'slideright']),
    'tn-ao-trang': _totNghiep.copyWith(
        layout: PhotoLayout.fullBleed,
        motion: MotionStyle.pan,
        grade: ColorGrade.mono,
        particles: ParticleKind.sparkles,
        introTitle: 'Áo trắng',
        transitions: ['fadewhite', 'dissolve']),

    // --- Khai giảng ----------------------------------------------------------------
    'kg-ngay-dau': _khaiGiang.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns),
    'kg-bong-bay': _khaiGiang.copyWith(layout: PhotoLayout.fullBleed, motion: MotionStyle.pan),
    'kg-cap-sach': _khaiGiang.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        particles: ParticleKind.confetti,
        captionFont: 'BadScript'),

    // --- 20/10 --------------------------------------------------------------------
    'p2010-hoa-hong': _p2010.copyWith(layout: PhotoLayout.framed, motion: MotionStyle.zoomOut),
    'p2010-gui-me': _p2010.copyWith(
        layout: PhotoLayout.polaroid,
        motion: MotionStyle.gentle,
        captionFont: 'BadScript',
        introTitle: 'Gửi mẹ',
        introSubtitle: 'Mừng ngày 20/10'),
    'p2010-nang-tho': _p2010.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns),

    // --- 20/11 --------------------------------------------------------------------
    'ng-bang-den': _nhaGiao.copyWith(
        layout: PhotoLayout.framed,
        motion: MotionStyle.zoomOut,
        particles: ParticleKind.sparkles,
        deep: const Color(0xFF1F3329)),
    'ng-hoa-cuc': _nhaGiao.copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns),
    'ng-tri-an': _nhaGiao.copyWith(layout: PhotoLayout.polaroid, motion: MotionStyle.gentle, captionFont: 'BadScript'),

    // --- Sinh nhật ------------------------------------------------------------------
    'sn-banh-kem': _sinhNhat.copyWith(
        layout: PhotoLayout.polaroid, motion: MotionStyle.gentle, captionFont: 'BadScript', grade: ColorGrade.warm),
    'sn-bong-bay': _sinhNhat.copyWith(
        layout: PhotoLayout.fullBleed,
        motion: MotionStyle.pan,
        particles: ParticleKind.balloons,
        transitions: ['smoothup', 'circleopen']),
    'sn-confetti': _sinhNhat
        .copyWith(layout: PhotoLayout.blurFit, motion: MotionStyle.kenBurns, transitions: ['zoomin', 'slideleft']),
  };
}
