import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// ============================================================================
/// TilePro India — Native Android Showroom Manager (Zero External Packages)
/// Syncs with Google Drive (15 GB Free Apps Script) & runs offline-first.
/// ============================================================================

/// Optional: Paste your Google Drive Web App URL here before building the APK
/// so every phone connects automatically on first launch.
const String kDefaultCloudUrl = 'https://script.google.com/macros/s/AKfycbzbYlXilZktZl4r_6eD7q6vRQjhga_y_u-34vXbFCacjMPk9fw7wPdU6n63wl_LNCsk/exec';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TileProApp());
}

String formatINR(num value) {
  final intVal = value.round();
  final neg = intVal < 0;
  final s = intVal.abs().toString();
  if (s.length <= 3) return '${neg ? '-' : ''}₹$s';
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return '${neg ? '-' : ''}₹${parts.join(',')},$last3';
}

Color parseHexColor(String? hex, {Color fallback = const Color(0xFFF5F0DC)}) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceAll('#', '').trim();
  if (clean.length == 6) {
    final val = int.tryParse('FF$clean', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

String colorToHex(Color c) {
  final r = c.red.toRadixString(16).padLeft(2, '0');
  final g = c.green.toRadixString(16).padLeft(2, '0');
  final b = c.blue.toRadixString(16).padLeft(2, '0');
  return '#${(r + g + b).toUpperCase()}';
}

/// ============================================================================
/// DATA MODELS
/// ============================================================================

class ShopProfile {
  String name;
  String gstin;
  String phone;
  String address;
  String ownerPin;

  ShopProfile({
    required this.name,
    this.gstin = '',
    this.phone = '',
    this.address = '',
    required this.ownerPin,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'gstin': gstin,
        'phone': phone,
        'address': address,
        'ownerPin': ownerPin,
      };

  factory ShopProfile.fromJson(Map<String, dynamic> j) => ShopProfile(
        name: j['name']?.toString() ?? '',
        gstin: j['gstin']?.toString() ?? '',
        phone: j['phone']?.toString() ?? '',
        address: j['address']?.toString() ?? '',
        ownerPin: j['ownerPin']?.toString() ?? '0000',
      );
}

class TileItem {
  String id;
  String name;
  String category;
  String size;
  String finish;
  String color;
  String colorHex;
  double sqftPerBox;
  int tilesPerBox;
  String priceMode; // 'sqft' or 'box'
  double pricePerSqft;
  double pricePerBox;
  int stockBoxes;

  TileItem({
    required this.id,
    required this.name,
    required this.category,
    required this.size,
    required this.finish,
    this.color = 'Ivory / Cream',
    this.colorHex = '#F5F0DC',
    required this.sqftPerBox,
    required this.tilesPerBox,
    required this.priceMode,
    required this.pricePerSqft,
    required this.pricePerBox,
    required this.stockBoxes,
  });

  double get effectiveBoxPrice =>
      priceMode == 'box' && pricePerBox > 0 ? pricePerBox : pricePerSqft * sqftPerBox;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'size': size,
        'finish': finish,
        'color': color,
        'colorHex': colorHex,
        'sqftPerBox': sqftPerBox,
        'tilesPerBox': tilesPerBox,
        'priceMode': priceMode,
        'pricePerSqft': pricePerSqft,
        'pricePerBox': pricePerBox,
        'stockBoxes': stockBoxes,
      };

  factory TileItem.fromJson(Map<String, dynamic> j) {
    final sqft = (j['sqftPerBox'] as num?)?.toDouble() ?? 16.0;
    final pSqft = (j['pricePerSqft'] as num?)?.toDouble() ?? 50.0;
    final pBox = (j['pricePerBox'] as num?)?.toDouble() ?? (pSqft * sqft);
    return TileItem(
      id: j['id']?.toString() ?? 'tile',
      name: j['name']?.toString() ?? 'Tile',
      category: j['category']?.toString() ?? 'Vitrified',
      size: j['size']?.toString() ?? '2x2 ft',
      finish: j['finish']?.toString() ?? 'Glossy',
      color: j['color']?.toString() ?? 'Ivory / Cream',
      colorHex: j['colorHex']?.toString() ?? '#F5F0DC',
      sqftPerBox: sqft,
      tilesPerBox: (j['tilesPerBox'] as num?)?.toInt() ?? 4,
      priceMode: j['priceMode']?.toString() ?? 'sqft',
      pricePerSqft: pSqft,
      pricePerBox: pBox,
      stockBoxes: (j['stockBoxes'] as num?)?.toInt() ?? 0,
    );
  }
}

class BillLineItem {
  String tileId;
  String name;
  String size;
  double sqftPerBox;
  int boxes;
  double ratePerSqft;

  BillLineItem({
    required this.tileId,
    required this.name,
    required this.size,
    required this.sqftPerBox,
    required this.boxes,
    required this.ratePerSqft,
  });

  double get totalSqft => boxes * sqftPerBox;
  double get lineTotal => totalSqft * ratePerSqft;

  Map<String, dynamic> toJson() => {
        'tileId': tileId,
        'name': name,
        'size': size,
        'sqftPerBox': sqftPerBox,
        'boxes': boxes,
        'ratePerSqft': ratePerSqft,
      };

  factory BillLineItem.fromJson(Map<String, dynamic> j) => BillLineItem(
        tileId: j['tileId']?.toString() ?? '',
        name: j['name']?.toString() ?? 'Tile',
        size: j['size']?.toString() ?? '2x4 ft',
        sqftPerBox: (j['sqftPerBox'] as num?)?.toDouble() ?? 16.0,
        boxes: (j['boxes'] as num?)?.toInt() ?? 1,
        ratePerSqft: (j['ratePerSqft'] as num?)?.toDouble() ?? 50.0,
      );
}

class SaleBill {
  String id;
  String customerName;
  String customerPhone;
  String customerAddress;
  String paymentMode;
  List<BillLineItem> items;
  double subtotal;
  double discount;
  double transport;
  double grandTotal;
  int totalBoxes;
  String createdBy;
  String date;

  SaleBill({
    required this.id,
    required this.customerName,
    this.customerPhone = '',
    this.customerAddress = '',
    this.paymentMode = 'Cash',
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.transport,
    required this.grandTotal,
    required this.totalBoxes,
    required this.createdBy,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,
        'paymentMode': paymentMode,
        'items': items.map((e) => e.toJson()).toList(),
        'subtotal': subtotal,
        'discount': discount,
        'transport': transport,
        'grandTotal': grandTotal,
        'totalBoxes': totalBoxes,
        'createdBy': createdBy,
        'date': date,
      };

  factory SaleBill.fromJson(Map<String, dynamic> j) => SaleBill(
        id: j['id']?.toString() ?? 'INV',
        customerName: j['customerName']?.toString() ?? 'Walk-in Customer',
        customerPhone: j['customerPhone']?.toString() ?? '',
        customerAddress: j['customerAddress']?.toString() ?? '',
        paymentMode: j['paymentMode']?.toString() ?? 'Cash',
        items: (j['items'] as List? ?? [])
            .map((e) => BillLineItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        subtotal: (j['subtotal'] as num?)?.toDouble() ?? 0,
        discount: (j['discount'] as num?)?.toDouble() ?? 0,
        transport: (j['transport'] as num?)?.toDouble() ?? 0,
        grandTotal: (j['grandTotal'] as num?)?.toDouble() ?? 0,
        totalBoxes: (j['totalBoxes'] as num?)?.toInt() ?? 0,
        createdBy: j['createdBy']?.toString() ?? 'Staff',
        date: j['date']?.toString() ?? '',
      );
}

class PurchaseEntry {
  String id;
  String supplier;
  String invNo;
  String tileId;
  String tileName;
  int boxes;
  double rateBox;
  double totalAmount;
  String addedBy;
  String date;

  PurchaseEntry({
    required this.id,
    required this.supplier,
    required this.invNo,
    required this.tileId,
    required this.tileName,
    required this.boxes,
    required this.rateBox,
    required this.totalAmount,
    required this.addedBy,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplier': supplier,
        'invNo': invNo,
        'tileId': tileId,
        'tileName': tileName,
        'boxes': boxes,
        'rateBox': rateBox,
        'totalAmount': totalAmount,
        'addedBy': addedBy,
        'date': date,
      };

  factory PurchaseEntry.fromJson(Map<String, dynamic> j) => PurchaseEntry(
        id: j['id']?.toString() ?? 'PUR',
        supplier: j['supplier']?.toString() ?? 'Supplier',
        invNo: j['invNo']?.toString() ?? 'N/A',
        tileId: j['tileId']?.toString() ?? '',
        tileName: j['tileName']?.toString() ?? 'Tile',
        boxes: (j['boxes'] as num?)?.toInt() ?? 0,
        rateBox: (j['rateBox'] as num?)?.toDouble() ?? 0,
        totalAmount: (j['totalAmount'] as num?)?.toDouble() ?? 0,
        addedBy: j['addedBy']?.toString() ?? 'Staff',
        date: j['date']?.toString() ?? '',
      );
}

class StaffMember {
  String id;
  String name;
  String pin;

  StaffMember({required this.id, required this.name, required this.pin});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'pin': pin};

  factory StaffMember.fromJson(Map<String, dynamic> j) => StaffMember(
        id: j['id']?.toString() ?? 'staff',
        name: j['name']?.toString() ?? 'Staff',
        pin: j['pin']?.toString() ?? '1111',
      );
}

class ActivityLog {
  String id;
  String actor;
  String role;
  String action;
  String detail;
  String time;

  ActivityLog({
    required this.id,
    required this.actor,
    required this.role,
    required this.action,
    required this.detail,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actor': actor,
        'role': role,
        'action': action,
        'detail': detail,
        'time': time,
      };

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        id: j['id']?.toString() ?? 'log',
        actor: j['actor']?.toString() ?? 'System',
        role: j['role']?.toString() ?? 'system',
        action: j['action']?.toString() ?? 'INFO',
        detail: j['detail']?.toString() ?? '',
        time: j['time']?.toString() ?? '',
      );
}

/// ============================================================================
/// APP STORE (LOCAL FILE PERSISTENCE + GOOGLE DRIVE CLOUD SYNC)
/// ============================================================================

class ShowroomStore extends ChangeNotifier {
  ShopProfile? shopProfile;
  List<TileItem> tiles = [];
  List<SaleBill> quotes = [];
  List<PurchaseEntry> purchases = [];
  List<StaffMember> staffList = [];
  List<ActivityLog> activityLogs = [];

  String cloudUrl = kDefaultCloudUrl;
  bool cloudConnected = false;
  String? currentUserName;
  String? currentUserRole; // 'owner' or 'staff'

  final List<BillLineItem> activeBillItems = [];
  TileItem? calcPreselectedTile;
  int currentTabIndex = 0;
  Timer? _syncTimer;

  ShowroomStore() {
    _seedDefaults();
    _loadLocalState();
  }

  void _seedDefaults() {
    tiles = [
      TileItem(
        id: 'tile-1',
        name: 'Statuario Royale Gold',
        category: 'Vitrified',
        size: '2x4 ft',
        finish: 'Glossy',
        color: 'White / Gold Vein',
        colorHex: '#F8FAFC',
        sqftPerBox: 16,
        tilesPerBox: 2,
        priceMode: 'sqft',
        pricePerSqft: 68,
        pricePerBox: 1088,
        stockBoxes: 85,
      ),
      TileItem(
        id: 'tile-2',
        name: 'Kajaria Crema Marfil',
        category: 'Floor',
        size: '2x2 ft',
        finish: 'Glossy',
        color: 'Ivory / Cream',
        colorHex: '#F5F0DC',
        sqftPerBox: 16,
        tilesPerBox: 4,
        priceMode: 'sqft',
        pricePerSqft: 44,
        pricePerBox: 704,
        stockBoxes: 140,
      ),
      TileItem(
        id: 'tile-3',
        name: 'Nordic Slate Charcoal',
        category: 'Bathroom',
        size: '1x1.5 ft',
        finish: 'Matte',
        color: 'Charcoal / Black',
        colorHex: '#1E293B',
        sqftPerBox: 9,
        tilesPerBox: 6,
        priceMode: 'sqft',
        pricePerSqft: 42,
        pricePerBox: 378,
        stockBoxes: 62,
      ),
      TileItem(
        id: 'tile-4',
        name: 'Burma Teak Wood Plank',
        category: 'Floor',
        size: '2x4 ft',
        finish: 'Satin',
        color: 'Wood Brown',
        colorHex: '#8B5A2B',
        sqftPerBox: 16,
        tilesPerBox: 2,
        priceMode: 'sqft',
        pricePerSqft: 74,
        pricePerBox: 1184,
        stockBoxes: 48,
      ),
      TileItem(
        id: 'tile-5',
        name: 'Heavy Duty Cobble Stone',
        category: 'Parking',
        size: '1x1 ft',
        finish: 'Rustic',
        color: 'Terracotta',
        colorHex: '#C2410C',
        sqftPerBox: 10,
        tilesPerBox: 10,
        priceMode: 'sqft',
        pricePerSqft: 38,
        pricePerBox: 380,
        stockBoxes: 210,
      ),
    ];
    staffList = [
      StaffMember(id: 'staff-1', name: 'Ramesh (Counter 1)', pin: '1111'),
      StaffMember(id: 'staff-2', name: 'Suresh (Godown)', pin: '2222'),
    ];
  }

  File _getLocalFile() {
    try {
      final appDir = Directory('/data/user/0/com.tilepro.india.tilepro_app/files');
      if (appDir.existsSync()) {
        return File('${appDir.path}/tilepro_local_state.json');
      }
    } catch (_) {}
    return File('${Directory.systemTemp.path}/tilepro_local_state.json');
  }

  Future<void> _loadLocalState() async {
    try {
      final f = _getLocalFile();
      if (await f.exists()) {
        final raw = await f.readAsString();
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _applyJsonState(data);
        if (data['cloudUrl'] != null && data['cloudUrl'].toString().isNotEmpty) {
          cloudUrl = data['cloudUrl'].toString();
        }
        notifyListeners();
      }
    } catch (_) {}

    if (cloudUrl.isNotEmpty) {
      await pullFromCloud();
      _startPeriodicSync();
    }
  }

  Future<void> _saveLocalState() async {
    try {
      final f = _getLocalFile();
      final map = exportStateMap();
      map['cloudUrl'] = cloudUrl;
      await f.writeAsString(jsonEncode(map));
    } catch (_) {}
  }

  void _startPeriodicSync() {
    _syncTimer?.cancel();
    if (cloudUrl.isEmpty) return;
    _syncTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      pullFromCloud();
    });
  }

  Map<String, dynamic> exportStateMap() => {
        'shopProfile': shopProfile?.toJson(),
        'tiles': tiles.map((e) => e.toJson()).toList(),
        'quotes': quotes.map((e) => e.toJson()).toList(),
        'purchases': purchases.map((e) => e.toJson()).toList(),
        'staffList': staffList.map((e) => e.toJson()).toList(),
        'activityLogs': activityLogs.map((e) => e.toJson()).toList(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };

  void _applyJsonState(Map<String, dynamic> data) {
    if (data['shopProfile'] is Map) {
      shopProfile = ShopProfile.fromJson(
          Map<String, dynamic>.from(data['shopProfile'] as Map));
    }
    if (data['tiles'] is List) {
      tiles = (data['tiles'] as List)
          .map((e) => TileItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (data['quotes'] is List) {
      quotes = (data['quotes'] as List)
          .map((e) => SaleBill.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (data['purchases'] is List) {
      purchases = (data['purchases'] as List)
          .map((e) =>
              PurchaseEntry.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (data['staffList'] is List) {
      staffList = (data['staffList'] as List)
          .map((e) => StaffMember.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    if (data['activityLogs'] is List) {
      activityLogs = (data['activityLogs'] as List)
          .map((e) => ActivityLog.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
  }

  String _nowStamp() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    return '$d/$m/${now.year} $h:$min';
  }

  void logActivity(String action, String detail) {
    activityLogs.insert(
      0,
      ActivityLog(
        id: 'log-${DateTime.now().millisecondsSinceEpoch}',
        actor: currentUserName ?? 'System',
        role: currentUserRole ?? 'system',
        action: action,
        detail: detail,
        time: _nowStamp(),
      ),
    );
    if (activityLogs.length > 150) {
      activityLogs = activityLogs.sublist(0, 150);
    }
    _saveLocalState();
    pushToCloud();
    notifyListeners();
  }

  Future<bool> pushToCloud() async {
    if (cloudUrl.trim().isEmpty) return false;
    final client = HttpClient();
    try {
      final uri = Uri.parse(cloudUrl.trim());
      final req = await client.postUrl(uri);
      req.followRedirects = true;
      req.headers.set('Content-Type', 'text/plain; charset=utf-8');
      req.write(jsonEncode(exportStateMap()));
      final res = await req.close();
      await res.drain();
      cloudConnected = res.statusCode >= 200 && res.statusCode < 400;
      notifyListeners();
      return cloudConnected;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  Future<bool> pullFromCloud() async {
    if (cloudUrl.trim().isEmpty) return false;
    final client = HttpClient();
    try {
      final sep = cloudUrl.contains('?') ? '&' : '?';
      final uri = Uri.parse('${cloudUrl.trim()}${sep}action=get');
      final req = await client.getUrl(uri);
      req.followRedirects = true;
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded.isNotEmpty) {
        _applyJsonState(decoded);
        cloudConnected = true;
        await _saveLocalState();
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  void createFirm(ShopProfile profile, String url) {
    shopProfile = profile;
    if (url.trim().isNotEmpty) {
      cloudUrl = url.trim();
      _startPeriodicSync();
    }
    _saveLocalState();
    pushToCloud();
    notifyListeners();
  }

  void updateFirmSettings({
    required String name,
    required String gstin,
    required String phone,
    required String address,
  }) {
    if (shopProfile == null) return;
    shopProfile!.name = name;
    shopProfile!.gstin = gstin.toUpperCase();
    shopProfile!.phone = phone;
    shopProfile!.address = address;
    logActivity(
      'UPDATE_FIRM',
      'Updated Firm/GSTIN settings: $name${gstin.isNotEmpty ? ' (GSTIN: ${gstin.toUpperCase()})' : ''}',
    );
  }

  void updateOwnerPin(String newPin) {
    if (shopProfile == null) return;
    shopProfile!.ownerPin = newPin;
    logActivity('OWNER_PIN_RESET', 'Owner PIN updated via OTP verification');
  }

  void setCloudUrl(String url) {
    cloudUrl = url.trim();
    _saveLocalState();
    if (cloudUrl.isNotEmpty) {
      pushToCloud();
      _startPeriodicSync();
    } else {
      cloudConnected = false;
      _syncTimer?.cancel();
    }
    notifyListeners();
  }

  bool login(String role, String pin) {
    if (shopProfile == null) return false;
    if (role == 'owner') {
      if (pin == shopProfile!.ownerPin) {
        currentUserName = 'Owner';
        currentUserRole = 'owner';
        currentTabIndex = 0;
        logActivity('LOGIN', 'Owner logged in');
        return true;
      }
      return false;
    } else {
      for (final s in staffList) {
        if (s.pin == pin) {
          currentUserName = s.name;
          currentUserRole = 'staff';
          currentTabIndex = 0;
          logActivity('LOGIN', '${s.name} logged in');
          return true;
        }
      }
      return false;
    }
  }

  void logout() {
    currentUserName = null;
    currentUserRole = null;
    notifyListeners();
  }

  void upsertTile(TileItem item) {
    final idx = tiles.indexWhere((t) => t.id == item.id);
    if (idx >= 0) {
      final existing = tiles[idx];
      final changes = <String>[];
      if (existing.name != item.name) {
        changes.add('Name: "${existing.name}" → "${item.name}"');
      }
      if (existing.color != item.color) {
        changes.add('Color: ${existing.color} → ${item.color}');
      }
      if (existing.pricePerSqft.toStringAsFixed(2) !=
          item.pricePerSqft.toStringAsFixed(2)) {
        changes.add(
            'Sq.Ft Rate: ₹${existing.pricePerSqft.toStringAsFixed(2)} → ₹${item.pricePerSqft.toStringAsFixed(2)}');
      }
      if (existing.stockBoxes != item.stockBoxes) {
        changes.add('Stock: ${existing.stockBoxes} → ${item.stockBoxes} bx');
      }
      if (existing.size != item.size) {
        changes.add('Size: ${existing.size} → ${item.size}');
      }
      tiles[idx] = item;
      logActivity('EDIT_TILE',
          'Edited "${item.name}" [${item.color}]: ${changes.isEmpty ? 'Details updated' : changes.join(', ')}');
    } else {
      tiles.insert(0, item);
      logActivity('ADD_TILE',
          'Added "${item.name}" [${item.color}] (${item.size}, ${item.stockBoxes} bx @ ${formatINR(item.effectiveBoxPrice)}/bx)');
    }
  }

  void adjustStock(String tileId, int delta) {
    final idx = tiles.indexWhere((t) => t.id == tileId);
    if (idx < 0) return;
    final prev = tiles[idx].stockBoxes;
    final next = max(0, prev + delta);
    if (prev == next) return;
    tiles[idx].stockBoxes = next;
    logActivity(
        'STOCK_ADJUST', 'Adjusted "${tiles[idx].name}" stock: $prev → $next bx');
  }

  void addTileToBill(TileItem tile, {int boxes = 1}) {
    final existing = activeBillItems.where((b) => b.tileId == tile.id).toList();
    if (existing.isNotEmpty) {
      existing.first.boxes += boxes;
    } else {
      activeBillItems.add(BillLineItem(
        tileId: tile.id,
        name: tile.name,
        size: tile.size,
        sqftPerBox: tile.sqftPerBox,
        boxes: boxes,
        ratePerSqft: tile.pricePerSqft,
      ));
    }
    currentTabIndex = 2;
    notifyListeners();
  }

  void addCustomCalcToBill(String sizeLabel, double sqftPerBox, int boxes) {
    activeBillItems.add(BillLineItem(
      tileId: '',
      name: 'Custom Tile ($sizeLabel)',
      size: sizeLabel,
      sqftPerBox: sqftPerBox,
      boxes: boxes,
      ratePerSqft: 50,
    ));
    currentTabIndex = 2;
    notifyListeners();
  }

  SaleBill saveActiveBill({
    required String customerName,
    required String customerPhone,
    required String customerAddress,
    required String paymentMode,
    required double discount,
    required double transport,
  }) {
    double subtotal = 0;
    int totalBoxes = 0;
    for (final item in activeBillItems) {
      subtotal += item.lineTotal;
      totalBoxes += item.boxes;
      if (item.tileId.isNotEmpty) {
        final tIdx = tiles.indexWhere((t) => t.id == item.tileId);
        if (tIdx >= 0) {
          tiles[tIdx].stockBoxes = max(0, tiles[tIdx].stockBoxes - item.boxes);
        }
      }
    }
    final grandTotal = max(0.0, subtotal - discount + transport);
    final bill = SaleBill(
      id: 'INV-${quotes.length + 101}',
      customerName:
          customerName.trim().isEmpty ? 'Walk-in Customer' : customerName.trim(),
      customerPhone: customerPhone.trim(),
      customerAddress: customerAddress.trim(),
      paymentMode: paymentMode,
      items: activeBillItems
          .map((e) => BillLineItem.fromJson(e.toJson()))
          .toList(),
      subtotal: subtotal,
      discount: discount,
      transport: transport,
      grandTotal: grandTotal,
      totalBoxes: totalBoxes,
      createdBy: currentUserName ?? 'Staff',
      date: _nowStamp(),
    );
    quotes.insert(0, bill);
    activeBillItems.clear();
    logActivity('NEW_SALE',
        'Saved Bill ${bill.id} for ${bill.customerName} [${bill.paymentMode}] ($totalBoxes bx • ${formatINR(grandTotal)})');
    return bill;
  }

  void addPurchase({
    required String supplier,
    required String invNo,
    required TileItem tile,
    required int boxes,
    required double rateBox,
  }) {
    final entry = PurchaseEntry(
      id: 'PUR-${DateTime.now().millisecondsSinceEpoch}',
      supplier: supplier,
      invNo: invNo.isEmpty ? 'N/A' : invNo,
      tileId: tile.id,
      tileName: tile.name,
      boxes: boxes,
      rateBox: rateBox,
      totalAmount: boxes * rateBox,
      addedBy: currentUserName ?? 'Staff',
      date: _nowStamp(),
    );
    tile.stockBoxes += boxes;
    purchases.insert(0, entry);
    logActivity('PURCHASE_INWARD',
        'Purchased $boxes bx of "${tile.name}" from $supplier (${formatINR(entry.totalAmount)})');
  }

  void addStaff(String name, String pin) {
    staffList.add(StaffMember(
      id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      pin: pin,
    ));
    logActivity('ADD_STAFF', 'Added staff login for $name');
  }

  void changeStaffPin(String staffId, String newPin) {
    final idx = staffList.indexWhere((s) => s.id == staffId);
    if (idx < 0) return;
    staffList[idx].pin = newPin;
    logActivity('CHANGE_PIN', 'Updated login PIN for ${staffList[idx].name}');
  }

  void removeStaff(String staffId) {
    staffList.removeWhere((s) => s.id == staffId);
    _saveLocalState();
    pushToCloud();
    notifyListeners();
  }

  bool restoreFromJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _applyJsonState(decoded);
        _saveLocalState();
        pushToCloud();
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  String buildBillPlainText(SaleBill bill) {
    final sb = StringBuffer();
    final firm = shopProfile;
    sb.writeln('*${firm?.name ?? 'TilePro Showroom'}*');
    if (firm != null && firm.address.trim().isNotEmpty) {
      sb.writeln(firm.address.trim());
    }
    if (firm != null && firm.phone.trim().isNotEmpty) {
      sb.writeln('Ph: ${firm.phone.trim()}');
    }
    if (firm != null && firm.gstin.trim().isNotEmpty) {
      sb.writeln('GSTIN: ${firm.gstin.trim()}');
    }
    sb.writeln('--------------------------------');
    sb.writeln('BILL OF SUPPLY (${bill.id})');
    sb.writeln('Date: ${bill.date}');
    sb.writeln('Payment Mode: ${bill.paymentMode}');
    sb.writeln(
        'Customer: ${bill.customerName}${bill.customerPhone.isNotEmpty ? ' (${bill.customerPhone})' : ''}');
    if (bill.customerAddress.isNotEmpty) {
      sb.writeln('Address: ${bill.customerAddress}');
    }
    sb.writeln('--------------------------------');
    for (int i = 0; i < bill.items.length; i++) {
      final it = bill.items[i];
      sb.writeln(
          '${i + 1}. ${it.name} (${it.size}) - ${it.boxes} bx x ${it.sqftPerBox} sqft @ ₹${it.ratePerSqft.toStringAsFixed(0)} = ${formatINR(it.lineTotal)}');
    }
    sb.writeln('--------------------------------');
    sb.writeln('Total Boxes: ${bill.totalBoxes}');
    sb.writeln('Subtotal: ${formatINR(bill.subtotal)}');
    if (bill.discount > 0) sb.writeln('Discount: -${formatINR(bill.discount)}');
    if (bill.transport > 0) {
      sb.writeln('Transport / Unloading: +${formatINR(bill.transport)}');
    }
    sb.writeln('GRAND TOTAL: ${formatINR(bill.grandTotal)}');
    return sb.toString();
  }
}

/// ============================================================================
/// ROOT APP WIDGET
/// ============================================================================

class TileProApp extends StatefulWidget {
  const TileProApp({super.key});

  @override
  State<TileProApp> createState() => _TileProAppState();
}

class _TileProAppState extends State<TileProApp> {
  final ShowroomStore store = ShowroomStore();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TilePro India',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD97706),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD97706),
          brightness: Brightness.dark,
        ),
      ),
      home: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          if (store.shopProfile == null || store.shopProfile!.name.isEmpty) {
            return FirmSetupScreen(store: store);
          }
          if (store.currentUserRole == null) {
            return PinLoginScreen(store: store);
          }
          return MainShowroomShell(store: store);
        },
      ),
    );
  }
}

/// ============================================================================
/// 1. FIRST-TIME FIRM SETUP SCREEN
/// ============================================================================

class FirmSetupScreen extends StatefulWidget {
  final ShowroomStore store;
  const FirmSetupScreen({super.key, required this.store});

  @override
  State<FirmSetupScreen> createState() => _FirmSetupScreenState();
}

class _FirmSetupScreenState extends State<FirmSetupScreen> {
  final nameCtrl = TextEditingController();
  final gstinCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  final pinCtrl = TextEditingController();
  final confirmPinCtrl = TextEditingController();
  final cloudCtrl = TextEditingController(text: kDefaultCloudUrl);
  bool syncing = false;

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFD97706),
                      child: Icon(Icons.store, color: Colors.white, size: 30),
                    ),
                    const SizedBox(height: 12),
                    const Text('Create Your Tiles Firm',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    const Text('One-time showroom setup',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Firm / Showroom Name *',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: gstinCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                          labelText: 'GSTIN (Optional - printed on bill)',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                          labelText: 'Mobile / WhatsApp',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Showroom Address',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: pinCtrl,
                            obscureText: true,
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Owner 4-Digit PIN *',
                                counterText: '',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: confirmPinCtrl,
                            obscureText: true,
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Confirm PIN *',
                                counterText: '',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: cloudCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Google Drive Cloud URL (Optional)',
                          border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          final pin = pinCtrl.text.trim();
                          if (name.isEmpty) {
                            return _toast('Enter Firm / Showroom Name');
                          }
                          if (pin.length != 4 || int.tryParse(pin) == null) {
                            return _toast('Enter a valid 4-digit Owner PIN');
                          }
                          if (pin != confirmPinCtrl.text.trim()) {
                            return _toast('Owner PINs do not match');
                          }
                          widget.store.createFirm(
                            ShopProfile(
                              name: name,
                              gstin: gstinCtrl.text.trim().toUpperCase(),
                              phone: phoneCtrl.text.trim(),
                              address: addressCtrl.text.trim(),
                              ownerPin: pin,
                            ),
                            cloudCtrl.text.trim(),
                          );
                        },
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Create Firm & Continue',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: syncing
                          ? null
                          : () async {
                              if (cloudCtrl.text.trim().isEmpty) {
                                return _toast(
                                    'Paste your Google Drive URL above first');
                              }
                              setState(() => syncing = true);
                              widget.store.cloudUrl = cloudCtrl.text.trim();
                              final ok = await widget.store.pullFromCloud();
                              setState(() => syncing = false);
                              if (!ok || widget.store.shopProfile == null) {
                                _toast('No firm found at that Cloud URL');
                              }
                            },
                      child: Text(syncing
                          ? 'Syncing from Cloud...'
                          : 'Already created on another phone? Sync Firm'),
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
}

/// ============================================================================
/// 2. HIDDEN PIN LOGIN SCREEN
/// ============================================================================

class PinLoginScreen extends StatefulWidget {
  final ShowroomStore store;
  const PinLoginScreen({super.key, required this.store});

  @override
  State<PinLoginScreen> createState() => _PinLoginScreenState();
}

class _PinLoginScreenState extends State<PinLoginScreen> {
  String role = 'staff';
  final pinCtrl = TextEditingController();

  void _attemptLogin() {
    final ok = widget.store.login(role, pinCtrl.text.trim());
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                role == 'owner' ? 'Invalid Owner PIN' : 'Invalid Staff PIN')),
      );
    }
    pinCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFD97706),
                      child:
                          Icon(Icons.lock_outline, color: Colors.white, size: 28),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.store.shopProfile?.name ?? 'TilePro Showroom',
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w900),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const Text('Enter your private 4-digit PIN',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 16),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'staff', label: Text('Staff')),
                        ButtonSegment(value: 'owner', label: Text('Owner')),
                      ],
                      selected: {role},
                      onSelectionChanged: (s) => setState(() => role = s.first),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: pinCtrl,
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 12),
                      onSubmitted: (_) => _attemptLogin(),
                      decoration: const InputDecoration(
                        hintText: '••••',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _attemptLogin,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Unlock Showroom App',
                              style: TextStyle(fontWeight: FontWeight.w800)),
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
}

/// ============================================================================
/// 3. MAIN SHOWROOM SHELL WITH BOTTOM NAVIGATION
/// ============================================================================

class MainShowroomShell extends StatelessWidget {
  final ShowroomStore store;
  const MainShowroomShell({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final isOwner = store.currentUserRole == 'owner';
    final pages = <Widget>[
      CatalogTab(store: store),
      CalculatorTab(store: store),
      BillingTab(store: store),
      BooksTab(store: store),
      if (isOwner) OwnerTab(store: store),
    ];

    final safeIndex = store.currentTabIndex.clamp(0, pages.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              store.shopProfile?.name ?? 'TilePro India',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(
              '${store.currentUserName} (${store.currentUserRole?.toUpperCase()}) • ${store.cloudConnected ? 'Cloud Sync ON' : 'Local'}',
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sync Cloud',
            icon: const Icon(Icons.sync),
            onPressed: () async {
              final ok = await store.pullFromCloud();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(ok
                          ? 'Synced with Google Drive!'
                          : 'Set Cloud URL in Owner tab to sync')),
                );
              }
            },
          ),
          IconButton(
            tooltip: 'Lock / Logout',
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            onPressed: store.logout,
          ),
        ],
      ),
      body: pages[safeIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (idx) {
          store.currentTabIndex = idx;
          store.notifyListeners();
        },
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.grid_view_rounded), label: 'Catalog'),
          const NavigationDestination(
              icon: Icon(Icons.calculate_rounded), label: 'Calc'),
          const NavigationDestination(
              icon: Icon(Icons.receipt_long_rounded), label: 'Bill'),
          const NavigationDestination(
              icon: Icon(Icons.menu_book_rounded), label: 'Books'),
          if (isOwner)
            const NavigationDestination(
                icon: Icon(Icons.admin_panel_settings_rounded), label: 'Owner'),
        ],
      ),
    );
  }
}

