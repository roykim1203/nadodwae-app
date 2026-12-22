// 화면 1 — 목록: json-server GET → FutureBuilder로 로딩 · 오류 · 빈 · 데이터 4상태
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../models/notice.dart';
import '../viewmodels/notice_view_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/motion.dart';
import '../widgets/state_views.dart';
import 'notice_detail_screen.dart';

/// StatelessWidget: 이 화면은 상태를 직접 갖지 않는다. 상태는 NoticeViewModel(Provider)에 있다.
class NoticeListScreen extends StatelessWidget {
  const NoticeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: ViewModel이 notifyListeners()하면 이 화면이 다시 그려진다
    final vm = context.watch<NoticeViewModel>();

    return Scaffold(
      appBar: AppBar(
        // 데모 사이트(서버 없음)에서는 제목에 표시해 json-server 버전과 헷갈리지 않게 한다
        title: Text(demoMode ? '나도돼 · 데모' : '나도돼'),
        actions: [
          // 즐겨찾기 수 — 상세 화면에서 바꿔도 여기 숫자가 같이 바뀐다 (Provider 공유)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Chip(
              avatar: const Icon(Icons.favorite, size: 18),
              label: Text('${vm.favoriteCount}'),
            ),
          ),
          IconButton(
            tooltip: '새로고침',
            icon: const Icon(Icons.refresh),
            onPressed: vm.load,
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: FutureBuilder<List<Notice>>(
        future: vm.noticesFuture,
        builder: (context, snapshot) {
          // ① 로딩
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          // ② 오류
          if (snapshot.hasError) {
            return ErrorView(message: '${snapshot.error}', onRetry: vm.load);
          }
          final notices = snapshot.data ?? const <Notice>[];
          // ③ 빈
          if (notices.isEmpty) return const EmptyView();
          // ④ 데이터
          return RefreshIndicator(
            onRefresh: () async => vm.load(),
            child: ListView.builder(
              itemCount: notices.length,
              itemBuilder: (context, i) => NoticeTile(notices[i]),
            ),
          );
        },
      ),
    );
  }
}

/// 공지 한 줄. 하트는 ViewModel의 즐겨찾기 상태를 읽는다.
class NoticeTile extends StatelessWidget {
  const NoticeTile(this.notice, {super.key});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticeViewModel>();
    final fav = vm.isFavorite(notice.id);
    return ListTile(
      // Hero: 목록의 아이콘이 상세 화면 위쪽 큰 아이콘으로 이어진다
      leading: Hero(
        tag: 'notice-icon-${notice.id}',
        child: const CircleAvatar(child: Icon(Icons.article_outlined)),
      ),
      title: Text(notice.title),
      subtitle: Text('${notice.category} · ${notice.date}'),
      trailing: IconButton(
        tooltip: fav ? '즐겨찾기 해제' : '즐겨찾기',
        icon: Icon(fav ? Icons.favorite : Icons.favorite_border),
        color: fav ? Colors.pink : null,
        onPressed: () => vm.toggleFavorite(notice.id),
      ),
      onTap: () => Navigator.of(
        context,
      ).push(motionRoute(context, NoticeDetailScreen(notice: notice))),
    );
  }
}
