import 'package:flutter/material.dart';

class AvatarPickerScreen extends StatelessWidget {
  const AvatarPickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final avatars = [
      '',
      'assets/avatars/avatar1.jpg',
      'assets/avatars/avatar2.jpg',
      'assets/avatars/avatar3.jpg',
      'assets/avatars/avatar4.jpg',
      'assets/avatars/avatar5.jpg',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chọn avatar'),
        backgroundColor: Colors.pink,
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: avatars.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
        ),
        itemBuilder: (context, index) {
          final avatar = avatars[index];
          return GestureDetector(
            onTap: () {
              Navigator.pop(context, avatar);
            },
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: avatar.isEmpty
                    ? const CircleAvatar(
                        radius: 45,
                        backgroundColor: Colors.pink,
                        child:
                            Icon(Icons.person, size: 50, color: Colors.white),
                      )
                    : CircleAvatar(
                        radius: 45,
                        backgroundImage: AssetImage(avatar),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}
