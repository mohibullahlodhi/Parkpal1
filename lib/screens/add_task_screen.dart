import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'agentscreens/location_picker_screen.dart';

class AddTaskScreen extends StatefulWidget {
  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _contentController = TextEditingController();
  final _locationController = TextEditingController();
  String _selectedPriority = 'Low';
  double? _latitude;
  double? _longitude;

  @override
  void dispose() {
    _nameController.dispose();
    _contentController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Add Task', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF667eea),
                Color(0xFF764ba2),
                Color(0xFF6B73FF),
                Color(0xFF9A9CE3),
              ],
            ),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: size.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF667eea),
              Color(0xFF764ba2),
              Color(0xFF6B73FF),
              Color(0xFF9A9CE3),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isTablet ? 24.0 : 16.0,
                vertical: 20,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildGlassTextField(
                      controller: _nameController,
                      labelText: 'Task Name',
                      icon: Icons.title,
                      isRequired: true,
                    ),
                    _buildGlassTextField(
                      controller: _contentController,
                      labelText: 'Task Content',
                      icon: Icons.description,
                      isRequired: true,
                      maxLines: 3,
                    ),
                    // Full width location text field
                    _buildGlassTextField(
                      controller: _locationController,
                      labelText: 'Location',
                      icon: Icons.location_on,
                      isRequired: true,
                      maxLines: 2,
                    ),

                    const SizedBox(height: 8),

                    // Inline "Choose on map" link below the location field
                    GestureDetector(
                      onTap: () async {
                        final LatLng? picked = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LocationPickerScreen(
                              initialPosition:
                                  _latitude != null && _longitude != null
                                      ? LatLng(_latitude!, _longitude!)
                                      : null,
                            ),
                          ),
                        );
                        if (picked != null) {
                          setState(() {
                            _latitude = picked.latitude;
                            _longitude = picked.longitude;
                            _locationController.text =
                                'Lat: ${_latitude}, Lng: ${_longitude}';
                          });
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8.0),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: Colors.white70, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              'Choose on map',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                decoration: TextDecoration.underline,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildGlassDropdown(),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.2),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.3),
                            ),
                          ),
                        ),
                        onPressed: _submitTask,
                        child: const Text(
                          'Submit Task',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassTextField({
    required TextEditingController controller,
    required String labelText,
    required IconData icon,
    bool isRequired = false,
    int maxLines = 1,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white.withOpacity(0.22),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: TextFormField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white),
            validator: isRequired
                ? (value) {
                    if (value == null || value.isEmpty) {
                      return '$labelText is required';
                    }
                    return null;
                  }
                : null,
            decoration: InputDecoration(
              hintText: labelText + (isRequired ? ' *' : ''),
              hintStyle: const TextStyle(color: Colors.white70),
              prefixIcon: Icon(icon, color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassDropdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white.withOpacity(0.22),
        border: Border.all(
          color: Colors.white.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: DropdownButtonFormField<String>(
            value: _selectedPriority,
            style: const TextStyle(color: Colors.white),
            dropdownColor: const Color(0xFF764ba2),
            decoration: InputDecoration(
              hintText: 'Priority *',
              hintStyle: const TextStyle(color: Colors.white70),
              prefixIcon: const Icon(Icons.flag, color: Colors.white70),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: const BorderSide(color: Colors.white, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 16,
              ),
            ),
            items: ['Low', 'Medium', 'High'].map((String item) {
              return DropdownMenuItem<String>(
                value: item,
                child: Text(item, style: const TextStyle(color: Colors.white)),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                _selectedPriority = newValue!;
              });
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Priority is required';
              }
              return null;
            },
          ),
        ),
      ),
    );
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    // Prepare task data
    final user = FirebaseAuth.instance.currentUser;
    final taskData = {
      'name': _nameController.text.trim(),
      'content': _contentController.text.trim(),
      'priority': _selectedPriority,
      'location': (_latitude != null && _longitude != null)
          ? {'lat': _latitude, 'lng': _longitude}
          : null,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': user?.uid,
    };

    try {
      // show temporary saving feedback
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saving task...')),
      );

      await FirebaseFirestore.instance.collection('tasks').add(taskData);

      // Close the screen and show success
      if (mounted) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task added successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save task: $e')),
      );
    }
  }
}
