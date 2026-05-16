import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            );
          },
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search),
          ),
          IconButton(
            onPressed: () {},
            icon: const CircleAvatar(
              backgroundImage: NetworkImage(
                'https://external-preview.redd.it/5khCskGv3q7AgP-u_m9Sd8Gv_fG7p65_tHhZ09K4834.png?auto=webp&s=8e990393f9c6326edb36b571168133543d847a96',
              ),
            ),
          ),
        ],
      ),
      drawer: const Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                title: Text('Community'),
                leading: Icon(Icons.group),
              ),
            ],
          ),
        ),
      ),
      body: const Center(
        child: Text('Welcome to EventSnap!'),
      ),
    );
  }
}
