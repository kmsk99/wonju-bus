import 'package:flutter/material.dart';
import '../../data/bus_repository.dart';
import '../directory/directory_screen.dart';

class StopsScreen extends StatelessWidget {
  const StopsScreen({super.key, this.repository});
  final BusRepository? repository;
  @override
  Widget build(BuildContext context) =>
      DirectoryScreen(stops: true, repository: repository);
}
