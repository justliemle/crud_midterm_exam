import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import 'user_form_screen.dart';

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}


class _UserListPageState extends State<UserListPage> {
  final FirebaseService _firebaseService = FirebaseService();
  final TextEditingController _searchController = TextEditingController();
  bool _isSelectionMode = false;
  final Set<String> _selectedUsers = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedUsers.clear();
      }
    });
  }

  void _toggleUserSelection(String userId) {
    setState(() {
      if (_selectedUsers.contains(userId)) {
        _selectedUsers.remove(userId);
      } else {
        _selectedUsers.add(userId);
      }
    });
  }

  Future<void> _deleteSelectedUsers() async {
    if (_selectedUsers.isEmpty) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Bạn có chắc chắn muốn xóa ${_selectedUsers.length} người dùng?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xóa', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      int successCount = 0;
      int failCount = 0;

      for (final userId in _selectedUsers) {
        try {
          await _firebaseService.deleteUser(userId);
          successCount++;
        } catch (e) {
          failCount++;
        }
      }

      if (mounted) {
        setState(() {
          _isSelectionMode = false;
          _selectedUsers.clear();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              failCount > 0
                  ? 'Đã xóa $successCount người dùng. $failCount lỗi.'
                  : 'Đã xóa $successCount người dùng thành công',
            ),
            backgroundColor: failCount > 0 ? Colors.orange : Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Danh Sách Người Dùng'),
        actions: [
          if (_isSelectionMode && _selectedUsers.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteSelectedUsers,
              tooltip: 'Xóa đã chọn',
            ),
        ],
      ),
      body: Column(
        children: [
          // Ô tìm kiếm + nút chọn nhiều
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm theo username hoặc email',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {});
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(_isSelectionMode ? Icons.close : Icons.checklist),
                  onPressed: _toggleSelectionMode,
                  tooltip:
                      _isSelectionMode ? 'Thoát chế độ chọn' : 'Chọn nhiều',
                ),
              ],
            ),
          ),

          // Danh sách người dùng
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _firebaseService.getUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Lỗi: ${snapshot.error}'),
                  );
                }

                final users = snapshot.data ?? [];
                final searchQuery = _searchController.text.toLowerCase();

                final filteredUsers = users.where((user) {
                  if (searchQuery.isEmpty) return true;
                  return user.username
                          .toLowerCase()
                          .contains(searchQuery) ||
                      user.email.toLowerCase().contains(searchQuery);
                }).toList();

                if (filteredUsers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          searchQuery.isNotEmpty
                              ? 'Không tìm thấy người dùng nào'
                              : 'Chưa có người dùng nào',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];

                    ImageProvider? imageProvider;
                    if (user.image != null && user.image!.isNotEmpty) {
                      try {
                        final decodedBytes = base64Decode(user.image!);
                        imageProvider = MemoryImage(decodedBytes);
                      } catch (_) {}
                    }

                    final isSelected = _selectedUsers.contains(user.id);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: isSelected ? Colors.blue.withOpacity(0.1) : null,
                      child: ListTile(
                        leading: _isSelectionMode
                            ? Checkbox(
                                value: isSelected,
                                onChanged: (value) {
                                  if (user.id != null) {
                                    _toggleUserSelection(user.id!);
                                  }
                                },
                              )
                            : CircleAvatar(
                                radius: 30,
                                backgroundImage: imageProvider,
                                child: imageProvider == null
                                    ? const Icon(Icons.person, size: 30)
                                    : null,
                              ),
                        title: Text(
                          user.username,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Email: ${user.email}'),
                            Text('Password: ${user.password}'),
                          ],
                        ),
                        trailing: _isSelectionMode
                            ? null
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.blue),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              UserFormScreen(user: user),
                                        ),
                                      );
                                    },
                                    tooltip: 'Chỉnh sửa',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title:
                                              const Text('Xác nhận xóa'),
                                          content: Text(
                                              'Bạn có chắc chắn muốn xóa người dùng ${user.username}?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(false),
                                              child: const Text('Hủy'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(true),
                                              child: const Text(
                                                'Xóa',
                                                style: TextStyle(
                                                    color: Colors.red),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (confirm == true &&
                                          context.mounted &&
                                          user.id != null) {
                                        try {
                                          await _firebaseService
                                              .deleteUser(user.id!);
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                    'Đã xóa người dùng thành công'),
                                                backgroundColor:
                                                    Colors.green,
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Lỗi khi xóa: $e'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    },
                                    tooltip: 'Xóa',
                                  ),
                                ],
                              ),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton:
          _isSelectionMode && _selectedUsers.isNotEmpty
              ? FloatingActionButton.extended(
                  onPressed: _deleteSelectedUsers,
                  icon: const Icon(Icons.delete),
                  label: Text('Xóa (${_selectedUsers.length})'),
                  backgroundColor: Colors.red,
                )
              : FloatingActionButton.extended(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const UserFormScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm Người Dùng'),
                ),
    );
  }
}