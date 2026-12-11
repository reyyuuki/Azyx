import 'package:azyx/Controllers/services/comments_backend_service.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Models/comment.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
import 'package:url_launcher/url_launcher_string.dart';

class CommentsSection extends StatefulWidget {
  final String mediaId;
  final String mediaTitle;
  final String mediaPoster;
  final bool isManga;
  final int? mediaYear;

  const CommentsSection({
    super.key,
    required this.mediaId,
    required this.mediaTitle,
    required this.mediaPoster,
    required this.isManga,
    this.mediaYear,
  });

  static int? resolveYear({int? year, String? startDate}) {
    if (year != null && year > 0) return year;
    if (startDate == null || startDate.trim().isEmpty) return null;
    final match = RegExp(r'\b(19|20)\d{2}\b').firstMatch(startDate);
    if (match != null) {
      return int.tryParse(match.group(0)!);
    }
    return null;
  }

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  final CommentsBackendService _commentsService =
      Get.find<CommentsBackendService>();
  final ServiceHandler serviceHandler = Get.find<ServiceHandler>();
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocusNode = FocusNode();
  final RxList<Comment> _comments = <Comment>[].obs;
  final RxBool _isLoading = false.obs;
  final RxBool _isSubmitting = false.obs;
  final RxBool _showAllComments = false.obs;
  final RxString _selectedSort = 'newest'.obs;
  final RxString _selectedTag = 'General'.obs;
  final Set<String> _revealedSpoilers = <String>{};
  final Set<String> _expandedReplies = <String>{};
  Comment? _replyingTo;
  Comment? _editingComment;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    _isLoading.value = true;
    try {
      final list = await _commentsService.fetchComments(
        widget.mediaId,
        sort: _selectedSort.value,
      );
      _comments.assignAll(list);
    } catch (_) {}
    _isLoading.value = false;
  }

  void _wrapSelection(String prefix, String suffix) {
    final text = _commentController.text;
    final sel = _commentController.selection;
    if (!sel.isValid) {
      _commentController.text = '$text$prefix$suffix';
      _commentController.selection = TextSelection.collapsed(
        offset: _commentController.text.length - suffix.length,
      );
      _commentFocusNode.requestFocus();
      return;
    }
    final start = sel.start;
    final end = sel.end;
    final selected = text.substring(start, end);
    final nextText =
        '${text.substring(0, start)}$prefix$selected$suffix${text.substring(end)}';
    _commentController.text = nextText;
    final cursorOffset = selected.isEmpty
        ? start + prefix.length
        : start + prefix.length + selected.length + suffix.length;
    _commentController.selection = TextSelection.collapsed(offset: cursorOffset);
    _commentFocusNode.requestFocus();
  }

  Future<void> _showStickerUrlDialog() async {
    final colors = Theme.of(context).colorScheme;
    final urlCtrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surfaceContainerHigh,
        title: const Text('Insert Sticker / Image URL'),
        content: TextField(
          controller: urlCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'https://... (.png, .gif, .webp)',
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, urlCtrl.text.trim()),
            child: const Text('Insert'),
          ),
        ],
      ),
    );
    urlCtrl.dispose();
    if (url != null && url.isNotEmpty) {
      final current = _commentController.text;
      final spacer = current.isEmpty || current.endsWith('\n') ? '' : '\n';
      _commentController.text = '$current$spacer![sticker]($url)';
      _commentController.selection = TextSelection.collapsed(
        offset: _commentController.text.length,
      );
      _commentFocusNode.requestFocus();
    }
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting.value) return;
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    if (_commentsService.currentUserId == null) {
      azyxSnackBar('Log in to post a comment');
      return;
    }

    _isSubmitting.value = true;
    try {
      if (_editingComment != null) {
        final target = _editingComment!;
        final commentId = int.tryParse(target.id) ?? 0;
        if (commentId == 0) return;
        final updated = await _commentsService.editComment(
          commentId: commentId,
          content: text,
        );
        if (updated != null) {
          target.commentText = updated.commentText;
          target.updatedAt = updated.updatedAt;
          setState(() => _editingComment = null);
          _commentController.clear();
          if (mounted) FocusScope.of(context).unfocus();
          _comments.refresh();
          azyxSnackBar('Comment updated');
        } else {
          azyxSnackBar('Failed to update comment');
        }
        return;
      }

      final mediaType = widget.isManga ? 'manga' : 'anime';
      if (_replyingTo != null) {
        final parentComment = _replyingTo!;
        final parentCommentId = int.tryParse(parentComment.id) ?? 0;
        if (parentCommentId == 0) return;
        final newComment = await _commentsService.createComment(
          mediaId: widget.mediaId,
          title: widget.mediaTitle,
          poster: widget.mediaPoster,
          mediaType: mediaType,
          content: text,
          mediaYear: widget.mediaYear,
          tag: 'General',
          parentId: parentCommentId,
        );
        if (newComment != null) {
          parentComment.replies.add(newComment);
          _expandedReplies.add(parentComment.id);
          setState(() => _replyingTo = null);
          _commentController.clear();
          if (mounted) FocusScope.of(context).unfocus();
          _comments.refresh();
        }
      } else {
        final newComment = await _commentsService.createComment(
          mediaId: widget.mediaId,
          title: widget.mediaTitle,
          poster: widget.mediaPoster,
          mediaType: mediaType,
          content: text,
          mediaYear: widget.mediaYear,
          tag: _selectedTag.value,
        );
        if (newComment != null) {
          _comments.insert(0, newComment);
          _commentController.clear();
          if (mounted) FocusScope.of(context).unfocus();
        }
      }
    } finally {
      _isSubmitting.value = false;
    }
  }

  Future<void> _voteComment(Comment comment, String action) async {
    if (_commentsService.currentUserId == null) {
      azyxSnackBar('Log in to vote');
      return;
    }
    final commentId = int.tryParse(comment.id) ?? 0;
    if (commentId == 0) return;

    final targetValue = action == 'upvote' ? 1 : -1;
    final voteType = comment.userVote == targetValue ? 'remove' : action;
    final result = await _commentsService.voteComment(
      commentId: commentId,
      voteType: voteType,
    );
    if (result != null) {
      comment.likes = result['upvotes'] ?? comment.likes;
      comment.dislikes = result['downvotes'] ?? comment.dislikes;
      final userVoteStr = result['userVote'];
      if (userVoteStr == 'upvote') {
        comment.userVote = 1;
      } else if (userVoteStr == 'downvote') {
        comment.userVote = -1;
      } else {
        comment.userVote = 0;
      }
      _comments.refresh();
    }
  }

  Future<void> _confirmDelete(Comment comment, {Comment? parent}) async {
    final colors = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.surfaceContainerHigh,
        title: const Text('Delete comment?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: colors.onError)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final commentId = int.tryParse(comment.id) ?? 0;
    if (commentId == 0) return;
    final ok = await _commentsService.deleteComment(commentId: commentId);
    if (ok) {
      if (parent != null) {
        parent.replies.removeWhere((r) => r.id == comment.id);
      } else {
        _comments.removeWhere((c) => c.id == comment.id);
      }
      _comments.refresh();
      azyxSnackBar('Comment deleted');
    } else {
      azyxSnackBar('Failed to delete comment');
    }
  }

  Future<void> _showReportDialog(Comment comment) async {
    if (_commentsService.currentUserId == null) {
      azyxSnackBar('Log in to report comments');
      return;
    }
    final colors = Theme.of(context).colorScheme;
    const reasons = <(String, String)>[
      ('Spam', 'spam'),
      ('Spoilers', 'spoiler'),
      ('Harassment', 'harassment'),
      ('Off-topic', 'off_topic'),
    ];
    String selectedReason = reasons.first.$2;
    final notesCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: colors.surfaceContainerHigh,
          title: const Text('Report comment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...reasons.map(
                (r) => RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.$1),
                  value: r.$2,
                  groupValue: selectedReason,
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedReason = v);
                  },
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Additional details (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Report'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      final commentId = int.tryParse(comment.id) ?? 0;
      if (commentId > 0) {
        final ok = await _commentsService.reportComment(
          commentId: commentId,
          reason: selectedReason,
          notes: notesCtrl.text.trim(),
        );
        azyxSnackBar(ok ? 'Report submitted' : 'Failed to submit report');
      }
    }
    notesCtrl.dispose();
  }

  String _formatTime(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      final diff = DateTime.now().difference(date);
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'just now';
    } catch (_) {
      return '';
    }
  }

  Widget _buildCommentCard(
    Comment comment, {
    bool isReply = false,
    Comment? parent,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasAvatar =
        comment.avatarUrl != null && comment.avatarUrl!.isNotEmpty;
    final isOwn = _commentsService.currentUserId != null &&
        comment.userId == _commentsService.currentUserId;
    final isSpoiler = comment.tag.toLowerCase() == 'spoiler' &&
        !_revealedSpoilers.contains(comment.id);
    final isEdited =
        comment.updatedAt.isNotEmpty && comment.updatedAt != comment.createdAt;
    final repliesExpanded = _expandedReplies.contains(comment.id);

    return Container(
      margin: EdgeInsets.only(bottom: isReply ? 8 : 12),
      decoration: BoxDecoration(
        color: isReply
            ? colors.surfaceContainerHighest.withValues(alpha: 0.14)
            : colors.surfaceContainerHighest.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isReply ? 0.12 : 0.18),
          width: 0.8,
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: CircleAvatar(
                  radius: 14,
                  backgroundImage: hasAvatar
                      ? CachedNetworkImageProvider(comment.avatarUrl!)
                      : null,
                  backgroundColor: colors.primary.withValues(alpha: 0.14),
                  child: !hasAvatar
                      ? Text(
                          comment.username.isNotEmpty
                              ? comment.username[0].toUpperCase()
                              : 'U',
                          style: TextStyle(
                            fontSize: 10,
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        comment.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Poppins-Bold',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (comment.tag.isNotEmpty &&
                        comment.tag.toLowerCase() != 'general') ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: comment.tag.toLowerCase() == 'spoiler'
                              ? colors.errorContainer.withValues(alpha: 0.55)
                              : colors.primaryContainer.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          comment.tag,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: comment.tag.toLowerCase() == 'spoiler'
                                ? colors.onErrorContainer
                                : colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                isEdited
                    ? '${_formatTime(comment.createdAt)} • edited'
                    : _formatTime(comment.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                color: colors.surfaceContainerHigh,
                onSelected: (value) {
                  if (value == 'edit') {
                    setState(() {
                      _replyingTo = null;
                      _editingComment = comment;
                      _commentController.text = comment.commentText;
                    });
                    _commentFocusNode.requestFocus();
                  } else if (value == 'delete') {
                    _confirmDelete(comment, parent: parent);
                  } else if (value == 'report') {
                    _showReportDialog(comment);
                  }
                },
                itemBuilder: (_) => [
                  if (isOwn) ...[
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ] else
                    const PopupMenuItem(value: 'report', child: Text('Report')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isSpoiler)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _revealedSpoilers.add(comment.id)),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.error.withValues(alpha: 0.25),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.visibility_off_rounded,
                      size: 15,
                      color: colors.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Spoiler comment • Tap to reveal',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: _CommentMarkdownBody(
                text: comment.commentText,
                colors: colors,
              ),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildVoteButton(
                colors: colors,
                icon: comment.userVote == 1
                    ? Icons.thumb_up_rounded
                    : Icons.thumb_up_outlined,
                count: comment.likes,
                isActive: comment.userVote == 1,
                onTap: () => _voteComment(comment, 'upvote'),
              ),
              const SizedBox(width: 6),
              _buildVoteButton(
                colors: colors,
                icon: comment.userVote == -1
                    ? Icons.thumb_down_rounded
                    : Icons.thumb_down_outlined,
                count: comment.dislikes,
                isActive: comment.userVote == -1,
                onTap: () => _voteComment(comment, 'downvote'),
              ),
              if (!isReply) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    setState(() {
                      _editingComment = null;
                      _replyingTo = comment;
                    });
                    _commentFocusNode.requestFocus();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(
                        alpha: 0.35,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.reply_rounded,
                          size: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Reply',
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (!isReply && comment.replies.isNotEmpty) ...[
                const Spacer(),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      if (repliesExpanded) {
                        _expandedReplies.remove(comment.id);
                      } else {
                        _expandedReplies.add(comment.id);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      repliesExpanded
                          ? 'Hide replies'
                          : '${comment.replies.length} ${comment.replies.length == 1 ? 'reply' : 'replies'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (!isReply && comment.replies.isNotEmpty && repliesExpanded) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Column(
                children: comment.replies
                    .map((r) => _buildCommentCard(r, isReply: true, parent: comment))
                    .toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVoteButton({
    required ColorScheme colors,
    required IconData icon,
    required int count,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isActive
              ? colors.primary.withValues(alpha: 0.18)
              : colors.surfaceContainerHighest.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? colors.primary.withValues(alpha: 0.38)
                : colors.outlineVariant.withValues(alpha: 0.16),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isActive ? colors.primary : colors.onSurfaceVariant,
            ),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 11,
                  color: isActive ? colors.primary : colors.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFormatIcon({
    required ColorScheme colors,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, size: 16, color: colors.onSurfaceVariant),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final currentAvatar = _commentsService.currentUserAvatar;
    final hasCurrentAvatar = currentAvatar != null && currentAvatar.isNotEmpty;
    final progressTag = widget.isManga ? 'Chapter' : 'Episode';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          return Row(
            children: [
              AzyXText(
                text: 'Comments',
                fontSize: 20,
                fontVariant: FontVariant.bold,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_comments.length}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(),
              for (final entry in const [
                MapEntry('newest', 'Newest'),
                MapEntry('top', 'Top'),
                MapEntry('oldest', 'Oldest'),
              ])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (_selectedSort.value != entry.key) {
                        _selectedSort.value = entry.key;
                        _loadComments();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedSort.value == entry.key
                            ? colors.primaryContainer.withValues(alpha: 0.65)
                            : colors.surfaceContainerHighest
                                .withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedSort.value == entry.key
                              ? colors.primary.withValues(alpha: 0.4)
                              : colors.outlineVariant.withValues(alpha: 0.16),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _selectedSort.value == entry.key
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.18),
              width: 0.8,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_replyingTo != null || _editingComment != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _editingComment != null
                            ? Icons.edit_rounded
                            : Icons.reply_rounded,
                        size: 14,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _editingComment != null
                              ? 'Editing your comment'
                              : 'Replying to ${_replyingTo!.username}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.primary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _replyingTo = null;
                            _editingComment = null;
                          });
                          _commentController.clear();
                        },
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundImage: hasCurrentAvatar
                        ? CachedNetworkImageProvider(currentAvatar)
                        : null,
                    backgroundColor: colors.primary.withValues(alpha: 0.15),
                    child: !hasCurrentAvatar
                        ? Icon(
                            Icons.person_rounded,
                            size: 16,
                            color: colors.primary,
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      maxLines: 4,
                      minLines: 1,
                      style: TextStyle(fontSize: 13.5, color: colors.onSurface),
                      decoration: InputDecoration(
                        hintText: _editingComment != null
                            ? 'Edit your comment...'
                            : (_replyingTo != null
                                  ? 'Write a reply...'
                                  : 'Share your thoughts... (**bold**, ||spoiler||)'),
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: colors.onSurfaceVariant.withValues(alpha: 0.7),
                        ),
                        filled: true,
                        fillColor: colors.surfaceContainerHighest.withValues(
                          alpha: 0.25,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.format_bold_rounded,
                      tooltip: 'Bold',
                      onTap: () => _wrapSelection('**', '**'),
                    ),
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.format_italic_rounded,
                      tooltip: 'Italic',
                      onTap: () => _wrapSelection('*', '*'),
                    ),
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.format_strikethrough_rounded,
                      tooltip: 'Strikethrough',
                      onTap: () => _wrapSelection('~~', '~~'),
                    ),
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.visibility_off_rounded,
                      tooltip: 'Inline Spoiler',
                      onTap: () => _wrapSelection('||', '||'),
                    ),
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.format_quote_rounded,
                      tooltip: 'Quote',
                      onTap: () => _wrapSelection('> ', ''),
                    ),
                    _buildFormatIcon(
                      colors: colors,
                      icon: Icons.image_rounded,
                      tooltip: 'Sticker / Image URL',
                      onTap: _showStickerUrlDialog,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (_replyingTo == null && _editingComment == null)
                    Obx(() {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final t in ['General', progressTag, 'Spoiler'])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _selectedTag.value = t,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _selectedTag.value == t
                                        ? (t == 'Spoiler'
                                              ? colors.errorContainer
                                                  .withValues(alpha: 0.65)
                                              : colors.primaryContainer
                                                  .withValues(alpha: 0.65))
                                        : colors.surfaceContainerHighest
                                            .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _selectedTag.value == t
                                          ? (t == 'Spoiler'
                                                ? colors.onErrorContainer
                                                : colors.onPrimaryContainer)
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    }),
                  const Spacer(),
                  Obx(() {
                    return FilledButton.icon(
                      onPressed: _isSubmitting.value ? null : _handleSubmit,
                      icon: _isSubmitting.value
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _editingComment != null
                                  ? Icons.check_rounded
                                  : Icons.send_rounded,
                              size: 14,
                            ),
                      label: Text(
                        _editingComment != null
                            ? 'Save'
                            : (_replyingTo != null ? 'Reply' : 'Post'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Obx(() {
          if (_isLoading.value) {
            return const SizedBox(
              height: 100,
              child: Center(child: LoadingIndicatorM3E()),
            );
          }
          if (_comments.isEmpty) {
            return Container(
              height: 100,
              alignment: Alignment.center,
              child: AzyXText(
                text: 'No comments yet. Start the conversation!',
                fontSize: 13,
                color: colors.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            );
          }
          final displayedComments = _showAllComments.value
              ? _comments
              : _comments.take(5).toList();

          return Column(
            children: [
              ...displayedComments.map((comment) => _buildCommentCard(comment)),
              if (!_showAllComments.value && _comments.length > 5) ...[
                const SizedBox(height: 10),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: () => _showAllComments.value = true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                    ),
                    label: Text(
                      'Load all ${_comments.length} comments',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.primary,
                      side: BorderSide(
                        color: colors.primary.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        }),
      ],
    );
  }
}

class _CommentMarkdownBody extends StatefulWidget {
  final String text;
  final ColorScheme colors;

  const _CommentMarkdownBody({
    required this.text,
    required this.colors,
  });

  @override
  State<_CommentMarkdownBody> createState() => _CommentMarkdownBodyState();
}

class _CommentMarkdownBodyState extends State<_CommentMarkdownBody> {
  bool _isExpanded = false;
  final Set<int> _revealedInlineSpoilers = <int>{};
  int _spoilerSeed = 0;

  static final RegExp _mdImgRx = RegExp(r'!\[[^\]]*\]\((https?://[^)\s]+)\)');
  static final RegExp _imgTagRx = RegExp(
    r'''<img[^>]+src=["'](https?://[^"']+)["'][^>]*>''',
    caseSensitive: false,
  );
  static final RegExp _rawImgRx = RegExp(
    r'(https?://\S+\.(?:png|jpe?g|gif|webp)(?:\?\S*)?)',
    caseSensitive: false,
  );
  static final RegExp _inlineTokenRx = RegExp(
    r'(\|\|.+?\|\||~!.+?!~|\*\*.+?\*\*|\*.+?\*|~~.+?~~|`.+?`|https?://\S+|@\w+)',
  );

  @override
  Widget build(BuildContext context) {
    final images = <String>[];
    final processedLines = <String>[];

    for (final rawLine in widget.text.split('\n')) {
      var line = rawLine;
      line = line.replaceAllMapped(_mdImgRx, (m) {
        final u = m.group(1);
        if (u != null && !images.contains(u)) images.add(u);
        return '';
      });
      line = line.replaceAllMapped(_imgTagRx, (m) {
        final u = m.group(1);
        if (u != null && !images.contains(u)) images.add(u);
        return '';
      });
      line = line.replaceAllMapped(_rawImgRx, (m) {
        final u = m.group(1);
        if (u != null && !images.contains(u)) images.add(u);
        return '';
      });
      processedLines.add(line);
    }

    _spoilerSeed = 0;
    final cleanLines = processedLines.where((l) => l.trim().isNotEmpty).toList();
    final isLong = cleanLines.length > 5 || widget.text.length > 320;
    final visibleLines =
        (isLong && !_isExpanded) ? processedLines.take(5).toList() : processedLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in visibleLines)
          if (line.trim().isEmpty)
            const SizedBox(height: 4)
          else if (line.trimLeft().startsWith('>'))
            Container(
              margin: const EdgeInsets.symmetric(vertical: 3),
              padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: widget.colors.primary.withValues(alpha: 0.6),
                    width: 2.5,
                  ),
                ),
              ),
              child: _buildRichLine(
                line.trimLeft().substring(1).trimLeft(),
                baseColor: widget.colors.onSurfaceVariant,
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: _buildRichLine(line),
            ),
        if (isLong)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: InkWell(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Text(
                _isExpanded ? 'Show less' : 'Read more',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: widget.colors.primary,
                ),
              ),
            ),
          ),
        if (images.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: images.map((url) => _buildImageThumb(context, url)).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildRichLine(String line, {Color? baseColor}) {
    final defaultStyle = TextStyle(
      fontSize: 13.5,
      height: 1.4,
      color: baseColor ?? widget.colors.onSurface,
    );
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in _inlineTokenRx.allMatches(line)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: line.substring(lastEnd, match.start)));
      }
      final token = match.group(0)!;
      if ((token.startsWith('||') && token.endsWith('||')) ||
          (token.startsWith('~!') && token.endsWith('!~'))) {
        final inner = token.substring(2, token.length - 2);
        final idx = _spoilerSeed++;
        final revealed = _revealedInlineSpoilers.contains(idx);
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: GestureDetector(
              onTap: () => setState(() => _revealedInlineSpoilers.add(idx)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: revealed
                      ? widget.colors.surfaceContainerHighest.withValues(
                          alpha: 0.35,
                        )
                      : widget.colors.onSurface.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  revealed ? inner : 'spoiler',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: revealed
                        ? widget.colors.onSurface
                        : Colors.transparent,
                    fontWeight: revealed ? FontWeight.normal : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        );
      } else if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else if (token.startsWith('~~') && token.endsWith('~~')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: const TextStyle(decoration: TextDecoration.lineThrough),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          TextSpan(
            text: ' ${token.substring(1, token.length - 1)} ',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12.5,
              backgroundColor:
                  widget.colors.surfaceContainerHighest.withValues(alpha: 0.45),
            ),
          ),
        );
      } else if (token.startsWith('@')) {
        spans.add(
          TextSpan(
            text: token,
            style: TextStyle(
              color: widget.colors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      } else if (token.startsWith('http://') || token.startsWith('https://')) {
        spans.add(
          TextSpan(
            text: token,
            style: TextStyle(
              color: widget.colors.primary,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => launchUrlString(
                    token,
                    mode: LaunchMode.externalApplication,
                  ),
          ),
        );
      } else {
        spans.add(TextSpan(text: token));
      }
      lastEnd = match.end;
    }

    if (lastEnd < line.length) {
      spans.add(TextSpan(text: line.substring(lastEnd)));
    }

    return RichText(
      text: TextSpan(style: defaultStyle, children: spans),
    );
  }

  Widget _buildImageThumb(BuildContext context, String url) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: Colors.transparent,
            child: GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
              ),
            ),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: url,
          height: 110,
          width: 110,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
