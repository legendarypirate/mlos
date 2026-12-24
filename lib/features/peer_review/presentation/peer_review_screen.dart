import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/services/realtime_socket.dart';
import 'package:skyradio/widgets/screen_header.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Энэ ажилтанд өнөөдөр аль хэдийн үнэлгээ өгсөн'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Үнэлгээ амжилттай илгээгдлээ'),
          backgroundColor: AppTheme.snackSuccess,
        ),
      );
      await _refreshAll();
    }
  }

  Future<void> _openReply(PeerReviewItem review) async {
    if (!review.canReply || review.reply != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хариу аль хэдийн бичигдсэн эсвэл боломжгүй'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хариу амжилттай илгээгдлээ'),
          backgroundColor: AppTheme.snackSuccess,
        ),
      );
      await _loadMine();
    }
  }

  @override
  Widget build(BuildContext context) {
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
        child: Column(
          children: [
            ScreenHeader(
              title: _headerTitle,
              showBack: true,
              onBack: _handleBack,
            ),
            if (!_authed)
              Expanded(
                child: Center(
                  child: Text(
                    'Нэвтэрсний дараа үнэлгээ өгөх боломжтой',
                    style: GoogleFonts.onest(color: AppTheme.mutedText),
                  ),
                ),
              )
            else ...[
              Container(
                color: AppTheme.cardBg,
                child: TabBar(
                  controller: _tabs,
                  labelColor: AppTheme.neon,
                  unselectedLabelColor: AppTheme.mutedText,
                  indicatorColor: AppTheme.neon,
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelStyle: GoogleFonts.onest(fontWeight: FontWeight.w800),
                  tabs: const [
                    Tab(text: 'Өгөх'),
                    Tab(text: 'Авсан'),
                    Tab(text: 'Өгсөн'),
                  ],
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
      return const Center(child: CircularProgressIndicator());
    }
    if (_peers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _peersError ??
                'Үнэлэх ажилтан олдсонгүй.\nТаны албан тушаалыг шууд удирдлагаар бүртгэсэн ажилтан байхгүй байна.',
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(color: AppTheme.mutedText),
          ),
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
      onRefresh: _refreshAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: visiblePeers.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Text(
              peerReviewTodayLabel(),
              style: GoogleFonts.onest(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.neon,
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
      return const Center(child: CircularProgressIndicator());
    }
    if (_received.isEmpty) {
      return Center(
        child: Text(
          'Танд ирсэн үнэлгээ байхгүй',
          style: GoogleFonts.onest(color: AppTheme.mutedText),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMine,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _received.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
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
      return const Center(child: CircularProgressIndicator());
    }
    if (_given.isEmpty) {
      return Center(
        child: Text(
          'Та одоогоор үнэлгээ өгөөгүй байна',
          style: GoogleFonts.onest(color: AppTheme.mutedText),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadMine,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _given.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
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
