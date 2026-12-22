// 앱 테마 — 색 · 글꼴 · 기본 모양을 이 파일 한 곳에서만 정한다. (기준: docs/design.md)
// 화면 코드에는 색 값이나 fontFamily를 직접 쓰지 않고, 아래 이름이나 테마를 쓴다.
import 'package:flutter/material.dart';

/// 색 — docs/design.md 3절 표와 같은 이름. 새 색이 필요하면 표에 먼저 추가한다.
abstract final class AppColors {
  static const navy = Color(0xFF003876); // 위쪽 띠 · 주 버튼 · 선택된 것
  static const navyDark = Color(0xFF00234E); // 새 공지 배너 배경
  static const sky = Color(0xFFD7E3FF); // 남색 위 강조 글자 · 형광펜 · 탭 표시
  static const text = Color(0xFF333333); // 본문 제목
  static const body = Color(0xFF434750); // 본문 설명
  static const muted = Color(0xFF6E6F74); // 날짜 · 보조 설명
  static const slate = Color(0xFF565F78); // 작은 라벨 · 알약 글자
  static const bgSoft = Color(0xFFF3F3F9); // 안 고른 칩 · 정보 상자
  static const line = Color(0xFFEBECF3); // 카드 테두리
  static const inputBg = Color(0xFFF8F9FC);
  static const inputLine = Color(0xFFE2E4EC);
  static const error = Color(0xFFB42318);
  static const errorBg = Color(0xFFFDE8E6); // 미충족 조건 아이콘 배경
  static const snack = Color(0xFF1A1C20); // 스낵바 배경
  static const unreadBg = Color(0xFFF5F8FF); // 읽지 않은 알림 줄
  static const unreadLine = Color(0xFFBEDBFF);
  static const newRing = Color(0xFFEEF4FF); // 새 공지 카드 바깥 테두리
  static const sheetHandle = Color(0xFFC9CAD3); // 바텀 시트 손잡이 · 점선 카드 테두리
  static const switchOff = Color(0xFF8B8C94);

  // 판정 배지 (docs/design.md 4절). 어느 판정에 쓰는지는 widgets/verdict_pill.dart가 정한다
  static const okBg = Color(0xFFDBEAFE); // 지원 가능
  static const okText = Color(0xFF1D4ED8);
  static const checkBg = Color(0xFFFEF3C7); // 확인 필요
  static const checkText = Color(0xFF92400E); // 확인 필요 글자 · 마감 7일 이내 D-day
  static const endedText = Color(0xFF5E5F64); // 마감 · 조건 미정리 글자
  static const rawLine = Color(0xFFB0B1B7); // 조건 미정리 테두리
  static const otherBg = Color(0xFFEEF0F6); // 다른 전공

  // 다크패턴 예시 상자 (docs/design.md 5절). 제목 글자는 checkText와 같은 색
  static const demoLine = Color(0xFFB45309);
  static const demoBg = Color(0xFFFFFBEB);

  /// 남색 띠에 겹친 흰 카드의 그림자
  static const cardShadow = [
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 10),
      blurRadius: 15,
      spreadRadius: -3,
    ),
    BoxShadow(
      color: Color(0x1A000000),
      offset: Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -4,
    ),
  ];
}

const _font = 'Paperlogy';
const _radius = BorderRadius.all(Radius.circular(12)); // 버튼 · 입력 칸

/// 버튼 · 칩처럼 글자 모양을 통째로 바꾸는 곳에 쓴다.
/// (이런 곳은 앱 기본 글꼴을 물려받지 않아서 글꼴 이름을 같이 넣는다)
TextStyle _style(double size, FontWeight weight, {Color? color}) => TextStyle(
  fontFamily: _font,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 20 / 14,
  leadingDistribution: TextLeadingDistribution.even,
);

OutlineInputBorder _inputBorder(Color color) => OutlineInputBorder(
  borderRadius: _radius,
  borderSide: BorderSide(color: color, width: 1.5),
);

