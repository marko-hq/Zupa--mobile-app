import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/posts_provider.dart';
import '../../widgets/posts/collection_chip.dart';
import '../../widgets/posts/post_list_tile.dart';
import '../../widgets/common/error_snackbar.dart';

class PostsScreen extends ConsumerStatefulWidget {
  const PostsScreen({super.key});

  @override
  ConsumerState<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends ConsumerState<PostsScreen> {
  final _searchCtrl = TextEditingController();
  String? _selectedCollectionId;
  bool _favoritesOnly = false;
  String? _selectedPlatform;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(postsProvider.notifier).loadPosts(refresh: true);
      ref.read(postsProvider.notifier).loadCollections();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilter() {
    ref.read(postsProvider.notifier).setFilter(
          platform: _selectedPlatform,
          favorites: _favoritesOnly,
          collectionId: _selectedCollectionId,
          search: _searchCtrl.text.trim().isNotEmpty
              ? _searchCtrl.text.trim()
              : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(postsProvider);
    final collections = state.collections;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Posts'),
        actions: [
          IconButton(
            icon: Icon(
              _favoritesOnly ? Icons.favorite : Icons.favorite_outline,
              color: _favoritesOnly ? Colors.red : null,
            ),
            onPressed: () {
              setState(() => _favoritesOnly = !_favoritesOnly);
              _applyFilter();
            },
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search posts...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _applyFilter();
                        },
                      )
                    : null,
                isDense: true,
              ),
              onChanged: (v) {
                setState(() {});
                Future.delayed(const Duration(milliseconds: 400), () {
                  if (_searchCtrl.text == v) _applyFilter();
                });
              },
            ),
          ),

          // Collection filter chips
          if (collections.isNotEmpty) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  CollectionChip(
                    collection: null,
                    isSelected: _selectedCollectionId == null,
                    onTap: () {
                      setState(() => _selectedCollectionId = null);
                      _applyFilter();
                    },
                  ),
                  const SizedBox(width: 8),
                  ...collections.map((c) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: CollectionChip(
                          collection: c,
                          isSelected: _selectedCollectionId == c.id,
                          onTap: () {
                            setState(() =>
                                _selectedCollectionId = _selectedCollectionId ==
                                        c.id
                                    ? null
                                    : c.id);
                            _applyFilter();
                          },
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 4),
          ],

          // Posts count
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  '${state.total} post${state.total == 1 ? '' : 's'}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),

          // Posts list
          Expanded(
            child: state.isLoading && state.posts.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : state.posts.isEmpty
                    ? _EmptyState(hasFilter: _favoritesOnly ||
                        _selectedPlatform != null ||
                        _selectedCollectionId != null)
                    : RefreshIndicator(
                        onRefresh: () => ref
                            .read(postsProvider.notifier)
                            .loadPosts(refresh: true),
                        child: ListView.builder(
                          itemCount: state.posts.length +
                              (state.page <= state.totalPages ? 1 : 0),
                          itemBuilder: (context, i) {
                            if (i == state.posts.length) {
                              if (state.page <= state.totalPages &&
                                  !state.isLoadingMore) {
                                ref
                                    .read(postsProvider.notifier)
                                    .loadPosts();
                              }
                              return state.isLoadingMore
                                  ? const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                          child:
                                              CircularProgressIndicator()),
                                    )
                                  : const SizedBox.shrink();
                            }

                            final post = state.posts[i];
                            return PostListTile(
                              post: post,
                              onTap: () => context.push('/posts/${post.id}'),
                              onToggleFavorite: () => ref
                                  .read(postsProvider.notifier)
                                  .toggleFavorite(post.id, !post.isFavorited),
                              onDelete: () {
                                ref
                                    .read(postsProvider.notifier)
                                    .deletePost(post.id);
                                showSuccessSnackbar(context, 'Post deleted');
                              },
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filter by Platform',
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _selectedPlatform == null,
                  onSelected: (_) {
                    setState(() => _selectedPlatform = null);
                    _applyFilter();
                    Navigator.pop(ctx);
                  },
                ),
                ...['instagram', 'linkedin', 'twitter', 'facebook']
                    .map((p) => FilterChip(
                          label: Text(p),
                          selected: _selectedPlatform == p,
                          onSelected: (_) {
                            setState(() =>
                                _selectedPlatform =
                                    _selectedPlatform == p ? null : p);
                            _applyFilter();
                            Navigator.pop(ctx);
                          },
                        )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool hasFilter;

  const _EmptyState({required this.hasFilter});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasFilter ? Icons.search_off : Icons.description_outlined,
              size: 56,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              hasFilter ? 'No posts match your filter' : 'No posts found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilter
                  ? 'Try adjusting your filters'
                  : 'Start generating posts to see them here!',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (!hasFilter) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => GoRouter.of(context).go('/generate'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2A2A2A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                ),
                child: const Text('Generate Posts'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
