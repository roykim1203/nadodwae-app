// 최신 공지 확인 — 데모 모드(아이폰 · 웹)에서 인터넷의 최신 공지를 확인한 결과와, 화면에 보일 말.

enum FeedState {
  checking, // 아직 확인하는 중 (오래 걸릴 때만 화면에 보인다)
  latest, // 최신 공지를 확인했다
  offline, // 인터넷이 없어 받지 못했다
  failed, // 인터넷은 되지만 받지 못했거나 쓸 수 없는 자료였다
}

/// 확인한 결과와 때. [at]은 마지막으로 확인을 마친 때(latest일 때만 있다)
typedef FeedCheck = ({FeedState state, DateTime? at});

/// 공지 화면 위쪽의 작은 글씨. 확인하지 못했으면 확인했다고 하지 않는다
String feedCheckText(FeedCheck check) {
  final at = check.at;
  String two(int n) => '$n'.padLeft(2, '0');
  return switch (check.state) {
    FeedState.latest when at != null =>
      '${at.month}/${at.day} ${two(at.hour)}:${two(at.minute)} 확인',
    FeedState.offline => '인터넷이 없어 저장된 공지를 보여 줘요',
    FeedState.failed => '최신 공지를 받지 못해 저장된 공지를 보여 줘요',
    _ => '최신 공지를 확인하고 있어요',
  };
}