/// ============================================================================
/// TAB 1: TILE CATALOG (NO +/- STOCK BUTTONS, WITH COLOUR WHEEL PICKER)
/// ============================================================================

class CatalogTab extends StatefulWidget {
  final ShowroomStore store;
  const CatalogTab({super.key, required this.store});

  @override
  State<CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<CatalogTab> {
  String selectedCategory = 'All';
  String search = '';

  static const List<String> categories = [
    'All',
    'Vitrified',
    'Floor',
    'Wall',
    'Bathroom',
    'Kitchen',
    'Outdoor',
    'Parking',
  ];

  static const Map<String, String> colorPresets = {
    'White': '#FFFFFF',
    'Ivory / Cream': '#F5F0DC',
    'Beige': '#D8C3A5',
    'Light Grey': '#94A3B8',
    'Charcoal / Black': '#1E293B',
    'Wood Brown': '#8B5A2B',
    'Gold Vein': '#F59E0B',
    'Blue': '#0EA5E9',
    'Terracotta': '#C2410C',
  };

  void _openTileForm({TileItem? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final colorCtrl =
        TextEditingController(text: existing?.color ?? 'Ivory / Cream');
    final sizeCtrl = TextEditingController(text: existing?.size ?? '2x4 ft');
    final sqftCtrl =
        TextEditingController(text: (existing?.sqftPerBox ?? 16).toString());
    final tilesBoxCtrl =
        TextEditingController(text: (existing?.tilesPerBox ?? 2).toString());
    final stockCtrl =
        TextEditingController(text: (existing?.stockBoxes ?? 50).toString());
    String category = existing?.category ?? 'Vitrified';
    String finish = existing?.finish ?? 'Glossy';
    String priceMode = existing?.priceMode ?? 'sqft';
    Color selectedColor = parseHexColor(existing?.colorHex);
    double hue = HSVColor.fromColor(selectedColor).hue;
    double sat = HSVColor.fromColor(selectedColor).saturation;
    double val = HSVColor.fromColor(selectedColor).value;

    final rateCtrl = TextEditingController(
      text: existing != null
          ? (priceMode == 'box'
              ? existing.effectiveBoxPrice.toStringAsFixed(0)
              : existing.pricePerSqft.toStringAsFixed(2))
          : '55',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing == null ? 'Add New Tile' : 'Edit Tile Design',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Tile Design Name *',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: category,
                          decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder()),
                          items: categories
                              .where((c) => c != 'All')
                              .map((c) =>
                                  DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => category = v ?? 'Vitrified'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: finish,
                          decoration: const InputDecoration(
                              labelText: 'Finish',
                              border: OutlineInputBorder()),
                          items: const [
                            'Glossy',
                            'Matte',
                            'Satin',
                            'Rustic',
                            'Sugar'
                          ]
                              .map((f) =>
                                  DropdownMenuItem(value: f, child: Text(f)))
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => finish = v ?? 'Glossy'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Tile Color / Colour Wheel',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: colorPresets.entries.map((entry) {
                      final presetColor = parseHexColor(entry.value);
                      return ChoiceChip(
                        avatar: CircleAvatar(
                          backgroundColor: presetColor,
                          radius: 8,
                        ),
                        label: Text(entry.key,
                            style: const TextStyle(fontSize: 11)),
                        selected: colorCtrl.text.trim().toLowerCase() ==
                            entry.key.toLowerCase(),
                        onSelected: (_) {
                          final hsv = HSVColor.fromColor(presetColor);
                          setSheetState(() {
                            colorCtrl.text = entry.key;
                            selectedColor = presetColor;
                            hue = hsv.hue;
                            sat = hsv.saturation;
                            val = hsv.value;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: selectedColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.black26),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Colour Wheel Shade: ${colorToHex(selectedColor)}',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: hue,
                          min: 0,
                          max: 360,
                          label: 'Hue',
                          onChanged: (v) {
                            setSheetState(() {
                              hue = v;
                              selectedColor =
                                  HSVColor.fromAHSV(1, hue, sat < 0.15 ? 0.55 : sat, val < 0.3 ? 0.85 : val)
                                      .toColor();
                              sat = sat < 0.15 ? 0.55 : sat;
                              val = val < 0.3 ? 0.85 : val;
                              if (colorCtrl.text.trim().isEmpty ||
                                  colorCtrl.text.startsWith('Custom (')) {
                                colorCtrl.text =
                                    'Custom (${colorToHex(selectedColor)})';
                              }
                            });
                          },
                        ),
                        Slider(
                          value: val,
                          min: 0.1,
                          max: 1.0,
                          label: 'Brightness',
                          onChanged: (v) {
                            setSheetState(() {
                              val = v;
                              selectedColor =
                                  HSVColor.fromAHSV(1, hue, sat, val).toColor();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: colorCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Color / Shade Name',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: sizeCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Tile Size',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: sqftCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Sq.Ft / Box',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: tilesBoxCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Pcs / Box',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: priceMode,
                          decoration: const InputDecoration(
                              labelText: 'Pricing Basis',
                              border: OutlineInputBorder()),
                          items: const [
                            DropdownMenuItem(
                                value: 'sqft', child: Text('Per Sq.Ft (₹)')),
                            DropdownMenuItem(
                                value: 'box', child: Text('Per Box (₹)')),
                          ],
                          onChanged: (v) =>
                              setSheetState(() => priceMode = v ?? 'sqft'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: rateCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: priceMode == 'box'
                                  ? 'Rate / Box (₹)'
                                  : 'Rate / Sq.Ft (₹)',
                              border: const OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Opening Stock (Boxes)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) return;
                        final sqft =
                            (double.tryParse(sqftCtrl.text) ?? 16).clamp(0.1, 10000.0);
                        final rate =
                            (double.tryParse(rateCtrl.text) ?? 0).clamp(0.0, 1000000.0);
                        final pSqft =
                            priceMode == 'box' ? (rate / sqft) : rate;
                        final pBox =
                            priceMode == 'box' ? rate : (rate * sqft);

                        widget.store.upsertTile(TileItem(
                          id: existing?.id ??
                              'tile-${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          category: category,
                          size: sizeCtrl.text.trim().isEmpty
                              ? '2x2 ft'
                              : sizeCtrl.text.trim(),
                          finish: finish,
                          color: colorCtrl.text.trim().isEmpty
                              ? 'Standard'
                              : colorCtrl.text.trim(),
                          colorHex: colorToHex(selectedColor),
                          sqftPerBox: sqft,
                          tilesPerBox: int.tryParse(tilesBoxCtrl.text) ?? 2,
                          priceMode: priceMode,
                          pricePerSqft: pSqft,
                          pricePerBox: pBox,
                          stockBoxes: int.tryParse(stockCtrl.text) ?? 0,
                        ));
                        Navigator.pop(ctx);
                      },
                      child: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('Save Tile',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final filtered = store.tiles.where((t) {
      final catOk = selectedCategory == 'All' || t.category == selectedCategory;
      final q = search.toLowerCase();
      final qOk = q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.size.toLowerCase().contains(q) ||
          t.color.toLowerCase().contains(q) ||
          t.finish.toLowerCase().contains(q);
      return catOk && qOk;
    }).toList();

    final totalBoxes = store.tiles.fold<int>(0, (s, t) => s + t.stockBoxes);
    final lowCount = store.tiles.where((t) => t.stockBoxes < 15).length;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTileForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Tile'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: Row(
              children: [
                _statCard('Designs', '${store.tiles.length}', Colors.blueGrey),
                const SizedBox(width: 8),
                _statCard('Total Stock', '$totalBoxes bx', Colors.green),
                const SizedBox(width: 8),
                _statCard('Low Stock', '$lowCount', Colors.redAccent),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: categories
                  .map((c) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(c, style: const TextStyle(fontSize: 12)),
                          selected: selectedCategory == c,
                          onSelected: (_) =>
                              setState(() => selectedCategory = c),
                        ),
                      ))
                  .toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search design, size, color, finish...',
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
              itemCount: filtered.length,
              itemBuilder: (ctx, i) {
                final t = filtered[i];
                final low = t.stockBoxes < 15;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: parseHexColor(t.colorHex),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.black26),
                              ),
                              alignment: Alignment.bottomLeft,
                              padding: const EdgeInsets.all(4),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(t.size,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${t.category.toUpperCase()} • ${t.finish.toUpperCase()} • ${t.color.toUpperCase()}',
                                    style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFD97706)),
                                  ),
                                  Text(t.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15)),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      _pill(
                                          '₹${t.pricePerSqft.toStringAsFixed(1)}/sq.ft',
                                          Colors.amber.shade100,
                                          Colors.amber.shade900),
                                      _pill(
                                          '₹${t.effectiveBoxPrice.round()}/bx',
                                          Colors.grey.shade200,
                                          Colors.black87),
                                      _pill(
                                          '${t.stockBoxes} boxes',
                                          low
                                              ? Colors.red.shade100
                                              : Colors.green.shade100,
                                          low
                                              ? Colors.red.shade900
                                              : Colors.green.shade900),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _openTileForm(existing: t),
                            ),
                          ],
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${t.sqftPerBox} sq.ft/box (${t.tilesPerBox} pcs)',
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
                            ),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: () {
                                    store.calcPreselectedTile = t;
                                    store.currentTabIndex = 1;
                                    store.notifyListeners();
                                  },
                                  child: const Text('Calc'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: () => store.addTileToBill(t),
                                  child: const Text('+ Bill'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String val, Color color) => Expanded(
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Text(label,
                    style: const TextStyle(fontSize: 10, color: Colors.grey)),
                Text(val,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: color)),
              ],
            ),
          ),
        ),
      );

  Widget _pill(String txt, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(8)),
        child: Text(txt,
            style: TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
      );
}

