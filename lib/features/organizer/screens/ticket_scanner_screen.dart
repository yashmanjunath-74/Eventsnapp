import 'package:eventsnap/features/organizer/controller/organizer_controller.dart';
import 'package:eventsnap/features/organizer/repository/organizer_repository.dart';
import 'package:eventsnap/models/booking_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class TicketScannerScreen extends ConsumerStatefulWidget {
  const TicketScannerScreen({super.key});

  @override
  ConsumerState<TicketScannerScreen> createState() => _TicketScannerScreenState();
}

class _TicketScannerScreenState extends ConsumerState<TicketScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController();
  final TextEditingController _manualEntryController = TextEditingController();
  bool _isSuccess = false;
  bool _isProcessing = false;
  bool _isManualEntry = false;
  BookingModel? _scannedBooking;
  String? _errorMsg;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualEntryController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing || _isSuccess) return;
    
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty) {
      final String? qrCode = barcodes.first.rawValue;
      if (qrCode != null && qrCode.isNotEmpty) {
        _validateCode(qrCode);
      }
    }
  }

  void _validateCode(String code) async {
    setState(() {
      _isProcessing = true;
      _errorMsg = null;
    });

    try {
      final repo = ref.read(organizerRepositoryProvider);
      final booking = await repo.validateQrCode(code);
      if (booking != null) {
        await repo.checkIn(bookingId: booking.id, eventId: booking.eventId);
        ref.invalidate(recentAttendeesProvider);
        setState(() {
          _scannedBooking = booking;
          _isSuccess = true;
        });
        _scannerController.stop();
      } else {
        setState(() {
          _errorMsg = 'Invalid QR Code.';
        });
      }
    } catch (e) {
      setState(() {
        if (e.toString().contains('ALREADY_CHECKED_IN')) {
          _errorMsg = 'Ticket already used!';
        } else {
          _errorMsg = 'Error validating ticket.';
        }
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: CircleAvatar(
            backgroundColor: const Color(0xFFE0E7FF),
            child: const Icon(Icons.person, color: Color(0xFF4F46E5), size: 20),
          ),
        ),
        title: const Text(
          'EventSnap',
          style: TextStyle(
            color: Color(0xFF3730A3),
            fontWeight: FontWeight.bold,
            fontSize: 22,
            fontFamily: 'Manrope',
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.auto_awesome, color: Color(0xFF4B5563)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 24),
            _buildToggle(),
            const SizedBox(height: 32),
            if (_isSuccess) _buildSuccessCard() else _buildScannerView(),
            const SizedBox(height: 48),
            _buildQuickActions(),
            const SizedBox(height: 40),
            _buildStatsSection(),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isManualEntry = false;
                });
                _scannerController.start();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: !_isManualEntry ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: !_isManualEntry ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)] : [],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner, size: 18, color: !_isManualEntry ? const Color(0xFF3730A3) : const Color(0xFF6B7280)),
                  const SizedBox(width: 8),
                  Text('Scan QR', style: TextStyle(fontWeight: FontWeight.bold, color: !_isManualEntry ? const Color(0xFF3730A3) : const Color(0xFF6B7280))),
                ],
              ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _isManualEntry = true;
                });
                _scannerController.stop();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _isManualEntry ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                boxShadow: _isManualEntry ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)] : [],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.keyboard_outlined, size: 18, color: _isManualEntry ? const Color(0xFF3730A3) : const Color(0xFF6B7280)),
                  const SizedBox(width: 8),
                  Text('Manual Entry', style: TextStyle(fontWeight: FontWeight.bold, color: _isManualEntry ? const Color(0xFF3730A3) : const Color(0xFF6B7280))),
                ],
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F5A5E), Color(0xFF063B3F)],
        ),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F5A5E).withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFA5F3FC).withOpacity(0.5),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(color: Color(0xFF0F172A), shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Approved',
            style: TextStyle(color: Color(0xFFA5F3FC), fontSize: 36, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Access Granted',
            style: TextStyle(color: Colors.white70, fontSize: 18),
          ),
          const SizedBox(height: 32),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.2),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                const Text(
                  'ATTENDEE',
                  style: TextStyle(color: Color(0xFFA5F3FC), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
                const SizedBox(height: 8),
                Text(
                  _scannedBooking?.attendeeName ?? 'Guest',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  _scannedBooking?.ticketTypeName ?? 'General Ticket',
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _isSuccess = false;
                _scannedBooking = null;
              });
              _scannerController.start();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF3730A3),
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
            ),
            child: const Text('Next Attendee', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerView() {
    if (_isManualEntry) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        height: 400,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)],
        ),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.pin_outlined, size: 48, color: Color(0xFF3730A3)),
            const SizedBox(height: 24),
            const Text(
              'Enter Ticket Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827)),
            ),
            const SizedBox(height: 8),
            const Text(
              'If the QR scanner fails, manually enter the 6-character ticket code.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _manualEntryController,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 8),
              decoration: InputDecoration(
                hintText: 'XXXXXX',
                filled: true,
                fillColor: const Color(0xFFF3F4F6),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : () {
                  final code = _manualEntryController.text.trim();
                  if (code.isNotEmpty) {
                    _validateCode(code);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isProcessing 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Validate Code', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
              ),
            ),
            if (_errorMsg != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      height: 400,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(40),
            child: MobileScanner(
              controller: _scannerController,
              onDetect: _onDetect,
            ),
          ),
          if (_isProcessing)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          if (_errorMsg != null)
            Positioned(
              bottom: 20,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_errorMsg!, style: const TextStyle(color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildActionButton(Icons.flashlight_on_rounded, 'TORCH'),
        const SizedBox(width: 48),
        _buildActionButton(Icons.history_rounded, 'HISTORY'),
      ],
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle),
          child: Icon(icon, color: const Color(0xFF3730A3), size: 28),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 1),
        ),
      ],
    );
  }

  Widget _buildStatsSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 20)],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                const Text('CHECKED IN', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 1)),
                const SizedBox(height: 8),
                const Text('1,248', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF3730A3))),
              ],
            ),
          ),
          Container(width: 1, height: 40, color: const Color(0xFFE5E7EB)),
          Expanded(
            child: Column(
              children: [
                const Text('REMAINING', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF6B7280), letterSpacing: 1)),
                const SizedBox(height: 8),
                const Text('352', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildNavItem(Icons.home_outlined, 'HOME', false),
          _buildNavItem(Icons.explore_outlined, 'EXPLORE', true),
          _buildNavItem(Icons.confirmation_number_outlined, 'TICKETS', false),
          _buildNavItem(Icons.person_outline, 'PROFILE', false),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFEDE9FE) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isActive ? const Color(0xFF4F46E5) : const Color(0xFF9CA3AF), size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: isActive ? const Color(0xFF4F46E5) : const Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }
}
