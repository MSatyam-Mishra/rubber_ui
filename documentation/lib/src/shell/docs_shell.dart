import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:rubber_ui/rubber_ui.dart';

import '../registry.dart';
import '../widgets/doc_widgets.dart';
import 'docs_nav.dart';
import 'docs_sidebar.dart';
import 'docs_toc.dart';
import 'docs_top_bar.dart';
import 'search.dart';

/// The site layout: sidebar, top bar, the page and its table of contents.
class DocsShell extends StatefulWidget {
  const DocsShell({super.key, this.initialSlug});

  /// A page path such as `components/button` or `/installation`.
  final String? initialSlug;

  @override
  State<DocsShell> createState() => DocsShellState();
}

/// The shell's state; [openFromUrl] shows the page of a URL path.
class DocsShellState extends State<DocsShell> {
  late String _slug;
  DocAnchors _anchors = DocAnchors();
  final ValueNotifier<String?> _activeSection = ValueNotifier<String?>(null);
  final ScrollController _scroll = ScrollController();
  final GlobalKey _viewport = GlobalKey(debugLabel: 'docs viewport');
  final GlobalKey<RubberSidebarLayoutState> _layout = GlobalKey();

  Widget? _page;
  String? _pageSlug;

  @override
  void initState() {
    super.initState();
    _slug = _resolve(widget.initialSlug).slug;
    _scroll.addListener(_updateActiveSection);
    // The navigator picks single-entry browser history and announces its own
    // "/" route after the first frame. Switch to multi-entry history (so back
    // and forward walk the pages) and put the page we opened in the address
    // bar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 60), () async {
        await SystemNavigator.selectMultiEntryHistory();
        if (mounted) _announce(replace: true);
      });
    });
  }

  void _announce({required bool replace}) => SystemNavigator.routeInformationUpdated(
    uri: Uri(path: '/$_slug'),
    replace: replace,
  );

  /// Opens the page of [path] without adding a history entry (the browser
  /// already has it: back, forward or a typed URL).
  void openFromUrl(String path) => _go(path, null, fromUrl: true);

  @override
  void dispose() {
    _scroll.dispose();
    _activeSection.dispose();
    super.dispose();
  }

  static DocPage _resolve(String? slug) {
    final clean = (slug ?? '').replaceAll(RegExp(r'^/+|/+$'), '');
    return pageForSlug(clean) ?? pageForSlug('components/$clean') ?? docPages.first;
  }

  void _go(String slug, String? section, {bool fromUrl = false}) {
    final page = _resolve(slug);
    final layout = _layout.currentState;
    if (layout != null && layout.isMobile && layout.mobileOpen) layout.setMobileOpen(false);
    if (page.slug != _slug) {
      setState(() {
        _slug = page.slug;
        _anchors = DocAnchors();
      });
      _activeSection.value = null;
      if (_scroll.hasClients) _scroll.jumpTo(0);
      if (!fromUrl) _announce(replace: false);
    }
    if (section != null) {
      // The page may only just have been built: wait for it to lay out.
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollTo(section));
    }
  }

  void _scrollTo(String id) {
    final context = _anchors.existing(id)?.currentContext;
    if (context == null) return;
    _activeSection.value = id;
    Scrollable.ensureVisible(context, duration: const Duration(milliseconds: 520), curve: Curves.easeOutCubic);
  }

  /// Scroll spy: the active section is the last heading above the top fifth
  /// of the viewport.
  void _updateActiveSection() {
    final page = pageForSlug(_slug);
    final viewport = _viewport.currentContext?.findRenderObject();
    if (page == null || viewport is! RenderBox || !_scroll.hasClients) return;
    String? current;
    for (final s in page.sections) {
      final box = _anchors.existing(s.id)?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final dy = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      if (dy <= 140) {
        current = s.id;
      } else {
        break;
      }
    }
    final pos = _scroll.position;
    if (pos.maxScrollExtent > 0 && pos.pixels >= pos.maxScrollExtent - 2 && page.sections.isNotEmpty) {
      final last = _anchors.existing(page.sections.last.id)?.currentContext?.findRenderObject();
      if (last is RenderBox && last.attached) current = page.sections.last.id;
    }
    _activeSection.value = current;
  }

  void _openSearch() => showDocsSearch(context, onGo: (slug, section) => _go(slug, section));

  @override
  Widget build(BuildContext context) {
    final page = pageForSlug(_slug)!;
    if (_pageSlug != _slug) {
      _pageSlug = _slug;
      _page = Column(
        key: ValueKey(_slug),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Builder(builder: page.builder),
          const DocFooter(),
        ],
      );
    }

    return DocsNav(
      slug: _slug,
      anchors: _anchors,
      onGo: _go,
      onSearch: _openSearch,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): _openSearch,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _openSearch,
        },
        child: Focus(
          autofocus: true,
          child: RubberSidebarLayout(
            key: _layout,
            width: 276,
            mobileBreakpoint: 900,
            sidebar: DocsSidebar(page: page, activeSection: _activeSection),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DocsTopBar(page: page),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final toc = constraints.maxWidth >= 1060 && page.sections.length > 1;
                      final narrow = constraints.maxWidth < 640;
                      final content = KeyedSubtree(
                        key: _viewport,
                        child: RubberScrollArea(
                          controller: _scroll,
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 940),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(narrow ? 18 : 44, 38, narrow ? 18 : 44, 90),
                                child: _page,
                              ),
                            ),
                          ),
                        ),
                      );
                      if (!toc) return content;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: content),
                          SizedBox(
                            width: 250,
                            child: DocsToc(page: page, active: _activeSection, onSelect: _scrollTo),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
