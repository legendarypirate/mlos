import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/realtime_socket.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';

import '../../../shared/department_groups.dart';
import '../data/peer_review_models.dart';
import '../data/peer_review_repository.dart';
import 'widgets/give_peer_review_sheet.dart';
import 'widgets/peer_review_format.dart';
import 'widgets/peer_tile.dart';
import 'widgets/reply_peer_review_sheet.dart';
import 'widgets/review_card.dart';

class PeerReviewScreen extends StatefulWidget {
  const PeerReviewScreen({
    super.key,
    this.repository = const PeerReviewRepository(),
  });

  final PeerReviewRepository repository;

  @override
  State<PeerReviewScreen> createState() => _PeerReviewScreenState();
}

class _PeerReviewScreenState extends State<PeerReviewScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  bool _authed = false;
  bool _loadingPeers = false;
  bool _loadingMine = false;
  String? _peersError;
  final Set<String> _reviewedPeerIdsToday = {};
  List<PeerEmployee> _peers = [];
  List<PeerReviewItem> _given = [];
  List<PeerReviewItem> _received = [];
  String? _peerDepartmentKey;
  String? _peerDepartmentLabel;

  PeerReviewRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging && _tabs.index != 0 && mounted) {
        setState(() {
          _peerDepartmentKey = null;
          _peerDepartmentLabel = null;
        });
      }
    });
    RealtimeSocket.instance.addNotificationListener(_onRealtimeNotification);
    _init();
  }

  @override
  void dispose() {
    RealtimeSocket.instance.removeNotificationListener(_onRealtimeNotification);
    _tabs.dispose();
    super.dispose();
  }

  void _onRealtimeNotification(Map<String, dynamic> notification) {
    final type = notification['type']?.toString() ?? '';
    if (type != 'peer_review_created' && type != 'peer_review_replied') return;
    if (!mounted) return;
    _refreshAll();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final hasSession = token != null && token.isNotEmpty;
    setState(() => _authed = hasSession);
    if (hasSession) {
      await Future.wait([_loadPeers(), _loadMine()]);
    }
  }

  Future<void> _loadPeers() async {
    setState(() {
      _loadingPeers = true;
      _peersError = null;
    });
    final result = await _repo.fetchPeers();
    if (!mounted) return;
    setState(() {
      _peers = result.peers;
      _peersError = result.error;
      _reviewedPeerIdsToday
        ..clear()
        ..addAll(
          result.peers.where((p) => p.reviewedToday).map((p) => p.id),
        );
      _loadingPeers = false;
    });
  }

  Future<void> _loadMine() async {
    setState(() => _loadingMine = true);
    final mine = await _repo.fetchMine();
    if (!mounted) return;
    setState(() {
      _given = mine.given;
      _received = mine.received;
      _loadingMine = false;
    });
  }

  Future<void> _refreshAll() async {
    await Future.wait([_loadPeers(), _loadMine()]);
  }

  void _handleBack() {
    if (_tabs.index == 0 && _peerDepartmentKey != null) {
      setState(() {
        _peerDepartmentKey = null;
        _peerDepartmentLabel = null;
      });
      return;
    }
    Navigator.pop(context);
  }

  String get _headerTitle {
    if (_tabs.index == 0 && _peerDepartmentLabel != null) {
      return _peerDepartmentLabel!;
    }
    return 'Үнэлгээ';
  }

  bool _isReviewedToday(PeerEmployee peer) {
    return peer.reviewedToday || _reviewedPeerIdsToday.contains(peer.id);
  }

  Future<void> _openGiveReview(PeerEmployee peer) async {
    if (_isReviewedToday(peer)) {
      showAppSnack(context, 'Энэ ажилтанд өнөөдөр аль хэдийн үнэлгээ өгсөн');
      return;
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => GivePeerReviewSheet(
        peerName: peer.displayName,
        peerPosition: peer.position ?? 'Ажилтан',
        peerId: peer.id,
        repository: _repo,
      ),
    );

    if (submitted == true && mounted) {
      setState(() {
        _reviewedPeerIdsToday.add(peer.id);
        final i = _peers.indexWhere((p) => p.id == peer.id);
        if (i >= 0) {
          _peers[i] = _peers[i].copyWith(reviewedToday: true);
        }
      });
      showAppSnack(context, 'Үнэлгээ амжилттай илгээгдлээ', ok: true);
      await _refreshAll();
    }
  }

  Future<void> _openReply(PeerReviewItem review) async {
    if (!review.canReply || review.reply != null) {
      showAppSnack(context, 'Хариу аль хэдийн бичигдсэн эсвэл боломжгүй');
      return;
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => ReplyPeerReviewSheet(
        reviewId: review.id,
        reviewerName: review.reviewer?.displayName ?? '—',
        score: review.score,
        reviewDate: review.reviewDate,
        comment: review.comment,
        repository: _repo,
      ),
    );

    if (submitted == true && mounted) {
      showAppSnack(context, 'Хариу амжилттай илгээгдлээ', ok: true);
      await _loadMine();
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final canPopScreen = !(_tabs.index == 0 && _peerDepartmentKey != null);

    return PopScope(
      canPop: canPopScreen,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: _headerTitle,
              showBack: true,
              onBack: _handleBack,
            ),
            if (!_authed)
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Нэвтэрсний дараа үнэлгээ өгөх боломжтой',
                  ),
                ),
              )
            else ...[
              // 3 tabs: segmented control, still driven by the TabController
              // (so swiping the pages below keeps working).
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: AnimatedBuilder(
                  animation: _tabs,
                  builder: (context, _) => SegmentedTabs<int>(
                    segments: const [
                      (0, 'Өгөх'),
                      (1, 'Авсан'),
                      (2, 'Өгсөн'),
                    ],
                    selected: _tabs.index,
                    onChanged: (i) => _tabs.animateTo(i),
                  ),
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _buildPeersTab(),
                    _buildReceivedTab(),
                    _buildGivenTab(),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildPeersTab() {
    if (_loadingPeers) {
      return Center(child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (_peers.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.groups_outlined,
          title: _peersError ??
              'Үнэлэх ажилтан олдсонгүй.\nТаны албан тушаалыг шууд удирдлагаар бүртгэсэн ажилтан байхгүй байна.',
        ),
      );
    }
    final slices = buildDepartmentSlices<PeerEmployee>(
      items: _peers,
      departmentId: (p) => p.departmentId,
      departmentName: (p) => p.departmentName,
    );
    if (_peerDepartmentKey == null) {
      return RefreshIndicator(
        color: AppTheme.accent,
        onRefresh: _refreshAll,
        child: DepartmentPickerList(
          slices: slices,
          onSelect: (slice) {
            setState(() {
              _peerDepartmentKey = slice.key;
              _peerDepartmentLabel = slice.name;
            });
          },
        ),
      );
    }

    final visiblePeers = filterItemsByDepartmentKey<PeerEmployee>(
      items: _peers,
      departmentKey: _peerDepartmentKey!,
      departmentId: (p) => p.departmentId,
    );

    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _refreshAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: visiblePeers.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                peerReviewTodayLabel(),
                style: GoogleFonts.onest(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
            );
          }
          final peer = visiblePeers[index - 1];
          final done = _isReviewedToday(peer);
          return PeerTile(
            peer: peer,
            reviewed: done,
            onTap: () => _openGiveReview(peer),
          );
        },
      ),
    );
  }

  Widget _buildReceivedTab() {
    if (_loadingMine) {
      return Center(child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (_received.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.star_outline_rounded,
          title: 'Танд ирсэн үнэлгээ байхгүй',
        ),
      );
    }
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _loadMine,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _received.length,
        separatorBuilder: (_, __) => const SizedBox.shrink(),
        itemBuilder: (context, index) {
          final row = _received[index];
          return ReviewCard(
            item: row,
            counterpartName: row.reviewer?.displayName ?? '—',
            showReplyButton: true,
            onReply: () => _openReply(row),
          );
        },
      ),
    );
  }

  Widget _buildGivenTab() {
    if (_loadingMine) {
      return Center(child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (_given.isEmpty) {
      return Center(
        child: EmptyState(
          icon: Icons.star_outline_rounded,
          title: 'Та одоогоор үнэлгээ өгөөгүй байна',
        ),
      );
    }
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _loadMine,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _given.length,
        separatorBuilder: (_, __) => const SizedBox.shrink(),
        itemBuilder: (context, index) {
          final row = _given[index];
          return ReviewCard(
            item: row,
            counterpartName: row.reviewee?.displayName ?? '—',
          );
        },
      ),
    );
  }
}
