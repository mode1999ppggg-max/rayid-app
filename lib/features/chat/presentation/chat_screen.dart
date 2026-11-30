import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';

class ChatScreen extends StatelessWidget {
  final dynamic userModel;

  const ChatScreen({
    super.key,
    required this.userModel,
  });

  @override
  Widget build(BuildContext context) {
    final lang = userModel.currentLanguage;

    return Scaffold(
      backgroundColor: const Color(0xff090711),
      appBar: AppBar(
        backgroundColor: const Color(0xff171225),
        title: Text(AppStrings.get('chat', lang)),
      ),
      body: AnimatedBuilder(
        animation: userModel,
        builder: (context, child) {
          final groups = userModel.chatGroups;

          if (groups.isEmpty) {
            return const Center(
              child: Text(
                'لا توجد محادثات حالياً',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];

              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xff8B5CF6),
                  child: Icon(Icons.groups, color: Colors.white),
                ),
                title: Text(
                  group['name'] ?? 'مجموعة',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'اضغط لفتح المحادثة',
                  style: TextStyle(color: Colors.white54),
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
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff8B5CF6),
        onPressed: () {
          userModel.createGroup();
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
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
    return AnimatedBuilder(
      animation: widget.userModel,
      builder: (context, child) {
        final groups = widget.userModel.chatGroups;

        if (widget.groupIndex >= groups.length) {
          return const Scaffold(
            body: Center(
              child: Text('المجموعة غير موجودة'),
            ),
          );
        }

        final group = groups[widget.groupIndex];
        final messages = group['messages'] ?? [];

        return Scaffold(
          backgroundColor: const Color(0xff090711),
          appBar: AppBar(
            backgroundColor: const Color(0xff171225),
            title: Text(
              group['name'] ?? 'المحادثة',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];

                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 5,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xff171225),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          message['text'] ?? '',
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _msgController,
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                          decoration: InputDecoration(
                            hintText: 'اكتب رسالة...',
                            hintStyle: const TextStyle(
                              color: Colors.white54,
                            ),
                            filled: true,
                            fillColor: const Color(0xff171225),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          final message =
                              _msgController.text.trim();

                          if (message.isEmpty) return;

                          widget.userModel.sendGroupMessage(
                            widget.groupIndex,
                            message,
                          );

                          _msgController.clear();
                        },
                        icon: const Icon(
                          Icons.send,
                          color: Color(0xffFFD166),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
