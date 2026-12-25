import 'package:flutter/material.dart';
import '../models/media_models.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../theme.dart';

class DiscoverScreen extends StatefulWidget {
  final AppState state;
  final ApiService api;

  const DiscoverScreen({
    super.key,
    required this.state,
    required this.api,
  });

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<ShortVideo> _searchResults = [];
  bool _searching = false;
  bool _hasSearched = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _hasSearched = false;
        _searchResults = [];
      });
      return;
    }
    setState(() {
      _searching = true;
      _hasSearched = true;
    });
    final res = await widget.api.searchShorts(query: q, rows: 10, page: 1);
    if (mounted) {
      setState(() {
        _searchResults = res;
        _searching = false;
      });
    }
  }

  void _showAddUrlDialog() {
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    String category = 'Action';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: YoColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add Direct Video URL',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Paste any direct watermark-free .mp4 link you own or have permission to watch & save offline.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: YoColors.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'Clip title (e.g., Epic Stunt Reel)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  hintText: 'https://example.com/clip.mp4',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['Action', 'Fighting', 'Comedy', 'Entertainment', 'Stunts']
                    .map(
                      (c) => ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        selectedColor: YoColors.primary,
                        onSelected: (_) => setModalState(() => category = c),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: YoColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final url = urlCtrl.text.trim();
                    if (!url.startsWith('http')) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter a valid http/https URL.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    widget.state.addCustomShort(
                      title: titleCtrl.text,
                      url: url,
                      category: category,
                    );
                  },
                  icon: const Icon(Icons.play_circle_fill_rounded),
                  label: const Text(
                    'Add & Play in Shorts',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAboutSheet() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: YoColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 34,
                height: 34,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'About YO shorts v1.1',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: const Text(
          'YO shorts v1.1.0 brings action, fighting, comedy, and entertainment shorts up to 1080p HD plus full-length online music!\n\n'
          '• Quality Adjuster: Switch video quality (Auto / 1080p / 720p / 480p / 360p) live or pick download quality.\n'
          '• Fighting & Superhero Shorts: Features public-domain & Creative Commons fight/superhero clips (copyrighted movies like Spider-Man or Avengers are not hosted or scraped).\n'
          '• Full-Length Songs: Default music search uses Audius open full-length tracks (2–6+ min), plus Internet Archive free CC MP3s and iTunes 30s previews for commercial chart hits.\n'
          '• Downloads save inside the app and export to Movies/YO shorts & Music/YO shorts.',
          style: TextStyle(fontSize: 13, height: 1.45, color: YoColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it', style: TextStyle(color: YoColors.primary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final videos = _hasSearched ? _searchResults : widget.state.allShorts;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Row(
                children: [
                  const Text(
                    'Discover',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _showAddUrlDialog,
                    tooltip: 'Add Direct MP4 URL',
                    icon: const Icon(
                      Icons.add_link_rounded,
                      color: YoColors.secondary,
                    ),
                  ),
                  IconButton(
                    onPressed: _showAboutSheet,
                    tooltip: 'About YO shorts',
                    icon: const Icon(
                      Icons.info_outline_rounded,
                      color: YoColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search box
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: _search,
                decoration: InputDecoration(
                  hintText: 'Search comedy, action, stunts, Chaplin…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _hasSearched
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _searchCtrl.clear();
                            _search('');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          // Category hero cards
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.05,
                children: [
                  _CategoryCard(
                    title: 'Action Clips',
                    subtitle: 'Fights • Sci-Fi • Spy',
                    icon: Icons.local_fire_department_rounded,
                    gradient: YoColors.actionGradient,
                    onTap: () {
                      widget.state.setShortCategory('Action');
                      widget.state.setTab(0);
                    },
                  ),
                  _CategoryCard(
                    title: 'Comedy Vault',
                    subtitle: 'Unlimited Laughs',
                    icon: Icons.mood_rounded,
                    gradient: YoColors.comedyGradient,
                    onTap: () {
                      widget.state.setShortCategory('Comedy');
                      widget.state.setTab(0);
                    },
                  ),
                  _CategoryCard(
                    title: 'Entertainment',
                    subtitle: 'Shorts for Everyone',
                    icon: Icons.auto_awesome_rounded,
                    gradient: YoColors.entertainmentGradient,
                    onTap: () {
                      widget.state.setShortCategory('Entertainment');
                      widget.state.setTab(0);
                    },
                  ),
                  _CategoryCard(
                    title: 'Add Own URL',
                    subtitle: 'Direct MP4 / No WM',
                    icon: Icons.add_circle_outline_rounded,
                    gradient: YoColors.stuntsGradient,
                    onTap: _showAddUrlDialog,
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 22, 16, 10),
              child: Text(
                _hasSearched
                    ? 'Search Results (${videos.length})'
                    : 'Featured Watermark-Free Clips',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          if (_searching)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(42),
                child: Center(
                  child: CircularProgressIndicator(color: YoColors.primary),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.72,
                ),
                itemCount: videos.length,
                itemBuilder: (_, i) {
                  final v = videos[i];
                  final isDl = widget.state.downloads.isVideoDownloaded(v.id);
                  return GestureDetector(
                    onTap: () => widget.state.openVideoInShorts(v),
                    child: Container(
                      decoration: BoxDecoration(
                        color: YoColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: YoColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (v.thumbnailUrl.isNotEmpty)
                            Image.network(
                              v.thumbnailUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _thumbFallback(v),
                            )
                          else
                            _thumbFallback(v),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.transparent, Colors.black87],
                                stops: [0.45, 1.0],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${v.category} • ${v.maxQualityLabel}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          if (isDl)
                            const Positioned(
                              top: 8,
                              right: 8,
                              child: Icon(
                                Icons.offline_pin_rounded,
                                color: YoColors.emerald,
                                size: 22,
                              ),
                            ),
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: 10,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  v.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${formatCount(v.views)} views • ${v.approxBytes > 0 ? formatBytes(v.approxBytes) : "MP4"}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }

  Widget _thumbFallback(ShortVideo v) {
    return Container(
      decoration: BoxDecoration(
        gradient: v.category == 'Action'
            ? YoColors.actionGradient
            : (v.category == 'Comedy'
                ? YoColors.comedyGradient
                : YoColors.entertainmentGradient),
      ),
      child: const Center(
        child: Icon(
          Icons.play_circle_fill_rounded,
          size: 46,
          color: Colors.white70,
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
