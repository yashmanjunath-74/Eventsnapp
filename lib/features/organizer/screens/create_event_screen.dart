import 'dart:io';
import 'package:eventsnap/features/organizer/controller/organizer_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:routemaster/routemaster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:routemaster/routemaster.dart';

class CreateEventScreen extends ConsumerStatefulWidget {
  const CreateEventScreen({super.key});

  @override
  ConsumerState<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends ConsumerState<CreateEventScreen> {
  final _titleController = TextEditingController();
  final _venueController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _capacityController = TextEditingController(text: '500');

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isPublishing = false;
  bool _isSavingDraft = false;
  
  final List<Map<String, dynamic>> _ticketTypes = [];
  
  File? _selectedPoster;
  String _selectedCategory = 'General';
  final List<String> _categories = [
    'General',
    'Music',
    'Technology',
    'Art & Culture',
    'Business',
    'Sports',
    'Food & Drink'
  ];

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile != null) {
      setState(() {
        _selectedPoster = File(pickedFile.path);
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _venueController.dispose();
    _descriptionController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF4F46E5),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF111827),
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      // Then pick time
      final time = await showTimePicker(
        context: context,
        initialTime: _selectedTime ?? const TimeOfDay(hour: 18, minute: 0),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFF4F46E5),
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: Color(0xFF111827),
              ),
            ),
            child: child!,
          );
        },
      );
      if (time != null) setState(() => _selectedTime = time);
    }
  }

  String get _dateTimeDisplay {
    if (_selectedDate == null) return 'Tap to select date & time';
    final date =
        '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}';
    if (_selectedTime == null) return date;
    final hour = _selectedTime!.hourOfPeriod.toString().padLeft(2, '0');
    final min = _selectedTime!.minute.toString().padLeft(2, '0');
    final period = _selectedTime!.period == DayPeriod.am ? 'AM' : 'PM';
    return '$date  $hour:$min $period';
  }

  bool get _isFormValid =>
      _titleController.text.trim().isNotEmpty &&
      _venueController.text.trim().isNotEmpty &&
      _selectedDate != null;

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF4F46E5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _saveDraft() async {
    if (_titleController.text.trim().isEmpty) {
      _showSnack('Please enter an event title.', isError: true);
      return;
    }
    setState(() => _isSavingDraft = true);
    try {
      await ref.read(organizerControllerProvider).createEventWithTickets(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        venue: _venueController.text.trim(),
        eventDate: _selectedDate != null && _selectedTime != null
            ? DateTime(
                _selectedDate!.year,
                _selectedDate!.month,
                _selectedDate!.day,
                _selectedTime!.hour,
                _selectedTime!.minute,
              )
            : _selectedDate,
        maxCapacity: int.tryParse(_capacityController.text) ?? 500,
        category: _selectedCategory.toLowerCase(),
        posterFile: _selectedPoster,
        ticketTypes: _ticketTypes,
        // status defaults to 'draft' in the repository
      );
      _showSnack('Draft saved successfully!');
    } catch (e) {
      _showSnack('Failed to save draft: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingDraft = false);
    }
  }

  Future<void> _publishEvent() async {
    if (!_isFormValid) {
      _showSnack('Please fill in Title, Venue, and Date.', isError: true);
      return;
    }
    setState(() => _isPublishing = true);
    try {
      // 1. Create event in Supabase (as draft first)
      final event = await ref.read(organizerControllerProvider).createEventWithTickets(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        venue: _venueController.text.trim(),
        eventDate: DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime?.hour ?? 18,
          _selectedTime?.minute ?? 0,
        ),
        maxCapacity: int.tryParse(_capacityController.text) ?? 500,
        category: _selectedCategory.toLowerCase(),
        posterFile: _selectedPoster,
        ticketTypes: _ticketTypes.isNotEmpty ? _ticketTypes : [
          {
            'name': 'General Admission',
            'price': 0.0,
            'description': 'Standard Entry',
            'benefits': <String>[],
            'max_quantity': 500,
          }
        ],
      );
      // 2. Immediately publish it
      await ref.read(organizerControllerProvider).publishEvent(event.id);
      if (mounted) _showPublishSuccessDialog();
    } catch (e) {
      _showSnack('Failed to publish: ${e.toString()}', isError: true);
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  void _showPublishSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        contentPadding: const EdgeInsets.all(32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4F46E5).withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.rocket_launch_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 24),
            const Text(
              'Event Published! 🎉',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '"${_titleController.text}" is now live and visible to attendees.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280), height: 1.5),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Routemaster.of(context).replace('/organizer-dashboard');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text('View Dashboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _titleController.clear();
                _venueController.clear();
                _descriptionController.clear();
                setState(() {
                  _selectedDate = null;
                  _selectedTime = null;
                  _selectedPoster = null;
                  _selectedCategory = 'General';
                });
              },
              child: const Text('Create Another Event', style: TextStyle(color: Color(0xFF6B7280))),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF111827), size: 18),
          onPressed: () => Routemaster.of(context).pop(),
        ),
        title: const Text(
          'Create Event',
          style: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.bold,
            fontSize: 20,
            fontFamily: 'Manrope',
          ),
        ),
        actions: [
          // Save draft text button in appbar
          TextButton(
            onPressed: _isSavingDraft ? null : _saveDraft,
            child: _isSavingDraft
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4F46E5)),
                  )
                : const Text('Save Draft', style: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            // Subtitle
            const Text(
              'Fill in the details below to bring your event to life.',
              style: TextStyle(fontSize: 14, color: Color(0xFF6B7280), height: 1.5),
            ),
            const SizedBox(height: 28),
            // Form Card
            _buildFormCard(),
            const SizedBox(height: 24),
            // AI Assistant Card
            _buildAiAssistantCard(),
            const SizedBox(height: 24),
            // Poster Upload
            _buildPosterUpload(),
            const SizedBox(height: 24),
            _buildTicketTypesCard(),
            const SizedBox(height: 24),
            // AI Recommendation
            _buildAiRecommendation(),
            const SizedBox(height: 24),
            // Publish Button
            _buildPublishButton(),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('EVENT TITLE *'),
          _buildTextField(
            controller: _titleController,
            hint: 'e.g. Midnight Jazz Festival 2025',
            icon: Icons.title_rounded,
          ),
          const SizedBox(height: 20),
          _buildLabel('DATE & TIME *'),
          _buildDateField(),
          const SizedBox(height: 20),
          _buildLabel('VENUE *'),
          _buildTextField(
            controller: _venueController,
            hint: 'e.g. The Grand Hall, Mumbai',
            icon: Icons.location_on_outlined,
          ),
          const SizedBox(height: 20),
          _buildLabel('MAX CAPACITY'),
          _buildTextField(
            controller: _capacityController,
            hint: '500',
            icon: Icons.people_outline_rounded,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 20),
          _buildLabel('CATEGORY *'),
          _buildCategoryDropdown(),
          const SizedBox(height: 20),
          _buildLabel('DESCRIPTION'),
          _buildTextField(
            controller: _descriptionController,
            hint: 'Describe your event — what to expect, who it\'s for, what\'s included...',
            icon: Icons.notes_rounded,
            isMultiline: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTicketTypesCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabel('TICKET TYPES'),
              TextButton.icon(
                onPressed: _showAddTicketDialog,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Ticket'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF4F46E5),
                ),
              ),
            ],
          ),
          if (_ticketTypes.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF8F8FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Text('No ticket types added. Default "General Admission" will be created.', style: TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
            )
          else
            ..._ticketTypes.map((t) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F8FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t['name'], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111827))),
                            const SizedBox(height: 4),
                            Text('\$${t['price']} • Max: ${t['max_quantity']}', style: const TextStyle(color: Color(0xFF6B7280), fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onPressed: () {
                          setState(() {
                            _ticketTypes.remove(t);
                          });
                        },
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  void _showAddTicketDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '100');
    final benefitsCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Ticket Type'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name (e.g. VIP)')),
              TextField(controller: priceCtrl, decoration: const InputDecoration(labelText: 'Price'), keyboardType: TextInputType.number),
              TextField(controller: qtyCtrl, decoration: const InputDecoration(labelText: 'Max Quantity'), keyboardType: TextInputType.number),
              TextField(controller: benefitsCtrl, decoration: const InputDecoration(labelText: 'Benefits (comma separated)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final price = double.tryParse(priceCtrl.text) ?? 0.0;
              final qty = int.tryParse(qtyCtrl.text) ?? 100;
              final benefits = benefitsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

              if (name.isNotEmpty) {
                setState(() {
                  _ticketTypes.add({
                    'name': name,
                    'price': price,
                    'description': 'Ticket for $name',
                    'benefits': benefits,
                    'max_quantity': qty,
                  });
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4B5563),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isMultiline = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: TextField(
        controller: controller,
        maxLines: isMultiline ? 5 : 1,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: Color(0xFF111827), // ← Dark visible text color
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFADB5BD), fontSize: 14),
          prefixIcon: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Icon(icon, color: const Color(0xFF9CA3AF), size: 18),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 44),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedCategory,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF9CA3AF)),
          style: const TextStyle(
            color: Color(0xFF111827),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedCategory = newValue;
              });
            }
          },
          items: _categories.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDateField() {
    final hasDate = _selectedDate != null;
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: hasDate ? const Color(0xFFEEF2FF) : const Color(0xFFF8F8FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasDate ? const Color(0xFF818CF8) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_month_rounded,
              color: hasDate ? const Color(0xFF4F46E5) : const Color(0xFF9CA3AF),
              size: 18,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _dateTimeDisplay,
                style: TextStyle(
                  color: hasDate ? const Color(0xFF1E1B4B) : const Color(0xFFADB5BD),
                  fontSize: 14,
                  fontWeight: hasDate ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
            ),
            Icon(
              Icons.edit_calendar_outlined,
              color: hasDate ? const Color(0xFF4F46E5) : const Color(0xFFD1D5DB),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiAssistantCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF4F46E5).withValues(alpha: 0.08), const Color(0xFF7C3AED).withValues(alpha: 0.05)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF818CF8).withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome, color: Color(0xFF4F46E5), size: 20),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('AI Content Assistant', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E1B4B))),
                    Text('Auto-generate description & poster', style: TextStyle(fontSize: 12, color: Color(0xFF4F46E5))),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () {
              if (_titleController.text.trim().isEmpty) {
                _showSnack('Enter an event title first to use AI.', isError: true);
                return;
              }
              _descriptionController.text =
                  'Join us for ${_titleController.text}, an extraordinary event that brings together the best minds and most creative spirits. Experience an evening of inspiration, connection, and unforgettable moments. Doors open at ${_selectedTime?.format(context) ?? '6:00 PM'} at ${_venueController.text.isEmpty ? 'a premium venue' : _venueController.text}.';
              _showSnack('AI description generated!');
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)]),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF4F46E5).withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text('Magic Generate', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPosterUpload() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFD1D5DB), width: 1.5),
        ),
        child: _selectedPoster != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(_selectedPoster!, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12)],
                    ),
                    child: const Icon(Icons.add_photo_alternate_outlined, size: 32, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 16),
                  const Text('Upload Event Poster', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF374151))),
                  const SizedBox(height: 4),
                  const Text('JPG, PNG or use AI to generate', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13)),
                ],
              ),
      ),
    );
  }

  Widget _buildAiRecommendation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFECFEFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF67E8F9).withValues(alpha: 0.4)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline, color: Color(0xFF0891B2), size: 22),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI TIP', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0891B2), letterSpacing: 1.2)),
                SizedBox(height: 4),
                Text(
                  'Friday & Saturday events get 40% more bookings. Consider weekends for maximum reach!',
                  style: TextStyle(fontSize: 12, color: Color(0xFF164E63), height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPublishButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isPublishing ? null : _publishEvent,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF4F46E5),
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF4F46E5).withValues(alpha: 0.6),
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isPublishing
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.rocket_launch_rounded, size: 20),
                  SizedBox(width: 10),
                  Text('Publish Event', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ],
              ),
      ),
    );
  }
}
