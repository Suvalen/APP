import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../widgets/settings_icon_button.dart';
import '../services/api_service.dart';
import '../models/saved_chat.dart';
import '../services/supabase_chat_storage_service.dart';
import '../services/supabase_auth_service.dart';
import '../theme/app_theme.dart';

// Message model
class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

/// Main chat interface.
///
/// Empty state shows a greeting, a Symptom Check entry point, and tappable
/// health prompt chips (which send a real message). Once messages exist, it
/// switches to a header with save/clear and the message list.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  // Suggested prompts — tapping sends the text as a real message.
  static const List<_Prompt> _suggestedPrompts = [
    _Prompt(Icons.thermostat_outlined,
        'What temperature counts as a fever in adults?'),
    _Prompt(Icons.medication_outlined,
        'What are common side effects of ibuprofen?'),
    _Prompt(Icons.favorite_outline,
        'What is a normal resting heart rate for adults?'),
    _Prompt(Icons.healing_outlined,
        'How do I treat a minor burn at home?'),
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage({String? presetText}) async {
    final text = (presetText ?? _messageController.text).trim();
    if (text.isEmpty || _isLoading) return;

    _messageController.clear();

    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isLoading = true;
    });
    _scrollToBottom();

    try {
      final response = await ApiService.sendMessage(text);
      setState(() {
        _messages.add(ChatMessage(text: response, isUser: false));
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Sorry, I could not connect to the server. Please try again.',
          isUser: false,
        ));
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Pull-to-refresh / clear button: confirm then clear conversation.
  Future<void> _onPullToRefresh() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Row(
          children: [
            const Icon(Icons.delete_sweep_rounded, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Text('Clear chat?', style: AppText.titleMd),
          ],
        ),
        content: Text(
          'This will clear all messages and conversation history.',
          style: AppText.bodyMuted,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: AppText.button.copyWith(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Clear',
                style: AppText.button.copyWith(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ApiService.clearConversation();
      setState(() => _messages.clear());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat cleared'),
            backgroundColor: AppColors.primary,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // Save current chat to archive.
  Future<void> _saveCurrentChat() async {
    if (_messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No messages to save')),
      );
      return;
    }
    // Build title and show dialog IMMEDIATELY (no network wait first)
    final firstUserMsg = _messages.firstWhere(
      (m) => m.isUser,
      orElse: () => _messages.first,
    );
    final String title = firstUserMsg.text.length > 40
        ? '${firstUserMsg.text.substring(0, 40)}...'
        : firstUserMsg.text;

    final titleController = TextEditingController(text: title);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: Row(
          children: [
            const Icon(Icons.bookmark_rounded, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Text('Save chat', style: AppText.titleMd),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Give this conversation a title:', style: AppText.bodyMuted),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: titleController,
              autofocus: true,
              style: AppText.body,
              decoration: const InputDecoration(
                hintText: 'e.g., Diabetes information',
              ),
              maxLength: 50,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: AppText.button.copyWith(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    // Only fetch the user once the user has actually confirmed
    if (confirmed == true && titleController.text.isNotEmpty) {
      final currentUser = await SupabaseAuthService.getCurrentUser();
      if (currentUser == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please login to save chats')),
          );
        }
        return;
      }

      final savedMessages = _messages
          .map((m) => SavedMessage(
                text: m.text,
                isUser: m.isUser,
                timestamp: m.timestamp,
              ))
          .toList();

      final savedChat = SavedChat(
        id: const Uuid().v4(),
        userId: currentUser.email,
        title: titleController.text.trim(),
        messages: savedMessages,
        savedAt: DateTime.now(),
        messageCount: _messages.length,
      );

      await SupabaseChatStorageService.saveChat(savedChat);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved "${titleController.text.trim()}"'),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            if (_messages.isNotEmpty)
              _buildActiveHeader()
            else
              _buildEmptyHeader(),
            Expanded(
              child: _messages.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      color: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      onRefresh: _onPullToRefresh,
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md, vertical: AppSpacing.md),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) =>
                            _buildMessageBubble(_messages[index]),
                      ),
                    ),
            ),
            _buildInputBar(),
          ],
        ),
        const SettingsIconButton(),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // Headers
  // --------------------------------------------------------------------------
  Widget _buildActiveHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.sm, 72, AppSpacing.sm),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(Icons.medical_services_rounded,
                    color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('Medi-Bot', style: AppText.titleLg),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.bookmark_border_rounded,
                    color: AppColors.primary),
                onPressed: _saveCurrentChat,
                tooltip: 'Save chat',
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger),
                onPressed: _onPullToRefresh,
                tooltip: 'Clear chat',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHeader() {
    // Left-padded so the title clears the floating settings gear (top-right).
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.lg, 72, AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.medical_services_rounded,
                color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text('Medi-Bot', style: AppText.titleLg),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Empty state
  // --------------------------------------------------------------------------
  Widget _buildEmptyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.sm),
          Text('How can I help\nyou today?', style: AppText.displayMd),
          const SizedBox(height: AppSpacing.xs),
          Text('Ask me anything, or start a guided check.',
              style: AppText.bodyMuted),
          const SizedBox(height: AppSpacing.lg),

          // Symptom check entry point
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed('/diagnosis'),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Icon(Icons.health_and_safety_rounded,
                        color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Symptom check',
                            style:
                                AppText.titleMd.copyWith(color: Colors.white)),
                        const SizedBox(height: 2),
                        Text('Guided AI health assessment',
                            style: AppText.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.9))),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded,
                      color: Colors.white, size: 22),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),
          Text('TRY ASKING',
              style: AppText.caption
                  .copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.5)),
          const SizedBox(height: AppSpacing.sm),
          ..._suggestedPrompts.map(_buildPromptChip),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }

  Widget _buildPromptChip(_Prompt prompt) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _sendMessage(presetText: prompt.text),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(prompt.icon, color: AppColors.primary, size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text(prompt.text, style: AppText.body)),
                const Icon(Icons.north_east_rounded,
                    color: AppColors.textHint, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Message bubble
  // --------------------------------------------------------------------------
  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(Icons.medical_services_rounded,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: ShapeDecoration(
                  color:
                      message.isUser ? AppColors.primary : AppColors.surfaceAlt,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(AppRadius.lg),
                      topRight: const Radius.circular(AppRadius.lg),
                      bottomLeft:
                          Radius.circular(message.isUser ? AppRadius.lg : 4),
                      bottomRight:
                          Radius.circular(message.isUser ? 4 : AppRadius.lg),
                    ),
                  ),
                ),
                child: Text(
                  message.text,
                  style: AppText.body.copyWith(
                    height: 1.35,
                    color:
                        message.isUser ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          if (message.isUser) const SizedBox(width: AppSpacing.sm),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Input bar
  // --------------------------------------------------------------------------
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _messageController,
                style: AppText.body.copyWith(height: 1.3),
                decoration: const InputDecoration(
                  hintText: 'Send a message…',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
                maxLines: null,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          GestureDetector(
            onTap: _isLoading ? null : () => _sendMessage(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isLoading ? AppColors.textHint : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward_rounded,
                      color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _Prompt {
  final IconData icon;
  final String text;
  const _Prompt(this.icon, this.text);
}