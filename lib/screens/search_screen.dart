import 'package:flutter/material.dart';
import 'dart:async';
import '../models/tab_model.dart';
import '../services/scraper_service.dart';
import '../services/database_service.dart';
import '../constants/colors.dart';
import '../constants/app_strings.dart';
import '../widgets/common_search_bar.dart';
import '../widgets/swipeable_playlist_card.dart';
import 'tab_view_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScraperService _scraper = ScraperService();

  List<TabModel> _searchResults = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMoreResults = true;
  String _lastQuery = '';
  Timer? _debounce;
  Set<String> _favoriteIds = {};
  String _selectedSource = 'ultimate'; // 'ultimate' or 'supermusic'

  void _switchSource(String newSource) {
    if (_selectedSource == newSource) return;

    setState(() {
      _selectedSource = newSource;
    });

    // If there's a search query, re-search with the new source
    if (_searchController.text.isNotEmpty &&
        _searchController.text.length >= 2) {
      _performSearch(_searchController.text);
    }
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFavorites();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    final ids = await DatabaseService.instance.getFavoriteTabIds();
    if (mounted) {
      setState(() {
        _favoriteIds = ids;
      });
    }
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMoreResults) {
        _loadMoreResults();
      }
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();

    // Check if input is a URL
    if (_isUrl(query.trim())) {
      // Immediately try to load from URL
      _loadTabFromUrl(query.trim());
      return;
    }

    // Regular search with debounce
    _debounce = Timer(const Duration(milliseconds: 1000), () {
      if (query.isNotEmpty && query.length >= 2) {
        _performSearch(query);
      } else {
        setState(() {
          _searchResults = [];
          _hasMoreResults = true;
          _currentPage = 1;
        });
      }
    });
  }

  /// Check if string is a URL
  bool _isUrl(String text) {
    return text.contains('ultimate-guitar.com') ||
        text.contains('supermusic.cz') ||
        text.contains('pisnicky-akordy.cz');
  }

  /// Load tab from URL
  Future<void> _loadTabFromUrl(String url) async {
    setState(() {
      _isLoading = true;
      _searchResults = [];
    });

    try {
      final tab = await _scraper.parseTabFromUrl(url);

      if (tab != null && mounted) {
        // Navigate directly to tab view
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TabViewScreen(tab: tab),
          ),
        ).then((_) {
          // Clear search and loading state after returning
          setState(() {
            _isLoading = false;
            _searchController.clear();
          });
        });
      } else {
        // Show error
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not load tab from URL'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading tab: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _performSearch(String query) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _searchResults = [];
      _currentPage = 1;
      _hasMoreResults = true;
      _lastQuery = query;
    });

    try {
      final results = _selectedSource == 'ultimate'
          ? await _scraper.searchTabs(query, page: 1)
          : _selectedSource == 'supermusic'
              ? await _scraper.searchSupermusicTabs(query, page: 1)
              : await _scraper.searchPisnickyAkordyTabs(query, page: 1);
      if (mounted) {
        setState(() {
          _searchResults =
              _selectedSource == 'ultimate' ? _sortResults(results) : results;
          _isLoading = false;
          _hasMoreResults =
              _selectedSource == 'ultimate' && results.length >= 20;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMoreResults() async {
    if (_isLoadingMore || !_hasMoreResults || _lastQuery.isEmpty) return;

    setState(() => _isLoadingMore = true);

    try {
      final nextPage = _currentPage + 1;
      final results = _selectedSource == 'ultimate'
          ? await _scraper.searchTabs(_lastQuery, page: nextPage)
          : <TabModel>[]; // Supermusic and Pisnicky-Akordy don't support pagination

      if (mounted) {
        setState(() {
          _searchResults.addAll(
              _selectedSource == 'ultimate' ? _sortResults(results) : results);
          _currentPage = nextPage;
          _isLoadingMore = false;
          _hasMoreResults =
              _selectedSource == 'ultimate' && results.length >= 20;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  List<TabModel> _sortResults(List<TabModel> results) {
    results.sort((a, b) {
      // Calculate relevance score (votes weighted 70%, rating weighted 30%)
      final scoreA = (a.votes * 0.7) + (a.rating * 100 * 0.3);
      final scoreB = (b.votes * 0.7) + (b.rating * 100 * 0.3);
      return scoreB.compareTo(scoreA); // Descending order
    });
    return results;
  }

  Future<void> _saveToLibrary(TabModel tab) async {
    try {
      TabModel tabToSave = tab;

      // If content is missing, fetch it before saving
      if (tab.content == null || tab.content!.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.downloadingForOffline(tab.title)),
              backgroundColor: Colors.black.withOpacity(0.8),
              duration: const Duration(seconds: 3),
            ),
          );
        }

        try {
          final content = tab.source == 'supermusic'
              ? await _scraper.fetchSupermusicContent(tab.url)
              : await _scraper.fetchTabContent(tab.url);
          if (content == null) throw Exception("Content not found");

          // Merge the content into the tab
          tabToSave = tab.copyWith(content: content);
        } catch (e) {
          throw Exception(
              "Could not download tab content. Check your internet connection.");
        }
      }

      await DatabaseService.instance.saveTab(tabToSave);

      setState(() {
        _favoriteIds.add(tab.id);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.savedToLibrary(tab.title)),
            backgroundColor: Colors.black.withOpacity(0.8),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.error(e.toString())),
            backgroundColor: Colors.red.withOpacity(0.8),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _removeFromLibrary(TabModel tab) async {
    try {
      await DatabaseService.instance.deleteTab(tab.id);

      setState(() {
        _favoriteIds.remove(tab.id);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.removedFromLibrary(tab.title)),
            backgroundColor: Colors.black.withOpacity(0.8),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppStrings.error(e.toString())),
            backgroundColor: Colors.black.withOpacity(0.8),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context);
        return false;
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1E1E1E), Color(0xFF000000)],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Search bar with back arrow inside
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CommonSearchBar(
                    controller: _searchController,
                    autofocus: true,
                    hintText: AppStrings.searchHint,
                    onChanged: _onSearchChanged,
                    alwaysShowClear: true,
                    leadingIcon: Icons.arrow_back,
                    onLeadingIconTap: () {
                      Navigator.pop(context);
                    },
                    onClear: () {
                      // Clear the text field instead of navigating
                      _searchController.clear();
                      setState(() {
                        _searchResults = [];
                        _hasMoreResults = true;
                        _currentPage = 1;
                      });
                    },
                  ),
                ),
                // Source toggle
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C2C),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Stack(
                      children: [
                        // Animated background indicator
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeInOut,
                          alignment: _selectedSource == 'ultimate'
                              ? Alignment.centerLeft
                              : _selectedSource == 'supermusic'
                                  ? Alignment.center
                                  : Alignment.centerRight,
                          child: FractionallySizedBox(
                            widthFactor: 0.333,
                            child: Container(
                              height: 36,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.primary,
                                    AppColors.primary.withOpacity(0.8),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withOpacity(0.3),
                                    blurRadius: 8,
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Buttons
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _switchSource('ultimate'),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: _selectedSource == 'ultimate'
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      fontSize: 11,
                                    ),
                                    child: const Text(
                                      'Ultimate',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _switchSource('supermusic'),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight:
                                          _selectedSource == 'supermusic'
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                      fontSize: 11,
                                    ),
                                    child: const Text(
                                      'Supermusic',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _switchSource('pisnicky'),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  child: AnimatedDefaultTextStyle(
                                    duration: const Duration(milliseconds: 250),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: _selectedSource == 'pisnicky'
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      fontSize: 11,
                                    ),
                                    child: const Text(
                                      'Pisnicky',
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Search results
                Expanded(child: _buildBody()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_searchResults.isEmpty && _searchController.text.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.music_off, size: 80, color: Colors.grey[700]),
            const SizedBox(height: 24),
            Text(
              AppStrings.noResultsFound,
              style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 18,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              AppStrings.tryDifferentKeywords,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search,
                size: 64,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              AppStrings.findYourFavoriteSongs,
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                AppStrings.searchDescription,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _searchResults.length + (_isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= _searchResults.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        return _buildResultItem(_searchResults[index]);
      },
    );
  }

  Widget _buildResultItem(TabModel tab) {
    return SwipeablePlaylistCard(
      tab: tab,
      allowDelete: false, // Don't allow delete swipe in search
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TabViewScreen(tab: tab),
          ),
        ).then((_) => _loadFavorites());
      },
      onDelete: () {
        // Not used since allowDelete is false
      },
    );
  }
}