/// ============================================================================
/// TAB 2: SMART TILE CALCULATOR (WITH CUSTOM TILE SIZE)
/// ============================================================================

class CalculatorTab extends StatefulWidget {
  final ShowroomStore store;
  const CalculatorTab({super.key, required this.store});

  @override
  State<CalculatorTab> createState() => _CalculatorTabState();
}

class _CalculatorTabState extends State<CalculatorTab> {
  final lenCtrl = TextEditingController(text: '12');
  final widCtrl = TextEditingController(text: '10');
  final directCtrl = TextEditingController(text: '250');
  final wastageCtrl = TextEditingController(text: '10');
  bool directMode = false;
  String preset = '16|2|2x4 ft';
  final customLCtrl = TextEditingController(text: '2');
  final customWCtrl = TextEditingController(text: '4');
  final customPcsCtrl = TextEditingController(text: '2');
  String customUnit = 'ft';
  String? linkedTileId;

  @override
  void initState() {
    super.initState();
    if (widget.store.calcPreselectedTile != null) {
      linkedTileId = widget.store.calcPreselectedTile!.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final netSqft = directMode
        ? (double.tryParse(directCtrl.text) ?? 0)
        : (double.tryParse(lenCtrl.text) ?? 0) *
            (double.tryParse(widCtrl.text) ?? 0);
    final wastage = (double.tryParse(wastageCtrl.text) ?? 10).clamp(0, 50);
    final totalSqft = netSqft * (1 + wastage / 100);

    double sqftBox = 16;
    int pcsBox = 2;
    String sizeLabel = '2x4 ft';
    if (preset == 'custom') {
      final cl = (double.tryParse(customLCtrl.text) ?? 2).clamp(0.1, 10000);
      final cw = (double.tryParse(customWCtrl.text) ?? 2).clamp(0.1, 10000);
      pcsBox = (int.tryParse(customPcsCtrl.text) ?? 2).clamp(1, 500);
      double factor = 1;
      if (customUnit == 'in') factor = 1 / 12;
      if (customUnit == 'mm') factor = 1 / 304.8;
      if (customUnit == 'cm') factor = 1 / 30.48;
      sqftBox = max(0.01, (cl * factor) * (cw * factor) * pcsBox);
      sizeLabel = '${customLCtrl.text}x${customWCtrl.text} $customUnit';
    } else {
      final p = preset.split('|');
      sqftBox = double.tryParse(p[0]) ?? 16;
      pcsBox = int.tryParse(p[1]) ?? 2;
      sizeLabel = p[2];
    }

    final boxes = totalSqft > 0 ? (totalSqft / sqftBox).ceil() : 0;
    final linked = widget.store.tiles
        .where((t) => t.id == linkedTileId)
        .cast<TileItem?>()
        .firstOrNull;
    final estCost = linked != null ? boxes * sqftBox * linked.pricePerSqft : 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Length × Width')),
              ButtonSegment(value: true, label: Text('Direct Sq.Ft')),
            ],
            selected: {directMode},
            onSelectionChanged: (s) => setState(() => directMode = s.first),
          ),
          const SizedBox(height: 12),
          if (!directMode)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: lenCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Length (ft)', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: widCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Width (ft)', border: OutlineInputBorder()),
                  ),
                ),
              ],
            )
          else
            TextField(
              controller: directCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                  labelText: 'Total Area (Sq.Ft)',
                  border: OutlineInputBorder()),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: wastageCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Wastage (%)', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: preset,
                  decoration: const InputDecoration(
                      labelText: 'Tile Size', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(
                        value: '16|2|2x4 ft', child: Text('2×4 ft (16 sqft)')),
                    DropdownMenuItem(
                        value: '16|4|2x2 ft', child: Text('2×2 ft (16 sqft)')),
                    DropdownMenuItem(
                        value: '9|6|1x1.5 ft', child: Text('1×1.5 ft (9 sqft)')),
                    DropdownMenuItem(
                        value: '10|10|1x1 ft', child: Text('1×1 ft (10 sqft)')),
                    DropdownMenuItem(
                        value: '32|2|4x4 ft', child: Text('4×4 ft (32 sqft)')),
                    DropdownMenuItem(
                        value: 'custom', child: Text('Custom Size...')),
                  ],
                  onChanged: (v) => setState(() => preset = v ?? '16|2|2x4 ft'),
                ),
              ),
            ],
          ),
          if (preset == 'custom') ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customLCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'L', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: customWCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'W', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: customUnit,
                    decoration: const InputDecoration(
                        labelText: 'Unit', border: OutlineInputBorder()),
                    items: const ['ft', 'in', 'mm', 'cm']
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (v) => setState(() => customUnit = v ?? 'ft'),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: customPcsCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                        labelText: 'Pcs/Bx', border: OutlineInputBorder()),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          DropdownButtonFormField<String?>(
            value: widget.store.tiles.any((t) => t.id == linkedTileId)
                ? linkedTileId
                : null,
            decoration: const InputDecoration(
                labelText: 'Link Catalog Tile (Optional)',
                border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('-- None --')),
              ...widget.store.tiles.map((t) => DropdownMenuItem<String?>(
                  value: t.id,
                  child: Text('${t.name} (₹${t.pricePerSqft.round()}/sqft)'))),
            ],
            onChanged: (v) => setState(() => linkedTileId = v),
          ),
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF0F172A),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('BOXES REQUIRED',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 11)),
                          Text('$boxes Boxes',
                              style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900)),
                          Text(
                              '${boxes * pcsBox} tiles • ${(boxes * sqftBox).toStringAsFixed(1)} billed sq.ft',
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('EST. COST',
                              style:
                                  TextStyle(color: Colors.grey, fontSize: 11)),
                          Text(
                            linked != null ? formatINR(estCost) : 'Select tile',
                            style: const TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 18,
                                fontWeight: FontWeight.w900),
                          ),
                          Text('Net: ${netSqft.toStringAsFixed(1)} sq.ft',
                              style: const TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: boxes <= 0
                          ? null
                          : () {
                              if (linked != null) {
                                widget.store
                                    .addTileToBill(linked, boxes: boxes);
                              } else {
                                widget.store.addCustomCalcToBill(
                                    sizeLabel, sqftBox, boxes);
                              }
                            },
                      child: const Text('Send Calculated Boxes to Bill →'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// SHARED BILL PREVIEW DIALOG (VIEW, COPY & PRINT/SHARE)
/// ============================================================================

void showBillPreviewDialog(
    BuildContext context, ShowroomStore store, SaleBill bill) {
  final firm = store.shopProfile;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Bill of Supply',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          Text(bill.id,
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFD97706))),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(firm?.name ?? 'TilePro Showroom',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 16)),
              if (firm != null && firm.address.trim().isNotEmpty)
                Text(firm.address.trim(),
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              if (firm != null && firm.phone.trim().isNotEmpty)
                Text('Ph: ${firm.phone.trim()}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              if (firm != null && firm.gstin.trim().isNotEmpty)
                Text('GSTIN: ${firm.gstin.trim()}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
              const Divider(height: 18),
              Text('Date: ${bill.date}', style: const TextStyle(fontSize: 12)),
              Text('Payment Mode: ${bill.paymentMode}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal)),
              const SizedBox(height: 6),
              Text(
                  'Bill To: ${bill.customerName}${bill.customerPhone.isNotEmpty ? ' (${bill.customerPhone})' : ''}',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold)),
              if (bill.customerAddress.isNotEmpty)
                Text('Address: ${bill.customerAddress}',
                    style: const TextStyle(fontSize: 12)),
              const Divider(height: 18),
              ...bill.items.map((it) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${it.name} (${it.size})\n${it.boxes} bx × ${it.sqftPerBox} sqft @ ₹${it.ratePerSqft.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        Text(formatINR(it.lineTotal),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  )),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal'),
                  Text(formatINR(bill.subtotal)),
                ],
              ),
              if (bill.discount > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Discount', style: TextStyle(color: Colors.red)),
                    Text('-${formatINR(bill.discount)}',
                        style: const TextStyle(color: Colors.red)),
                  ],
                ),
              if (bill.transport > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Transport'),
                    Text('+${formatINR(bill.transport)}'),
                  ],
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(formatINR(bill.grandTotal),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFFD97706))),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: const Text('Copy Bill / Print Text'),
          onPressed: () {
            Clipboard.setData(
                ClipboardData(text: store.buildBillPlainText(bill)));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Bill copied! Paste in WhatsApp or Bluetooth Printer app.')),
            );
          },
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// ============================================================================
/// TAB 3: BILLING (ADDRESS, PAYMENT MODE, VIEW BILL, SAVE SALE)
/// ============================================================================

