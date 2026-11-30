import 'package:flutter/material.dart';
import '../../data/bus_repository.dart';
import '../directory/directory_screen.dart';

class BusListScreen extends StatelessWidget {
  const BusListScreen({super.key, this.repository});
  final BusRepository? repository;
  @override
  Widget build(BuildContext context) =>
      DirectoryScreen(stops: false, repository: repository);
}
