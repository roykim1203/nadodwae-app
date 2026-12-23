// 데이터 모양 — server/db.json의 "settings" (알림 설정 스위치)
class AlertSettings {
  const AlertSettings({
    this.onlyEligible = true,
    this.hideHiring = true,
    this.deadlineAlert = false,
  });

  final bool onlyEligible; // 안 되는 공지(미해당 · 마감 · 다른 전공)는 알리지 않기
  final bool hideHiring; // 교원 채용 공고를 목록과 알림에서 숨기기
  final bool deadlineAlert; // 마감 알림 받기. 권한을 물어야 해서 처음에는 꺼 둔다

  /// 스위치 하나만 바꾼 새 값
  AlertSettings copyWith({
    bool? onlyEligible,
    bool? hideHiring,
    bool? deadlineAlert,
  }) => AlertSettings(
    onlyEligible: onlyEligible ?? this.onlyEligible,
    hideHiring: hideHiring ?? this.hideHiring,
    deadlineAlert: deadlineAlert ?? this.deadlineAlert,
  );

  /// 값이 없거나 형식이 틀리면 시드와 같은 기본값으로 본다
  static AlertSettings fromJson(Object? json) => json is! Map
      ? const AlertSettings()
      : AlertSettings(
          onlyEligible: json['onlyEligible'] != false,
          hideHiring: json['hideHiring'] != false,
          deadlineAlert: json['deadlineAlert'] == true,
        );

  Map<String, Object?> toJson() => {
    'onlyEligible': onlyEligible,
    'hideHiring': hideHiring,
    'deadlineAlert': deadlineAlert,
  };
}