class BillingTab extends StatefulWidget {
  final ShowroomStore store;
  const BillingTab({super.key, required this.store});

  @override
  State<BillingTab> createState() => _BillingTabState();
}

class _BillingTabState extends State<BillingTab> {
  final custNameCtrl = TextEditingController();
  final custPhoneCtrl = TextEditingController();
  final custAddrCtrl = TextEditingController();
  final discountCtrl = TextEditingController(text: '0');
  final transportCtrl = TextEditingController(text: '0');
  String paymentMode = 'Cash';

  static const paymentModes = [
    'Cash',
    'UPI / Online',
    'Bank Transfer',
    'Card',
    'Cheque',
    'Credit / Udhaar',
  ];

  SaleBill _buildDraftBill() {
    double subtotal = 0;
    int boxes = 0;
    for (final it in widget.store.activeBillItems) {
      subtotal += it.lineTotal;
      boxes += it.boxes;
    }
    final disc = double.tryParse(discountCtrl.text) ?? 0;
    final trans = double.tryParse(transportCtrl.text) ?? 0;
    return SaleBill(
      id: 'EST-${widget.store.quotes.length + 101}',
      customerName: custNameCtrl.text.trim().isEmpty
          ? 'Walk-in Customer'
          : custNameCtrl.text.trim(),
      customerPhone: custPhoneCtrl.text.trim(),
      customerAddress: custAddrCtrl.text.trim(),
      paymentMode: paymentMode,
      items: List.from(widget.store.activeBillItems),
      subtotal: subtotal,
      discount: disc,
      transport: trans,
      grandTotal: max(0.0, subtotal - disc + trans),
      totalBoxes: boxes,
      createdBy: widget.store.currentUserName ?? 'Staff',
      date: DateTime.now().toString().substring(0, 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final draft = _buildDraftBill();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: custNameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Customer Name', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: custPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Mobile / WhatsApp',
                      border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: custAddrCtrl,
            decoration: const InputDecoration(
                labelText: 'Customer / Site Delivery Address',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: paymentMode,
            decoration: const InputDecoration(
                labelText: 'Mode of Payment', border: OutlineInputBorder()),
            items: paymentModes
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: (v) => setState(() => paymentMode = v ?? 'Cash'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String?>(
            value: null,
            decoration: const InputDecoration(
                labelText: '+ Add Tile from Catalog',
                border: OutlineInputBorder()),
            items: store.tiles
                .map((t) => DropdownMenuItem<String?>(
                    value: t.id,
                    child: Text('${t.name} (${t.size} • ${t.stockBoxes} bx)')))
                .toList(),
            onChanged: (id) {
              if (id == null) return;
              final tile = store.tiles.firstWhere((t) => t.id == id);
              store.addTileToBill(tile);
              setState(() {});
            },
          ),
          const SizedBox(height: 12),
          if (store.activeBillItems.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                  child: Text('No tiles in bill yet.',
                      style: TextStyle(color: Colors.grey))),
            )
          else
            ...store.activeBillItems.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                            Text(
                                '${item.size} • ${item.boxes} bx × ${item.sqftPerBox} sqft @ ₹${item.ratePerSqft.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          setState(() {
                            if (item.boxes > 1) {
                              item.boxes--;
                            } else {
                              store.activeBillItems.removeAt(idx);
                            }
                          });
                        },
                      ),
                      Text('${item.boxes}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () => setState(() => item.boxes++),
                      ),
                      Text(formatINR(item.lineTotal),
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFD97706))),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: discountCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Discount (₹)', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: transportCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      labelText: 'Transport (₹)', border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total (${draft.totalBoxes} bx)',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(formatINR(draft.grandTotal),
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFD97706))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('View Bill'),
                  onPressed: store.activeBillItems.isEmpty
                      ? null
                      : () => showBillPreviewDialog(context, store, draft),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Sale'),
                  onPressed: store.activeBillItems.isEmpty
                      ? null
                      : () {
                          final saved = store.saveActiveBill(
                            customerName: custNameCtrl.text,
                            customerPhone: custPhoneCtrl.text,
                            customerAddress: custAddrCtrl.text,
                            paymentMode: paymentMode,
                            discount: double.tryParse(discountCtrl.text) ?? 0,
                            transport: double.tryParse(transportCtrl.text) ?? 0,
                          );
                          custNameCtrl.clear();
                          custPhoneCtrl.clear();
                          custAddrCtrl.clear();
                          discountCtrl.text = '0';
                          transportCtrl.text = '0';
                          setState(() => paymentMode = 'Cash');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'Saved ${saved.id} & deducted stock!')),
                          );
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// TAB 4: BOOKS (SALE BOOK, PURCHASE BOOK, STOCK STATUS, CUSTOMER HISTORY)
/// ============================================================================

