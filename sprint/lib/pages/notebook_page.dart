import 'package:flutter/material.dart';

class NotebookPage extends StatelessWidget {
  const NotebookPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: _NotebookAppBar(),
      body: Center(
        child: Text(
          '暂无生词本',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      ),
    );
  }
}

class _NotebookAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _NotebookAppBar();

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Notebook'),
      centerTitle: true,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
