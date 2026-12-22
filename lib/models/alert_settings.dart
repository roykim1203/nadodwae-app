// 데이터 모양 — server/db.json의 "settings" (알림 설정 스위치 2개)
class AlertSettings {
  const AlertSettings({this.onlyEligible = true, this.hideHiring = true});

  final bool onlyEligible; // 안 되는 공지(미해당 · 마감 · 다른 전공)는 알리지 않기
  final bool hideHiring; // 교원 채용 공고를 목록과 알림에서 숨기기

  /// 값이 없거나 형식이 틀리면 켜진 것으로 본다 (시드와 같은 기본값)
  static AlertSettings fromJson(Object? json) => json is! Map
      ? const AlertSettings()
      : AlertSettings(
          onlyEligible: json['onlyEligible'] != false,
          hideHiring: json['hideHiring'] != false,
        );

  Map<String, Object?> toJson() => {
    'onlyEligible': onlyEligible,
    'hideHiring': hideHiring,
  };
}