class BooksTab extends StatefulWidget {
  final ShowroomStore store;
  const BooksTab({super.key, required this.store});

  @override
  State<BooksTab> createState() => _BooksTabState();
}

class _BooksTabState extends State<BooksTab> {
  final supplierCtrl = TextEditingController();
  final invNoCtrl = TextEditingController();
  final boxesCtrl = TextEditingController(text: '50');
  final rateCtrl = TextEditingController(text: '450');
  String? selectedPurTileId;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return DefaultTabController(
      length: 4,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Sale Book'),
              Tab(text: 'Purchase Book'),
              Tab(text: 'Stock Status'),
              Tab(text: 'Customers'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. Sale Book
                store.quotes.isEmpty
                    ? const Center(child: Text('No sales recorded yet.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: store.quotes.length,
                        itemBuilder: (ctx, i) {
                          final q = store.quotes[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text('${q.customerName} (${q.id})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800)),
                              subtitle: Text(
                                '${q.date} • ${q.totalBoxes} bx • ${q.paymentMode}${q.customerAddress.isNotEmpty ? '\n${q.customerAddress}' : ''}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(formatINR(q.grandTotal),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: Colors.green)),
                                  const Text('Tap to View',
                                      style: TextStyle(
                                          fontSize: 10, color: Colors.blue)),
                                ],
                              ),
                              onTap: () =>
                                  showBillPreviewDialog(context, store, q),
                            ),
                          );
                        },
                      ),

                // 2. Purchase Book
                SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              TextField(
                                controller: supplierCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Supplier / Factory Name',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: invNoCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Invoice / Challan No.',
                                    border: OutlineInputBorder()),
                              ),
                              const SizedBox(height: 8),
                              DropdownButtonFormField<String?>(
                                value: store.tiles
                                        .any((t) => t.id == selectedPurTileId)
                                    ? selectedPurTileId
                                    : null,
                                decoration: const InputDecoration(
                                    labelText: 'Tile Design',
                                    border: OutlineInputBorder()),
                                items: store.tiles
                                    .map((t) => DropdownMenuItem<String?>(
                                        value: t.id,
                                        child: Text('${t.name} (${t.size})')))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => selectedPurTileId = v),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: boxesCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                          labelText: 'Boxes',
                                          border: OutlineInputBorder()),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: rateCtrl,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                          labelText: 'Rate / Box (₹)',
                                          border: OutlineInputBorder()),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: () {
                                    if (supplierCtrl.text.trim().isEmpty ||
                                        selectedPurTileId == null) {
                                      return;
                                    }
                                    final tile = store.tiles.firstWhere(
                                        (t) => t.id == selectedPurTileId);
                                    final bx =
                                        int.tryParse(boxesCtrl.text) ?? 1;
                                    final rt =
                                        double.tryParse(rateCtrl.text) ?? 0;
                                    store.addPurchase(
                                      supplier: supplierCtrl.text.trim(),
                                      invNo: invNoCtrl.text.trim(),
                                      tile: tile,
                                      boxes: max(1, bx),
                                      rateBox: max(0, rt),
                                    );
                                    supplierCtrl.clear();
                                    invNoCtrl.clear();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                            content: Text(
                                                'Added +$bx boxes to stock!')));
                                  },
                                  child: const Text(
                                      '+ Save Purchase & Add to Stock'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...store.purchases.map((p) => Card(
                            child: ListTile(
                              title: Text('${p.supplier} — ${p.tileName}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                  'Inv: ${p.invNo} • +${p.boxes} bx @ ₹${p.rateBox.round()}/bx • ${p.date}'),
                              trailing: Text(formatINR(p.totalAmount),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w900)),
                            ),
                          )),
                    ],
                  ),
                ),

                // 3. Stock Status (Dedicated +/- screen)
                ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: store.tiles.length,
                  itemBuilder: (ctx, i) {
                    final t = store.tiles[i];
                    return Card(
                      child: ListTile(
                        title: Text(t.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('${t.size} • ${t.color}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => store.adjustStock(t.id, -1),
                            ),
                            Text('${t.stockBoxes} bx',
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: t.stockBoxes < 15
                                        ? Colors.red
                                        : Colors.green)),
                            IconButton(
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => store.adjustStock(t.id, 1),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // 4. Customer History
                Builder(builder: (ctx) {
                  final map = <String, Map<String, dynamic>>{};
                  for (final q in store.quotes) {
                    final key = (q.customerPhone.isNotEmpty
                            ? q.customerPhone
                            : q.customerName)
                        .toLowerCase();
                    map.putIfAbsent(
                        key,
                        () => {
                              'name': q.customerName,
                              'phone': q.customerPhone,
                              'bills': 0,
                              'boxes': 0,
                              'spent': 0.0,
                            });
                    map[key]!['bills'] = (map[key]!['bills'] as int) + 1;
                    map[key]!['boxes'] =
                        (map[key]!['boxes'] as int) + q.totalBoxes;
                    map[key]!['spent'] =
                        (map[key]!['spent'] as double) + q.grandTotal;
                  }
                  final list = map.values.toList();
                  if (list.isEmpty) {
                    return const Center(
                        child: Text('No customer history yet.'));
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final c = list[i];
                      return Card(
                        child: ListTile(
                          title: Text(c['name'].toString(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(
                              '${c['phone'].toString().isEmpty ? 'No phone' : c['phone']} • ${c['bills']} bills • ${c['boxes']} boxes'),
                          trailing: Text(formatINR(c['spent'] as double),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFFD97706))),
                        ),
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ============================================================================
/// TAB 5: OWNER LIVE DASHBOARD (FIRM & GSTIN SETTINGS, BACKUP, OTP PIN, LOGS)
/// ============================================================================

class OwnerTab extends StatefulWidget {
  final ShowroomStore store;
  const OwnerTab({super.key, required this.store});

  @override
  State<OwnerTab> createState() => _OwnerTabState();
}

class _OwnerTabState extends State<OwnerTab> {
  late TextEditingController shopNameCtrl;
  late TextEditingController shopGstinCtrl;
  late TextEditingController shopPhoneCtrl;
  late TextEditingController shopAddrCtrl;
  late TextEditingController cloudCtrl;
  final newStaffNameCtrl = TextEditingController();
  final newStaffPinCtrl = TextEditingController();
  final otpInputCtrl = TextEditingController();
  final newOwnerPinCtrl = TextEditingController();
  String? generatedOtp;

  @override
  void initState() {
    super.initState();
    final f = widget.store.shopProfile;
    shopNameCtrl = TextEditingController(text: f?.name ?? '');
    shopGstinCtrl = TextEditingController(text: f?.gstin ?? '');
    shopPhoneCtrl = TextEditingController(text: f?.phone ?? '');
    shopAddrCtrl = TextEditingController(text: f?.address ?? '');
    cloudCtrl = TextEditingController(text: widget.store.cloudUrl);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final salesSum = store.quotes.fold<double>(0, (s, q) => s + q.grandTotal);
    final purSum =
        store.purchases.fold<double>(0, (s, p) => s + p.totalAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('TOTAL SALES',
                            style: TextStyle(fontSize: 10, color: Colors.grey)),
                        Text(formatINR(salesSum),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.green)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('TOTAL PURCHASES',
                            style: TextStyle(fontSize: 10, color: Colors.grey)),
                        Text(formatINR(purSum),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.blue)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Firm & GSTIN Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('FIRM PROFILE & GSTIN SETTINGS',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: shopNameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Firm / Showroom Name',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: shopGstinCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                        labelText: 'GSTIN (Optional - printed on bill)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: shopPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'Showroom Mobile / WhatsApp',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: shopAddrCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Showroom Address',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (shopNameCtrl.text.trim().isEmpty) {
                          return _toast('Firm name cannot be empty');
                        }
                        store.updateFirmSettings(
                          name: shopNameCtrl.text.trim(),
                          gstin: shopGstinCtrl.text.trim(),
                          phone: shopPhoneCtrl.text.trim(),
                          address: shopAddrCtrl.text.trim(),
                        );
                        _toast('Firm & GSTIN settings saved!');
                      },
                      child: const Text('Save Firm & GSTIN Details'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Backup & Restore
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DATA BACKUP & RESTORE',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final raw = jsonEncode(store.exportStateMap());
                            Clipboard.setData(ClipboardData(text: raw));
                            _toast(
                                'Full JSON Backup copied! Paste into WhatsApp/Notes to save.');
                          },
                          child: const Text('Take Backup'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            final restoreCtrl = TextEditingController();
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Restore JSON Backup'),
                                content: TextField(
                                  controller: restoreCtrl,
                                  maxLines: 5,
                                  decoration: const InputDecoration(
                                      hintText: 'Paste backup JSON here...',
                                      border: OutlineInputBorder()),
                                ),
                                actions: [
                                  TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Cancel')),
                                  FilledButton(
                                    onPressed: () {
                                      final ok = store.restoreFromJsonString(
                                          restoreCtrl.text.trim());
                                      Navigator.pop(ctx);
                                      _toast(ok
                                          ? 'Backup restored!'
                                          : 'Invalid backup JSON');
                                    },
                                    child: const Text('Restore'),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: const Text('Restore'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Change Owner PIN via OTP
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('OWNER PIN (OTP)',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w900)),
                      TextButton(
                        onPressed: () {
                          final otp =
                              (100000 + Random().nextInt(900000)).toString();
                          setState(() => generatedOtp = otp);
                          _toast('Generated 6-digit OTP');
                        },
                        child: const Text('Generate OTP'),
                      ),
                    ],
                  ),
                  if (generatedOtp != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('Verification OTP: $generatedOtp',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.green)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: otpInputCtrl,
                            maxLength: 6,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: '6-Digit OTP',
                                counterText: '',
                                border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: newOwnerPinCtrl,
                            obscureText: true,
                            maxLength: 4,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'New 4-Digit PIN',
                                counterText: '',
                                border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          if (otpInputCtrl.text.trim() != generatedOtp) {
                            return _toast('Invalid OTP');
                          }
                          final np = newOwnerPinCtrl.text.trim();
                          if (np.length != 4 || int.tryParse(np) == null) {
                            return _toast('Enter valid 4-digit PIN');
                          }
                          store.updateOwnerPin(np);
                          otpInputCtrl.clear();
                          newOwnerPinCtrl.clear();
                          setState(() => generatedOtp = null);
                          _toast('Owner PIN updated!');
                        },
                        child: const Text('Verify OTP & Update Owner PIN'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Staff Manager
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('STAFF LOGINS & PINS',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  ...store.staffList.map((s) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(s.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: const Text('PIN: •••• (Hidden)'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.key, size: 20),
                              onPressed: () {
                                final ctrl = TextEditingController();
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text('Change PIN: ${s.name}'),
                                    content: TextField(
                                      controller: ctrl,
                                      obscureText: true,
                                      maxLength: 4,
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                          labelText: 'New 4-Digit PIN',
                                          border: OutlineInputBorder()),
                                    ),
                                    actions: [
                                      TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Cancel')),
                                      FilledButton(
                                        onPressed: () {
                                          if (ctrl.text.trim().length == 4) {
                                            store.changeStaffPin(
                                                s.id, ctrl.text.trim());
                                            Navigator.pop(ctx);
                                            _toast('PIN updated!');
                                          }
                                        },
                                        child: const Text('Save'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent, size: 20),
                              onPressed: () => store.removeStaff(s.id),
                            ),
                          ],
                        ),
                      )),
                  const Divider(),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: newStaffNameCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Staff Name',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: newStaffPinCtrl,
                          obscureText: true,
                          maxLength: 4,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'PIN',
                              counterText: '',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: () {
                          final n = newStaffNameCtrl.text.trim();
                          final p = newStaffPinCtrl.text.trim();
                          if (n.isEmpty || p.length != 4) {
                            return _toast('Enter name & 4-digit PIN');
                          }
                          store.addStaff(n, p);
                          newStaffNameCtrl.clear();
                          newStaffPinCtrl.clear();
                          _toast('Staff added!');
                        },
                        child: const Text('+'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Google Drive Cloud Sync
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('GOOGLE DRIVE (15 GB) CLOUD SYNC',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: cloudCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Apps Script Web App URL',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        store.setCloudUrl(cloudCtrl.text.trim());
                        _toast('Cloud URL saved & synced!');
                      },
                      child: const Text('Save & Push Cloud'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Live Staff Edit Audit Log
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LIVE STAFF EDIT & ACTIVITY LOG',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  if (store.activityLogs.isEmpty)
                    const Text('No staff edits yet.',
                        style: TextStyle(color: Colors.grey))
                  else
                    ...store.activityLogs.take(35).map((l) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${l.actor} • ${l.action} • ${l.time}',
                                  style: const TextStyle(
                                      fontSize: 10, color: Colors.grey)),
                              Text(l.detail,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
