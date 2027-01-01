import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';

class ChatScreen extends StatelessWidget {
  final dynamic userModel;

  const ChatScreen({
    super.key,
    required this.userModel,
  });

  void _showCreateGroupDialog(BuildContext context) {
    final groupController = TextEditingController();
    final lang = userModel.currentLanguage;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xff171225),
        title: Text(
          AppStrings.get(lang, 'createGroup'),
          style: const TextStyle(color: Color(0xff8B5CF6)),
        ),
        content: TextField(
          controller: groupController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: AppStrings.get(lang, 'groupName'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppStrings.get(lang, 'cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xff8B5CF6),
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              userModel.createGroup(groupController.text);
              Navigator.pop(context);
            },
            child: Text(AppStrings.get(lang, 'create')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = userModel.currentLanguage;

    return AnimatedBuilder(
      animation: userModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: const Color(0xff090711),
          appBar: AppBar(
            title: Text(AppStrings.get(lang, 'communityChat')),
            backgroundColor: const Color(0xff090711),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(
                  Icons.group_add,
                  color: Color(0xff8B5CF6),
                ),
                onPressed: () => _showCreateGroupDialog(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                AppStrings.get(lang, 'activeGroups'),
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ...userModel.chatGroups.asMap().entries.map((entry) {
                final index = entry.key;
                final group = entry.value;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xff171225),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xff8B5CF6),
                      child: Icon(
                        Icons.groups,
                        color: Colors.black,
                      ),
                    ),
                    title: Text(
                      group['name'].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${group['members']} '
                      '${AppStrings.get(lang, 'members')} • '
                      '${group['lastMsg']}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 11,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      color: Color(0xffFFD166),
                      size: 14,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupChatRoomScreen(
                            groupIndex: index,
                            userModel: userModel,
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}

class GroupChatRoomScreen extends StatefulWidget {
  final int groupIndex;
  final dynamic userModel;

  const GroupChatRoomScreen({
    super.key,
    required this.groupIndex,
    required this.userModel,
  });

  @override
  State<GroupChatRoomScreen> createState() =>
      _GroupChatRoomScreenState();
}

class _GroupChatRoomScreenState
    extends State<GroupChatRoomScreen> {
  final TextEditingController _msgController =
      TextEditingController();

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.userModel.currentLanguage;

    return AnimatedBuilder(
      animation: widget.userModel,
      builder: (context, child) {
        final groups = widget.userModel.chatGroups;

        if (widget.groupIndex >= groups.length) {
          return const Scaffold(
            backgroundColor: Color(0xff090711),
            body: Center(
              child: Text(
                'المجموعة غير موجودة',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        final group = groups[widget.groupIndex];
        final messages = group['messages'] as dynamic;

        return Scaffold(
          backgroundColor: const Color(0xff090711),
          appBar: AppBar(
            title: Text(
              group['name'].toString(),
              style: const TextStyle(fontSize: 16),
            ),
            backgroundColor: const Color(0xff090711),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe =
                        msg['sender'] == widget.userModel.userName;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xff00E676).withOpacity(0.2)
                              : const Color(0xff8B5CF6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMe
                                ? const Color(0xff8B5CF6)
                                : Colors.grey.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg['sender']!,
                              style: TextStyle(
                                color: isMe
                                    ? const Color(0xffFFD166)
                                    : Colors.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg['text']!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              msg['time']!,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                color: const Color(0xff090711),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _msgController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: AppStrings.get(lang, 'typeMessage'),
                          filled: true,
                          fillColor: const Color(0xff171225),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: const Color(0xff8B5CF6),
                      child: IconButton(
                        icon: const Icon(
                          Icons.send,
                          color: Color(0xffFFD166),
                        ),
                        onPressed: () {
                          widget.userModel.addMessageToGroup(
                            widget.groupIndex,
                            _msgController.text,
                          );
                          _msgController.clear();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