/// 앱 전체 테마. main.dart의 MaterialApp에서 한 번만 쓴다. (라이트 모드만)
ThemeData buildAppTheme() {
  // 씨앗 색으로 자동 생성하지 않고, 표에 있는 색으로만 채운다
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.navy,
    onPrimary: Colors.white,
    primaryContainer: AppColors.sky,
    onPrimaryContainer: AppColors.navy,
    secondary: AppColors.navy,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.sky,
    onSecondaryContainer: AppColors.navy,
    error: AppColors.error,
    onError: Colors.white,
    surface: Colors.white,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.body,
    surfaceContainerHighest: AppColors.bgSoft,
    outline: AppColors.muted,
    outlineVariant: AppColors.line,
    inverseSurface: AppColors.snack, // 스낵바 배경
    onInverseSurface: Colors.white,
    inversePrimary: AppColors.sky, // 스낵바 버튼 글자
    surfaceTint: Colors.transparent,
  );

  // 굵기는 400 · 600 · 700 · 900만 쓴다. Material 기본값이 500인 글자는 400으로 바꾼다
  const regular = TextStyle(fontWeight: FontWeight.w400);

  final buttonShape = const RoundedRectangleBorder(borderRadius: _radius);
  const buttonSize = Size(64, 52); // 최소 높이 52 — 글자를 키우면 더 커진다
  final buttonText = _style(15, FontWeight.w700);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: _font,
    scaffoldBackgroundColor: Colors.white,
    textTheme: const TextTheme(
      titleMedium: regular,
      titleSmall: regular,
      labelLarge: regular,
      labelMedium: regular,
      labelSmall: regular,
    ),
    // PC 웹에서는 기본값이 버튼 · 칩을 더 작게 줄인다. 누르는 곳 44 이상을 지키려고 고정한다
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,

    // 칩: 높이 44(글자 줄 20 + 위아래 12씩), 완전히 둥글게
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.navy
            : AppColors.bgSoft,
      ),
      labelStyle: _style(
        13.5,
        FontWeight.w600,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.body,
        ),
      ).copyWith(height: 20 / 13.5), // 줄 높이 20을 지켜야 칩 높이가 44가 된다
      checkmarkColor: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),

    // 여러 칸 중 하나 고르기(국적): 칩과 같은 색, 높이 44 이상
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 8),
        ),
        side: const WidgetStatePropertyAll(
          BorderSide(color: AppColors.inputLine),
        ),
        textStyle: WidgetStatePropertyAll(_style(13.5, FontWeight.w700)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.navy
              : AppColors.bgSoft,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : AppColors.body,
        ),
      ),
    ),

    // 스위치: 색만 바꾼다. 못 누르는 상태는 Material 기본 흐린 색을 그대로 쓴다(null)
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled) ? null : Colors.white,
      ),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return null;
        return states.contains(WidgetState.selected)
            ? AppColors.navy
            : AppColors.switchOff;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? null : Colors.transparent,
      ),
    ),

    // 입력 칸: 높이 48(글자 24 + 위아래 12씩). 높이를 고정하지 않아 큰 글자도 잘리지 않는다
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: AppColors.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: _inputBorder(AppColors.inputLine),
      enabledBorder: _inputBorder(AppColors.inputLine),
      disabledBorder: _inputBorder(AppColors.inputLine),
      focusedBorder: _inputBorder(AppColors.navy),
      errorBorder: _inputBorder(AppColors.error),
      focusedErrorBorder: _inputBorder(AppColors.error),
      hintStyle: const TextStyle(color: AppColors.muted),
      helperStyle: _style(11.5, FontWeight.w400, color: AppColors.muted),
      errorStyle: _style(11.5, FontWeight.w400, color: AppColors.error),
    ),

    // 주 버튼: 남색 배경 · 흰 글자는 위 colorScheme에서 온다
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),

    // 보조 버튼: 흰 배경, 남색 테두리 · 글자
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: AppColors.navy,
            minimumSize: buttonSize,
            shape: buttonShape,
            textStyle: buttonText,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => BorderSide(
                color: states.contains(WidgetState.disabled)
                    ? AppColors.inputLine
                    : AppColors.navy,
              ),
            ),
          ),
    ),

    // 아래 탭 막대: 위 테두리(line)는 테마로 정할 수 없어 탭 화면을 만들 때 넣는다
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: Colors.white,
      elevation: 0,
      indicatorColor: AppColors.sky,
      indicatorShape: const StadiumBorder(),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.navy
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? _style(12, FontWeight.w700, color: AppColors.navy)
            : _style(12, FontWeight.w400, color: AppColors.muted),
      ),
    ),

    // 바텀 시트: 위쪽만 둥글게, 맨 위 손잡이 40×4
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      clipBehavior: Clip.antiAlias,
      showDragHandle: true,
      dragHandleColor: AppColors.sheetHandle,
      dragHandleSize: Size(40, 4),
    ),
  );
}
