import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ============================================================================
// STEP 5: PASTE YOUR GOOGLE DRIVE WEB APP URL BETWEEN THE QUOTES BELOW
// Example: 'https://script.google.com/macros/s/AKfycb.../exec'
// ============================================================================
const String kDefaultCloudUrl = 'https://script.google.com/macros/library/d/18_q2Ou8Tfa8o8CNPmlX9Ie_Os0mEyokT72gpCt9fPwDdPeKsNNuybsVn/1';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TileProApp());
}

// ============================================================================
// 1. DATA MODELS
// ============================================================================

class TileItem {
  String id;
  String name;
  String code;
  String brand;
  String category;
  String finish;
  String size;
  double sqftPerBox;
  int pcsPerBox;
  String priceMode; // 'sqft' or 'box'
  double pricePerSqft;
  double pricePerBox;
  int stockBoxes;
  int colorValue;

  TileItem({
    required this.id,
    required this.name,
    required this.code,
    required this.brand,
    required this.category,
    required this.finish,
    required this.size,
    required this.sqftPerBox,
    required this.pcsPerBox,
    required this.priceMode,
    required this.pricePerSqft,
    required this.pricePerBox,
    required this.stockBoxes,
    required this.colorValue,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'code': code,
        'brand': brand,
        'category': category,
        'finish': finish,
        'size': size,
        'sqftPerBox': sqftPerBox,
        'pcsPerBox': pcsPerBox,
        'priceMode': priceMode,
        'pricePerSqft': pricePerSqft,
        'pricePerBox': pricePerBox,
        'stockBoxes': stockBoxes,
        'colorValue': colorValue,
      };

  factory TileItem.fromJson(Map<String, dynamic> j) => TileItem(
        id: j['id']?.toString() ?? 'tile-${DateTime.now().millisecondsSinceEpoch}',
        name: j['name']?.toString() ?? 'Tile',
        code: j['code']?.toString() ?? '',
        brand: j['brand']?.toString() ?? '',
        category: j['category']?.toString() ?? 'Vitrified',
        finish: j['finish']?.toString() ?? 'Glossy',
        size: j['size']?.toString() ?? '2x2 ft',
        sqftPerBox: (j['sqftPerBox'] as num?)?.toDouble() ?? 16.0,
        pcsPerBox: (j['pcsPerBox'] as num?)?.toInt() ?? 4,
        priceMode: j['priceMode']?.toString() ?? 'sqft',
        pricePerSqft: (j['pricePerSqft'] as num?)?.toDouble() ?? 50.0,
        pricePerBox: (j['pricePerBox'] as num?)?.toDouble() ?? 800.0,
        stockBoxes: (j['stockBoxes'] as num?)?.toInt() ?? 0,
        colorValue: (j['colorValue'] as num?)?.toInt() ?? 0xFFE2E8F0,
      );
}

class StaffMember {
  String id;
  String name;
  String pin;
  String role;

  StaffMember({
    required this.id,
    required this.name,
    required this.pin,
    this.role = 'staff',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'pin': pin,
        'role': role,
      };

  factory StaffMember.fromJson(Map<String, dynamic> j) => StaffMember(
        id: j['id']?.toString() ?? 'staff-1',
        name: j['name']?.toString() ?? 'Staff',
        pin: j['pin']?.toString() ?? '1111',
        role: j['role']?.toString() ?? 'staff',
      );
}

class BillLineItem {
  String id;
  String? tileId;
  String name;
  String size;
  double sqftPerBox;
  int boxes;
  double ratePerSqft;

  BillLineItem({
    required this.id,
    this.tileId,
    required this.name,
    required this.size,
    required this.sqftPerBox,
    required this.boxes,
    required this.ratePerSqft,
  });

  double get totalSqft => boxes * sqftPerBox;
  double get lineTotal => totalSqft * ratePerSqft;

  Map<String, dynamic> toJson() => {
        'id': id,
        'tileId': tileId,
        'name': name,
        'size': size,
        'sqftPerBox': sqftPerBox,
        'boxes': boxes,
        'ratePerSqft': ratePerSqft,
      };

  factory BillLineItem.fromJson(Map<String, dynamic> j) => BillLineItem(
        id: j['id']?.toString() ?? 'item',
        tileId: j['tileId']?.toString(),
        name: j['name']?.toString() ?? 'Tile',
        size: j['size']?.toString() ?? '2x2 ft',
        sqftPerBox: (j['sqftPerBox'] as num?)?.toDouble() ?? 16.0,
        boxes: (j['boxes'] as num?)?.toInt() ?? 1,
        ratePerSqft: (j['ratePerSqft'] as num?)?.toDouble() ?? 50.0,
      );
}

class SavedQuote {
  String id;
  String quoteNo;
  String date;
  int createdAt;
  String createdBy;
  String customerName;
  String customerPhone;
  String customerSite;
  String docType;
  List<BillLineItem> items;
  int totalBoxes;
  double totalSqft;
  double subtotal;
  double discount;
  double transport;
  double grandTotal;

  SavedQuote({
    required this.id,
    required this.quoteNo,
    required this.date,
    required this.createdAt,
    required this.createdBy,
    required this.customerName,
    required this.customerPhone,
    required this.customerSite,
    required this.docType,
    required this.items,
    required this.totalBoxes,
    required this.totalSqft,
    required this.subtotal,
    required this.discount,
    required this.transport,
    required this.grandTotal,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'quoteNo': quoteNo,
        'date': date,
        'createdAt': createdAt,
        'createdBy': createdBy,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerSite': customerSite,
        'docType': docType,
        'items': items.map((e) => e.toJson()).toList(),
        'totals': {
          'totalBoxes': totalBoxes,
          'totalSqft': totalSqft,
          'subtotal': subtotal,
          'discount': discount,
          'transport': transport,
          'grandTotal': grandTotal,
        },
      };

  factory SavedQuote.fromJson(Map<String, dynamic> j) {
    final totals = (j['totals'] as Map<String, dynamic>?) ?? {};
    final rawItems = (j['items'] as List?) ?? [];
    return SavedQuote(
      id: j['id']?.toString() ?? 'quote',
      quoteNo: j['quoteNo']?.toString() ?? 'QT-1001',
      date: j['date']?.toString() ?? '',
      createdAt: (j['createdAt'] as num?)?.toInt() ?? 0,
      createdBy: j['createdBy']?.toString() ?? 'Staff',
      customerName: j['customerName']?.toString() ?? 'Walk-in Customer',
      customerPhone: j['customerPhone']?.toString() ?? '',
      customerSite: j['customerSite']?.toString() ?? '',
      docType: j['docType']?.toString() ?? 'ESTIMATE / QUOTATION',
      items: rawItems
          .map((e) => BillLineItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      totalBoxes: (totals['totalBoxes'] as num?)?.toInt() ?? 0,
      totalSqft: (totals['totalSqft'] as num?)?.toDouble() ?? 0,
      subtotal: (totals['subtotal'] as num?)?.toDouble() ?? 0,
      discount: (totals['discount'] as num?)?.toDouble() ?? 0,
      transport: (totals['transport'] as num?)?.toDouble() ?? 0,
      grandTotal: (totals['grandTotal'] as num?)?.toDouble() ?? 0,
    );
  }
}

class ActivityLog {
  String actorName;
  String actorRole;
  String actionType;
  String summary;
  int timestamp;
  String timeFormatted;

  ActivityLog({
    required this.actorName,
    required this.actorRole,
    required this.actionType,
    required this.summary,
    required this.timestamp,
    required this.timeFormatted,
  });

  Map<String, dynamic> toJson() => {
        'actorName': actorName,
        'actorRole': actorRole,
        'actionType': actionType,
        'summary': summary,
        'timestamp': timestamp,
        'timeFormatted': timeFormatted,
      };

  factory ActivityLog.fromJson(Map<String, dynamic> j) => ActivityLog(
        actorName: j['actorName']?.toString() ?? 'Staff',
        actorRole: j['actorRole']?.toString() ?? 'staff',
        actionType: j['actionType']?.toString() ?? 'INFO',
        summary: j['summary']?.toString() ?? '',
        timestamp: (j['timestamp'] as num?)?.toInt() ?? 0,
        timeFormatted: j['timeFormatted']?.toString() ?? '',
      );
}

class ShopProfile {
  String name;
  String gstin;
  String phone;
  String address;
  String ownerPin;

  ShopProfile({
    required this.name,
    required this.gstin,
    required this.phone,
    required this.address,
    this.ownerPin = '0000',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'gstin': gstin,
        'phone': phone,
        'address': address,
        'ownerPin': ownerPin,
      };

  factory ShopProfile.fromJson(Map<String, dynamic> j) => ShopProfile(
        name: j['name']?.toString() ?? 'SHREE GANESH TILES & SANITARYWARE',
        gstin: j['gstin']?.toString() ?? '23AABCS1429B1Z5',
        phone: j['phone']?.toString() ?? '+91 98260 12345',
        address: j['address']?.toString() ??
            'Plot 42, Marble Market, Hoshangabad Road, Bhopal, MP',
        ownerPin: j['ownerPin']?.toString() ?? '0000',
      );
}

// ============================================================================
// 2. HELPERS (INR FORMATTER & DATE FORMATTER)
// ============================================================================

String formatINR(num amount) {
  final rounded = amount.round();
  final str = rounded.abs().toString();
  if (str.length <= 3) return '${rounded < 0 ? '-' : ''}₹$str';
  final last3 = str.substring(str.length - 3);
  final rest = str.substring(0, str.length - 3);
  final reg = RegExp(r'\B(?=(\d{2})+(?!\d))');
  final formattedRest = rest.replaceAll(reg, ',');
  return '${rounded < 0 ? '-' : ''}₹$formattedRest,$last3';
}

String formatNowLabel() {
  final now = DateTime.now();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
  final ampm = now.hour >= 12 ? 'PM' : 'AM';
  final min = now.minute.toString().padLeft(2, '0');
  return '$hour12:$min $ampm, ${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]}';
}

String formatDateOnly() {
  final now = DateTime.now();
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}';
}

// ============================================================================
// 3. CENTRAL APP STORE + FREE FIREBASE CLOUD SYNC ENGINE (NO CREDIT CARD)
// ============================================================================

class TileProStore extends ChangeNotifier {
  bool isDark = false;
  String cloudStatus = 'Local Mode (Setup Free Cloud)';
  bool cloudConnected = false;

  String cloudApiUrl = kDefaultCloudUrl.trim().replaceAll(RegExp(r'/+$'), '');
  String cloudApiKey = '';
  Timer? _pollTimer;

  TileProStore() {
    if (cloudApiUrl.isNotEmpty) {
      configureCloudSync(cloudApiUrl, '');
    }
  }

  ShopProfile shop = ShopProfile(
    name: 'SHREE GANESH TILES & SANITARYWARE',
    gstin: '23AABCS1429B1Z5',
    phone: '+91 98260 12345',
    address: 'Plot 42, Marble Market, Hoshangabad Road, Bhopal, MP',
    ownerPin: '0000',
  );

  List<StaffMember> staffMembers = [
    StaffMember(id: 'staff-1', name: 'Ramesh (Counter 1)', pin: '1111'),
    StaffMember(id: 'staff-2', name: 'Suresh (Godown)', pin: '2222'),
  ];

  StaffMember? activeUser;

  List<TileItem> tiles = [
    TileItem(
      id: 'tile-1',
      name: 'Statuario Royale Gold',
      code: 'KAJ-PGVT-401',
      brand: 'Kajaria Eternity',
      category: 'Vitrified',
      finish: 'Glossy',
      size: '2x4 ft',
      sqftPerBox: 16,
      pcsPerBox: 2,
      priceMode: 'sqft',
      pricePerSqft: 68,
      pricePerBox: 1088,
      stockBoxes: 85,
      colorValue: 0xFFF8FAFC,
    ),
    TileItem(
      id: 'tile-2',
      name: 'Bottochino Crema Marble',
      code: 'SOM-GVT-209',
      brand: 'Somany Duragres',
      category: 'Floor',
      finish: 'Glossy',
      size: '2x2 ft',
      sqftPerBox: 16,
      pcsPerBox: 4,
      priceMode: 'box',
      pricePerSqft: 48,
      pricePerBox: 768,
      stockBoxes: 120,
      colorValue: 0xFFF5EBD6,
    ),
    TileItem(
      id: 'tile-3',
      name: 'Nordic Slate Grey Anti-Skid',
      code: 'JOH-BTH-112',
      brand: 'Johnson Marbonite',
      category: 'Bathroom',
      finish: 'Matte',
      size: '1x1 ft',
      sqftPerBox: 9,
      pcsPerBox: 9,
      priceMode: 'box',
      pricePerSqft: 42,
      pricePerBox: 378,
      stockBoxes: 44,
      colorValue: 0xFF64748B,
    ),
    TileItem(
      id: 'tile-4',
      name: 'Moroccan Floral Highlighter',
      code: 'ORI-WL-305',
      brand: 'Orientbell',
      category: 'Wall',
      finish: 'Satin',
      size: '1x1.5 ft',
      sqftPerBox: 9,
      pcsPerBox: 6,
      priceMode: 'sqft',
      pricePerSqft: 46,
      pricePerBox: 414,
      stockBoxes: 14,
      colorValue: 0xFF0284C7,
    ),
    TileItem(
      id: 'tile-5',
      name: 'Heavy Duty Cobble Stone',
      code: 'NIT-PRK-808',
      brand: 'Nitco Heavy',
      category: 'Parking',
      finish: 'Rustic',
      size: '1.3x1.3 ft',
      sqftPerBox: 8.8,
      pcsPerBox: 5,
      priceMode: 'box',
      pricePerSqft: 52,
      pricePerBox: 457.6,
      stockBoxes: 65,
      colorValue: 0xFF78716C,
    ),
    TileItem(
      id: 'tile-6',
      name: 'Teak Wood Plank Strips',
      code: 'AGL-OUT-510',
      brand: 'Asian Granito',
      category: 'Outdoor',
      finish: 'Rustic',
      size: '4x2 ft',
      sqftPerBox: 16,
      pcsPerBox: 2,
      priceMode: 'sqft',
      pricePerSqft: 64,
      pricePerBox: 1024,
      stockBoxes: 9,
      colorValue: 0xFF92400E,
    ),
  ];

  List<BillLineItem> currentBill = [];
  List<SavedQuote> savedQuotes = [];
  List<ActivityLog> activityLogs = [];

  int activeTabIndex = 0;

  bool get isOwner => activeUser?.role == 'owner';

  bool _isGoogleDriveUrl(String url) => url.contains('script.google.com');

  bool _isFirebaseUrl(String url) =>
      url.contains('firebaseio.com') || url.contains('firebasedatabase.app');

  void toggleTheme() {
    isDark = !isDark;
    notifyListeners();
  }

  void setTab(int idx) {
    activeTabIndex = idx;
    notifyListeners();
  }

  void login(StaffMember user) {
    activeUser = user;
    activeTabIndex = user.role == 'owner' ? 4 : 0;
    logActivity('LOGIN', '${user.name} signed into Android app');
    notifyListeners();
  }

  void logout() {
    activeUser = null;
    notifyListeners();
  }

  void logActivity(String actionType, String summary) {
    final entry = ActivityLog(
      actorName: activeUser?.name ?? 'Showroom User',
      actorRole: activeUser?.role ?? 'staff',
      actionType: actionType,
      summary: summary,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      timeFormatted: formatNowLabel(),
    );
    activityLogs.insert(0, entry);
    if (activityLogs.length > 60) {
      activityLogs = activityLogs.sublist(0, 60);
    }
    notifyListeners();
    pushToCloud();
  }

  void adjustStock(TileItem tile, int delta) {
    tile.stockBoxes = (tile.stockBoxes + delta).clamp(0, 999999);
    logActivity(
      'STOCK',
      '${delta > 0 ? '+' : ''}$delta box on "${tile.name}" (Now ${tile.stockBoxes} boxes)',
    );
  }

  void saveTile(TileItem item, bool isEdit) {
    if (isEdit) {
      final idx = tiles.indexWhere((t) => t.id == item.id);
      if (idx != -1) tiles[idx] = item;
    } else {
      tiles.insert(0, item);
    }
    final rateLabel = item.priceMode == 'box'
        ? '₹${item.pricePerBox.round()}/box'
        : '₹${item.pricePerSqft}/sq.ft';
    logActivity(
      isEdit ? 'EDIT_TILE' : 'ADD_TILE',
      '${isEdit ? 'Updated' : 'Added'} "${item.name}" (${item.size}) at $rateLabel • Stock: ${item.stockBoxes} boxes',
    );
  }

  void addBillItem(BillLineItem item) {
    final existing = item.tileId != null
        ? currentBill.where((e) => e.tileId == item.tileId).toList()
        : <BillLineItem>[];
    if (existing.isNotEmpty) {
      existing.first.boxes += item.boxes;
    } else {
      currentBill.add(item);
    }
    notifyListeners();
  }

  void removeBillItem(int idx) {
    if (idx >= 0 && idx < currentBill.length) {
      currentBill.removeAt(idx);
      notifyListeners();
    }
  }

  void clearBill() {
    currentBill.clear();
    notifyListeners();
  }

  void saveQuote(SavedQuote q) {
    savedQuotes.insert(0, q);
    logActivity(
      'NEW_BILL',
      'Generated ${q.docType} ${q.quoteNo} for ${q.customerName} • ${q.totalBoxes} boxes (${formatINR(q.grandTotal)})',
    );
  }

  void deleteQuote(int idx) {
    if (idx >= 0 && idx < savedQuotes.length) {
      final removed = savedQuotes.removeAt(idx);
      logActivity(
        'DELETE_QUOTE',
        'Deleted ${removed.quoteNo} (${removed.customerName})',
      );
    }
  }

  void addStaff(String name, String pin) {
    staffMembers.add(StaffMember(
      id: 'staff-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      pin: pin,
    ));
    logActivity('STAFF_MGMT', 'Owner created staff account "$name"');
  }

  void removeStaff(String id) {
    if (staffMembers.length <= 1) return;
    final target = staffMembers.where((s) => s.id == id).toList();
    staffMembers.removeWhere((s) => s.id == id);
    if (target.isNotEmpty) {
      logActivity('STAFF_MGMT', 'Owner removed staff "${target.first.name}"');
    }
  }

  void updateShopProfile(ShopProfile updated) {
    shop = updated;
    logActivity('SETTINGS', 'Updated showroom profile & GSTIN');
  }

  // ---- FREE GOOGLE DRIVE (15 GB) & FIREBASE CLOUD SYNC ----

  void configureCloudSync(String url, String key) {
    cloudApiUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    cloudApiKey = key.trim();
    _pollTimer?.cancel();
    if (cloudApiUrl.isNotEmpty) {
      pullFromCloud().then((pulledExisting) {
        if (!pulledExisting) {
          pushToCloud();
        }
      });
      _pollTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => pullFromCloud(),
      );
    } else {
      cloudConnected = false;
      cloudStatus = 'Local Mode (Setup Free Cloud)';
      notifyListeners();
    }
  }

  Future<bool> testCloudHealth(String url, String key) async {
    try {
      final cleanUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
      final isGDrive = _isGoogleDriveUrl(cleanUrl);
      final isFb = _isFirebaseUrl(cleanUrl);
      final Uri targetUri;
      if (isGDrive) {
        targetUri = Uri.parse(
            '$cleanUrl?action=health${key.trim().isNotEmpty ? '&key=${Uri.encodeComponent(key.trim())}' : ''}');
      } else if (isFb) {
        targetUri = Uri.parse(
            '$cleanUrl/.json?shallow=true${key.trim().isNotEmpty ? '&auth=${key.trim()}' : ''}');
      } else {
        targetUri = Uri.parse('$cleanUrl/health');
      }

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await client.getUrl(targetUri);
      req.followRedirects = true;
      if (!isGDrive && !isFb && key.trim().isNotEmpty) {
        req.headers.set('x-api-key', key.trim());
      }
      final res = await req.close();
      await res.drain<void>();
      client.close();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> pullFromCloud() async {
    if (cloudApiUrl.isEmpty) return false;
    try {
      final isGDrive = _isGoogleDriveUrl(cloudApiUrl);
      final isFb = _isFirebaseUrl(cloudApiUrl);
      final Uri targetUri;
      if (isGDrive) {
        targetUri = Uri.parse(
            '$cloudApiUrl?action=get${cloudApiKey.isNotEmpty ? '&key=${Uri.encodeComponent(cloudApiKey)}' : ''}');
      } else if (isFb) {
        targetUri = Uri.parse(
            '$cloudApiUrl/tilepro_state.json${cloudApiKey.isNotEmpty ? '?auth=$cloudApiKey' : ''}');
      } else {
        targetUri = Uri.parse('$cloudApiUrl/state');
      }

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await client.getUrl(targetUri);
      req.followRedirects = true;
      if (!isGDrive && !isFb && cloudApiKey.isNotEmpty) {
        req.headers.set('x-api-key', cloudApiKey);
      }
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        client.close();
        return false;
      }
      final body = await res.transform(utf8.decoder).join();
      client.close();

      final statusLabel = isGDrive
          ? 'Google Drive (15GB) • Live'
          : (isFb ? 'Firebase Cloud • Live' : 'Cloud • Live');

      if (body.trim() == 'null' || body.trim().isEmpty || body.trim() == '{}') {
        cloudConnected = true;
        cloudStatus = statusLabel;
        notifyListeners();
        return false; // Cloud file is empty, caller should seed initial data
      }

      final data = jsonDecode(body) as Map<String, dynamic>;
      if (data.containsKey('error')) return false;

      if (data['tiles'] is List && (data['tiles'] as List).isNotEmpty) {
        tiles = (data['tiles'] as List)
            .map((e) => TileItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (data['staffMembers'] is List &&
          (data['staffMembers'] as List).isNotEmpty) {
        staffMembers = (data['staffMembers'] as List)
            .map((e) => StaffMember.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (data['savedQuotes'] is List) {
        savedQuotes = (data['savedQuotes'] as List)
            .map((e) => SavedQuote.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (data['activityLogs'] is List) {
        activityLogs = (data['activityLogs'] as List)
            .map((e) => ActivityLog.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (data['shopProfile'] is Map) {
        shop = ShopProfile.fromJson(
            Map<String, dynamic>.from(data['shopProfile']));
      }

      cloudConnected = true;
      cloudStatus = statusLabel;
      notifyListeners();
      return true;
    } catch (_) {
      cloudConnected = false;
      cloudStatus = 'Cloud Sync Retrying...';
      notifyListeners();
      return false;
    }
  }

  Future<void> pushToCloud() async {
    if (cloudApiUrl.isEmpty) return;
    try {
      final isGDrive = _isGoogleDriveUrl(cloudApiUrl);
      final isFb = _isFirebaseUrl(cloudApiUrl);
      final Uri targetUri;
      if (isGDrive) {
        targetUri = Uri.parse(
            '$cloudApiUrl${cloudApiKey.isNotEmpty ? '?key=${Uri.encodeComponent(cloudApiKey)}' : ''}');
      } else if (isFb) {
        targetUri = Uri.parse(
            '$cloudApiUrl/tilepro_state.json${cloudApiKey.isNotEmpty ? '?auth=$cloudApiKey' : ''}');
      } else {
        targetUri = Uri.parse('$cloudApiUrl/state');
      }

      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = isFb
          ? await client.putUrl(targetUri)
          : await client.postUrl(targetUri);

      req.headers.set(
          'Content-Type', isGDrive ? 'text/plain; charset=utf-8' : 'application/json');
      if (!isGDrive && !isFb && cloudApiKey.isNotEmpty) {
        req.headers.set('x-api-key', cloudApiKey);
      }

      final payload = jsonEncode({
        'tiles': tiles.map((e) => e.toJson()).toList(),
        'staffMembers': staffMembers.map((e) => e.toJson()).toList(),
        'savedQuotes': savedQuotes.map((e) => e.toJson()).toList(),
        'activityLogs': activityLogs.map((e) => e.toJson()).toList(),
        'shopProfile': shop.toJson(),
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      req.write(payload);
      final res = await req.close();
      await res.drain<void>();
      client.close();

      // Google Apps Script returns 302 redirect after successfully executing doPost()
      final ok = (res.statusCode >= 200 && res.statusCode < 300) ||
          (isGDrive && res.statusCode == 302);
      if (ok) {
        cloudConnected = true;
        cloudStatus = isGDrive
            ? 'Google Drive (15GB) • Live'
            : (isFb ? 'Firebase Cloud • Live' : 'Cloud • Live');
        notifyListeners();
      }
    } catch (_) {
      cloudConnected = false;
      cloudStatus = 'Offline (Local Saved)';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}

// ============================================================================
// 4. ROOT WIDGET & NAVIGATION SHELL
// ============================================================================

class TileProApp extends StatefulWidget {
  const TileProApp({super.key});

  @override
  State<TileProApp> createState() => _TileProAppState();
}

class _TileProAppState extends State<TileProApp> {
  final TileProStore store = TileProStore();

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return MaterialApp(
          title: 'TilePro India',
          debugShowCheckedModeBanner: false,
          themeMode: store.isDark ? ThemeMode.dark : ThemeMode.light,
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
            scaffoldBackgroundColor: const Color(0xFF020617),
          ),
          home: store.activeUser == null
              ? LoginScreen(store: store)
              : MainShellScreen(store: store),
        );
      },
    );
  }
}

// ============================================================================
// 5. STAFF & OWNER PIN LOGIN SCREEN
// ============================================================================

class LoginScreen extends StatefulWidget {
  final TileProStore store;
  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isOwnerRole = false;
  String? selectedStaffId;
  final TextEditingController pinCtrl = TextEditingController();
  String? errorMsg;

  @override
  void initState() {
    super.initState();
    if (widget.store.staffMembers.isNotEmpty) {
      selectedStaffId = widget.store.staffMembers.first.id;
    }
  }

  void _attemptLogin() {
    final pin = pinCtrl.text.trim();
    if (isOwnerRole) {
      if (pin == widget.store.shop.ownerPin) {
        widget.store.login(StaffMember(
          id: 'owner-admin',
          name: 'Owner (Admin)',
          pin: pin,
          role: 'owner',
        ));
      } else {
        setState(() => errorMsg = 'Invalid Owner PIN (Default: 0000)');
      }
      return;
    }

    final match = widget.store.staffMembers
        .where((s) => s.id == selectedStaffId && s.pin == pin)
        .toList();
    if (match.isNotEmpty) {
      widget.store.login(match.first);
    } else {
      setState(() => errorMsg = 'Incorrect 4-digit Staff PIN');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.grid_view_rounded,
                          color: Colors.white, size: 32),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'TilePro India',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Native Android Showroom App',
                      style: TextStyle(fontSize: 12, color: cs.outline),
                    ),
                    const SizedBox(height: 20),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                            value: false,
                            label: Text('Staff Counter'),
                            icon: Icon(Icons.person)),
                        ButtonSegment(
                            value: true,
                            label: Text('Owner / Admin'),
                            icon: Icon(Icons.shield)),
                      ],
                      selected: {isOwnerRole},
                      onSelectionChanged: (v) {
                        setState(() {
                          isOwnerRole = v.first;
                          errorMsg = null;
                          pinCtrl.clear();
                        });
                      },
                    ),
                    const SizedBox(height: 18),
                    if (!isOwnerRole) ...[
                      DropdownButtonFormField<String>(
                        value: selectedStaffId,
                        decoration: InputDecoration(
                          labelText: 'Select Staff Member',
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        items: widget.store.staffMembers
                            .map((s) => DropdownMenuItem(
                                value: s.id, child: Text(s.name)))
                            .toList(),
                        onChanged: (v) => setState(() => selectedStaffId = v),
                      ),
                      const SizedBox(height: 14),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withAlpha(110),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Owner Mode: Live sales, staff activity log, PIN management & Free Cloud sync.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextField(
                      controller: pinCtrl,
                      obscureText: true,
                      maxLength: 4,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        letterSpacing: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        labelText: isOwnerRole
                            ? 'Owner PIN (Demo: 0000)'
                            : '4-Digit Staff PIN (Demo: 1111)',
                        counterText: '',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      onSubmitted: (_) => _attemptLogin(),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 8),
                      Text(errorMsg!,
                          style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _attemptLogin,
                        icon: const Icon(Icons.lock_open),
                        label: const Text('Unlock Showroom App',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Staff: 1111 / 2222  •  Owner: 0000',
                      style: TextStyle(fontSize: 11, color: cs.outline),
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

// ============================================================================
// 6. MAIN SHELL WITH BOTTOM NAVIGATION
// ============================================================================

class MainShellScreen extends StatelessWidget {
  final TileProStore store;
  const MainShellScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final pages = [
      CatalogTab(store: store),
      CalculatorTab(store: store),
      BillingTab(store: store),
      SavedQuotesTab(store: store),
      OwnerMonitorTab(store: store),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TilePro India',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: store.cloudConnected ? Colors.green : Colors.amber,
                  ),
                ),
                const SizedBox(width: 6),
                Text(store.cloudStatus, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: store.logout,
            icon: const Icon(Icons.switch_account, size: 18),
            label: Text(
              store.activeUser?.name.split(' ').first ?? 'User',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: store.toggleTheme,
            icon: Icon(store.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: IndexedStack(index: store.activeTabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: store.activeTabIndex,
        onDestinationSelected: store.setTab,
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: 'Catalog'),
          const NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Calculator'),
          NavigationDestination(
              icon: Badge(
                isLabelVisible: store.currentBill.isNotEmpty,
                label: Text('${store.currentBill.length}'),
                child: const Icon(Icons.receipt_long_outlined),
              ),
              selectedIcon: const Icon(Icons.receipt_long),
              label: 'Billing'),
          const NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Quotes'),
          NavigationDestination(
              icon: const Icon(Icons.analytics_outlined),
              selectedIcon: const Icon(Icons.analytics),
              label: store.isOwner ? 'Owner Live' : 'Activity'),
        ],
      ),
    );
  }
}

// ============================================================================
// 7. TAB 1: TILE CATALOG & INVENTORY (PER BOX OR PER SQ.FT PRICING)
// ============================================================================

class CatalogTab extends StatefulWidget {
  final TileProStore store;
  const CatalogTab({super.key, required this.store});

  @override
  State<CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<CatalogTab> {
  String searchQuery = '';
  String selectedCat = 'All';
  static const categories = [
    'All',
    'Vitrified',
    'Floor',
    'Wall',
    'Bathroom',
    'Outdoor',
    'Parking'
  ];

  void _openAddEditTileSheet({TileItem? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final brandCtrl = TextEditingController(text: existing?.brand ?? '');
    final sqftCtrl =
        TextEditingController(text: (existing?.sqftPerBox ?? 16).toString());
    final pcsCtrl =
        TextEditingController(text: (existing?.pcsPerBox ?? 4).toString());
    final stockCtrl =
        TextEditingController(text: (existing?.stockBoxes ?? 50).toString());

    String category = existing?.category ?? 'Vitrified';
    String finish = existing?.finish ?? 'Glossy';
    String size = existing?.size ?? '2x2 ft';
    String priceMode = existing?.priceMode ?? 'sqft';

    final priceCtrl = TextEditingController(
      text: existing == null
          ? '58'
          : (priceMode == 'box'
              ? existing.pricePerBox.toStringAsFixed(0)
              : existing.pricePerSqft.toString()),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setSheetState) {
          final sqftVal = double.tryParse(sqftCtrl.text) ?? 16.0;
          final enteredPrice = double.tryParse(priceCtrl.text) ?? 0.0;
          final equivLabel = priceMode == 'sqft'
              ? 'Equivalent: ${formatINR(enteredPrice * sqftVal)} / box'
              : 'Equivalent: ₹${(enteredPrice / (sqftVal > 0 ? sqftVal : 16)).toStringAsFixed(2)} / sq.ft';

          return Padding(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing == null
                        ? 'Add New Tile to Inventory'
                        : 'Edit Tile Details',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                        labelText: 'Tile Name / Design *',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: codeCtrl,
                          decoration: const InputDecoration(
                              labelText: 'SKU / Code',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: brandCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Brand',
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
                          items: const ['Glossy', 'Matte', 'Satin', 'Rustic']
                              .map((f) =>
                                  DropdownMenuItem(value: f, child: Text(f)))
                              .toList(),
                          onChanged: (v) =>
                              setSheetState(() => finish = v ?? 'Glossy'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: size,
                          decoration: const InputDecoration(
                              labelText: 'Tile Size',
                              border: OutlineInputBorder()),
                          items: const [
                            '2x2 ft',
                            '2x4 ft',
                            '4x2 ft',
                            '1x1.5 ft',
                            '1x1 ft',
                            '1.3x1.3 ft'
                          ]
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            setSheetState(() {
                              size = v ?? '2x2 ft';
                              const map = {
                                '2x2 ft': [16.0, 4],
                                '2x4 ft': [16.0, 2],
                                '4x2 ft': [16.0, 2],
                                '1x1.5 ft': [9.0, 6],
                                '1x1 ft': [9.0, 9],
                                '1.3x1.3 ft': [8.8, 5],
                              };
                              final preset = map[size];
                              if (preset != null) {
                                sqftCtrl.text = preset[0].toString();
                                pcsCtrl.text = preset[1].toString();
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: sqftCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Sq.Ft / Box',
                              border: OutlineInputBorder()),
                          onChanged: (_) => setSheetState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: pcsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Tiles / Box',
                              border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Stock (Boxes)',
                              border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text('Pricing Entry Mode',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 6),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'sqft', label: Text('Per Sq.Ft (₹)')),
                      ButtonSegment(value: 'box', label: Text('Per Box (₹)')),
                    ],
                    selected: {priceMode},
                    onSelectionChanged: (v) {
                      final nextMode = v.first;
                      final cur = double.tryParse(priceCtrl.text) ?? 0;
                      final s = double.tryParse(sqftCtrl.text) ?? 16;
                      setSheetState(() {
                        priceMode = nextMode;
                        if (cur > 0 && s > 0) {
                          priceCtrl.text = nextMode == 'box'
                              ? (cur * s).round().toString()
                              : (cur / s).toStringAsFixed(2);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: priceMode == 'sqft'
                          ? 'Rate per Sq.Ft (₹)'
                          : 'Price per Box (₹)',
                      helperText: equivLabel,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setSheetState(() {}),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () {
                        if (nameCtrl.text.trim().isEmpty) return;
                        final sBox =
                            (double.tryParse(sqftCtrl.text) ?? 16).clamp(0.1, 1000.0);
                        final pVal = double.tryParse(priceCtrl.text) ?? 0.0;
                        final pSqft =
                            priceMode == 'sqft' ? pVal : (pVal / sBox);
                        final pBox =
                            priceMode == 'box' ? pVal : (pVal * sBox);

                        final item = TileItem(
                          id: existing?.id ??
                              'tile-${DateTime.now().millisecondsSinceEpoch}',
                          name: nameCtrl.text.trim(),
                          code: codeCtrl.text.trim(),
                          brand: brandCtrl.text.trim(),
                          category: category,
                          finish: finish,
                          size: size,
                          sqftPerBox: sBox,
                          pcsPerBox: int.tryParse(pcsCtrl.text) ?? 4,
                          priceMode: priceMode,
                          pricePerSqft: double.parse(pSqft.toStringAsFixed(2)),
                          pricePerBox: double.parse(pBox.toStringAsFixed(2)),
                          stockBoxes: int.tryParse(stockCtrl.text) ?? 0,
                          colorValue: existing?.colorValue ?? 0xFFE2E8F0,
                        );
                        widget.store.saveTile(item, existing != null);
                        Navigator.pop(ctx);
                      },
                      child: const Text('Save Tile & Sync',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final filtered = store.tiles.where((t) {
      final matchCat = selectedCat == 'All' || t.category == selectedCat;
      final q = searchQuery.toLowerCase();
      final matchSearch = q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.code.toLowerCase().contains(q) ||
          t.brand.toLowerCase().contains(q);
      return matchCat && matchSearch;
    }).toList();

    final totalBoxes = store.tiles.fold<int>(0, (s, t) => s + t.stockBoxes);
    final lowStock = store.tiles.where((t) => t.stockBoxes < 15).length;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddEditTileSheet(),
        icon: const Icon(Icons.add),
        label: const Text('Add Tile'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
        children: [
          Row(
            children: [
              _statBox('Designs', '${store.tiles.length}', Colors.blue),
              const SizedBox(width: 8),
              _statBox('Total Stock', '$totalBoxes bx', Colors.green),
              const SizedBox(width: 8),
              _statBox('Low Stock', '$lowStock', Colors.red),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search tile name, SKU, or brand...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => searchQuery = v),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final cat = categories[i];
                return ChoiceChip(
                  label: Text(cat),
                  selected: selectedCat == cat,
                  onSelected: (_) => setState(() => selectedCat = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          ...filtered.map((tile) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Color(tile.colorValue),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${tile.category.toUpperCase()} • ${tile.finish}',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFD97706)),
                                ),
                                Text(tile.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15)),
                                Text('${tile.brand} • ${tile.code}',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600)),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                _openAddEditTileSheet(existing: tile),
                            icon: const Icon(Icons.edit, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _miniMetric('Size', '${tile.size}\n${tile.sqftPerBox} ft²'),
                          _miniMetric('Per Sq.Ft', '₹${tile.pricePerSqft}'),
                          _miniMetric('Per Box', formatINR(tile.pricePerBox)),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              IconButton.filledTonal(
                                onPressed: () => store.adjustStock(tile, -1),
                                icon: const Icon(Icons.remove, size: 16),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  '${tile.stockBoxes} bx',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: tile.stockBoxes < 15
                                        ? Colors.red
                                        : null,
                                  ),
                                ),
                              ),
                              IconButton.filledTonal(
                                onPressed: () => store.adjustStock(tile, 1),
                                icon: const Icon(Icons.add, size: 16),
                              ),
                            ],
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              store.addBillItem(BillLineItem(
                                id: 'item-${DateTime.now().millisecondsSinceEpoch}',
                                tileId: tile.id,
                                name: tile.name,
                                size: tile.size,
                                sqftPerBox: tile.sqftPerBox,
                                boxes: 5,
                                ratePerSqft: tile.pricePerSqft,
                              ));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Added 5 boxes of ${tile.name} to Bill')),
                              );
                            },
                            icon: const Icon(Icons.add_shopping_cart, size: 16),
                            label: const Text('Add to Bill'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val, Color color) {
    return Expanded(
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 2),
              Text(val,
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w900, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniMetric(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}

// ============================================================================
// 8. TAB 2: SMART TILE & BOX CALCULATOR (WITH WORKING CUSTOM TILE SIZE)
// ============================================================================

class CalculatorTab extends StatefulWidget {
  final TileProStore store;
  const CalculatorTab({super.key, required this.store});

  @override
  State<CalculatorTab> createState() => _CalculatorTabState();
}

class _CalculatorTabState extends State<CalculatorTab> {
  String? linkedTileId;
  bool useDirectSqft = false;
  String activePreset = '2x2';

  final lenCtrl = TextEditingController(text: '15');
  final widCtrl = TextEditingController(text: '12');
  final directSqftCtrl = TextEditingController(text: '180');
  final wastageCtrl = TextEditingController(text: '10');
  final sqftBoxCtrl = TextEditingController(text: '16');
  final rateCtrl = TextEditingController(text: '55');

  final customLenCtrl = TextEditingController(text: '2');
  final customWidCtrl = TextEditingController(text: '2');
  final customPcsCtrl = TextEditingController(text: '4');
  String customUnit = 'ft';

  void _selectPreset(String key, double w, double h, int pcs) {
    setState(() {
      activePreset = key;
      if (key == 'custom') {
        _recalcCustomTileBox();
      } else {
        sqftBoxCtrl.text = (w * h * pcs).toStringAsFixed(1);
      }
    });
  }

  void _recalcCustomTileBox() {
    final l = double.tryParse(customLenCtrl.text) ?? 0;
    final w = double.tryParse(customWidCtrl.text) ?? 0;
    final pcs = (int.tryParse(customPcsCtrl.text) ?? 1).clamp(1, 500);

    double lFt = l;
    double wFt = w;
    if (customUnit == 'in') {
      lFt = l / 12.0;
      wFt = w / 12.0;
    } else if (customUnit == 'mm') {
      lFt = l / 304.8;
      wFt = w / 304.8;
    } else if (customUnit == 'cm') {
      lFt = l / 30.48;
      wFt = w / 30.48;
    }
    final boxSqft = (lFt * wFt * pcs).clamp(0.1, 10000.0);
    sqftBoxCtrl.text = boxSqft.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final baseArea = useDirectSqft
        ? (double.tryParse(directSqftCtrl.text) ?? 0)
        : ((double.tryParse(lenCtrl.text) ?? 0) *
            (double.tryParse(widCtrl.text) ?? 0));
    final wastage = double.tryParse(wastageCtrl.text) ?? 10;
    final sqftPerBox =
        (double.tryParse(sqftBoxCtrl.text) ?? 16).clamp(0.1, 10000.0);
    final rate = double.tryParse(rateCtrl.text) ?? 0;

    final areaWithWastage = baseArea * (1 + wastage / 100);
    final boxesNeeded = (areaWithWastage / sqftPerBox).ceil();
    final actualCoverage = boxesNeeded * sqftPerBox;
    final estCost = actualCoverage * rate;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Smart Tile & Box Calculator',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: linkedTileId,
                  decoration: const InputDecoration(
                    labelText: 'Link Catalog Tile (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('-- Custom Calculation --')),
                    ...widget.store.tiles.map((t) => DropdownMenuItem<String?>(
                        value: t.id,
                        child: Text('${t.name} (${t.size})'))),
                  ],
                  onChanged: (v) {
                    setState(() {
                      linkedTileId = v;
                      if (v != null) {
                        final tile =
                            widget.store.tiles.firstWhere((t) => t.id == v);
                        sqftBoxCtrl.text = tile.sqftPerBox.toString();
                        rateCtrl.text = tile.pricePerSqft.toString();
                      }
                    });
                  },
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Length × Width')),
                    ButtonSegment(value: true, label: Text('Direct Sq.Ft')),
                  ],
                  selected: {useDirectSqft},
                  onSelectionChanged: (v) =>
                      setState(() => useDirectSqft = v.first),
                ),
                const SizedBox(height: 12),
                if (!useDirectSqft)
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: lenCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Length (ft)',
                              border: OutlineInputBorder()),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: widCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                              labelText: 'Width (ft)',
                              border: OutlineInputBorder()),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  )
                else
                  TextField(
                    controller: directSqftCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Total Area (Sq.Ft)',
                        border: OutlineInputBorder()),
                    onChanged: (_) => setState(() {}),
                  ),
                const SizedBox(height: 14),
                const Text('Tile Size Preset',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                        label: const Text('2×2 ft'),
                        selected: activePreset == '2x2',
                        onSelected: (_) => _selectPreset('2x2', 2, 2, 4)),
                    ChoiceChip(
                        label: const Text('2×4 ft'),
                        selected: activePreset == '2x4',
                        onSelected: (_) => _selectPreset('2x4', 2, 4, 2)),
                    ChoiceChip(
                        label: const Text('4×2 ft'),
                        selected: activePreset == '4x2',
                        onSelected: (_) => _selectPreset('4x2', 4, 2, 2)),
                    ChoiceChip(
                        label: const Text('1×1.5 ft'),
                        selected: activePreset == '1x1.5',
                        onSelected: (_) => _selectPreset('1x1.5', 1, 1.5, 6)),
                    ChoiceChip(
                        label: const Text('1×1 ft'),
                        selected: activePreset == '1x1',
                        onSelected: (_) => _selectPreset('1x1', 1, 1, 9)),
                    ChoiceChip(
                        label: const Text('Custom'),
                        selected: activePreset == 'custom',
                        onSelected: (_) => _selectPreset('custom', 0, 0, 1)),
                  ],
                ),
                if (activePreset == 'custom') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withAlpha(35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.amber.shade400),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Custom Tile Size',
                                style: TextStyle(fontWeight: FontWeight.bold)),
                            DropdownButton<String>(
                              value: customUnit,
                              items: const [
                                DropdownMenuItem(
                                    value: 'ft', child: Text('Feet (ft)')),
                                DropdownMenuItem(
                                    value: 'in', child: Text('Inches (in)')),
                                DropdownMenuItem(
                                    value: 'mm', child: Text('mm')),
                                DropdownMenuItem(
                                    value: 'cm', child: Text('cm')),
                              ],
                              onChanged: (v) {
                                setState(() {
                                  customUnit = v ?? 'ft';
                                  _recalcCustomTileBox();
                                });
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: customLenCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Len',
                                    border: OutlineInputBorder()),
                                onChanged: (_) =>
                                    setState(_recalcCustomTileBox),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: customWidCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: const InputDecoration(
                                    labelText: 'Wid',
                                    border: OutlineInputBorder()),
                                onChanged: (_) =>
                                    setState(_recalcCustomTileBox),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: customPcsCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                    labelText: 'Pcs/Box',
                                    border: OutlineInputBorder()),
                                onChanged: (_) =>
                                    setState(_recalcCustomTileBox),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: wastageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Wastage %',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: sqftBoxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Sq.Ft/Box',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Rate ₹/ft²',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFF0F172A),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(
                  'Total Area: ${areaWithWastage.toStringAsFixed(1)} sq.ft (incl. ${wastage.round()}% wastage)',
                  style: const TextStyle(color: Colors.amber, fontSize: 12),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _darkMetric('Boxes Needed', '$boxesNeeded', Colors.amber),
                    _darkMetric('Coverage',
                        '${actualCoverage.toStringAsFixed(1)} ft²', Colors.lightBlueAccent),
                    _darkMetric('Est. Cost', formatINR(estCost), Colors.greenAccent),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: boxesNeeded <= 0
                        ? null
                        : () {
                            final linked = linkedTileId != null
                                ? widget.store.tiles
                                    .where((t) => t.id == linkedTileId)
                                    .toList()
                                : <TileItem>[];
                            final sizeLabel = linked.isNotEmpty
                                ? linked.first.size
                                : (activePreset == 'custom'
                                    ? '${customLenCtrl.text}×${customWidCtrl.text} $customUnit'
                                    : activePreset);
                            widget.store.addBillItem(BillLineItem(
                              id: 'calc-${DateTime.now().millisecondsSinceEpoch}',
                              tileId: linked.isNotEmpty ? linked.first.id : null,
                              name: linked.isNotEmpty
                                  ? linked.first.name
                                  : 'Custom Tile ($sizeLabel)',
                              size: sizeLabel,
                              sqftPerBox: sqftPerBox,
                              boxes: boxesNeeded,
                              ratePerSqft: rate,
                            ));
                            widget.store.setTab(2);
                          },
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Add Calculated Boxes to Bill'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _darkMetric(String label, String val, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(val,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w900, fontSize: 18)),
      ],
    );
  }
}

// ============================================================================
// 9. TAB 3: COMPOSITION DEALER BILLING (NO GST TAX, GSTIN DISPLAYED)
// ============================================================================

class BillingTab extends StatefulWidget {
  final TileProStore store;
  const BillingTab({super.key, required this.store});

  @override
  State<BillingTab> createState() => _BillingTabState();
}

class _BillingTabState extends State<BillingTab> {
  final custNameCtrl = TextEditingController();
  final custPhoneCtrl = TextEditingController();
  final custSiteCtrl = TextEditingController();
  final discountCtrl = TextEditingController(text: '0');
  final transportCtrl = TextEditingController(text: '0');
  String docType = 'ESTIMATE / QUOTATION';

  SavedQuote _buildQuoteObject() {
    final items = widget.store.currentBill;
    final totalBoxes = items.fold<int>(0, (s, i) => s + i.boxes);
    final totalSqft = items.fold<double>(0, (s, i) => s + i.totalSqft);
    final subtotal = items.fold<double>(0, (s, i) => s + i.lineTotal);
    final discount = double.tryParse(discountCtrl.text) ?? 0;
    final transport = double.tryParse(transportCtrl.text) ?? 0;
    final grand = ((subtotal - discount) < 0 ? 0.0 : (subtotal - discount)) +
        transport;

    return SavedQuote(
      id: 'quote-${DateTime.now().millisecondsSinceEpoch}',
      quoteNo: 'QT-${1001 + widget.store.savedQuotes.length}',
      date: formatDateOnly(),
      createdAt: DateTime.now().millisecondsSinceEpoch,
      createdBy: widget.store.activeUser?.name ?? 'Staff',
      customerName: custNameCtrl.text.trim().isEmpty
          ? 'Walk-in Customer'
          : custNameCtrl.text.trim(),
      customerPhone: custPhoneCtrl.text.trim(),
      customerSite: custSiteCtrl.text.trim(),
      docType: docType,
      items: items
          .map((e) => BillLineItem(
                id: e.id,
                tileId: e.tileId,
                name: e.name,
                size: e.size,
                sqftPerBox: e.sqftPerBox,
                boxes: e.boxes,
                ratePerSqft: e.ratePerSqft,
              ))
          .toList(),
      totalBoxes: totalBoxes,
      totalSqft: totalSqft,
      subtotal: subtotal,
      discount: discount,
      transport: transport,
      grandTotal: grand,
    );
  }

  void _showBillPreviewDialog(SavedQuote q) {
    final shop = widget.store.shop;
    final lines = <String>[
      '*${shop.name}*',
      if (shop.gstin.isNotEmpty) 'GSTIN: ${shop.gstin} (Composition Dealer)',
      '${q.docType} | ${q.quoteNo} (${q.date})',
      'Customer: ${q.customerName}${q.customerPhone.isNotEmpty ? ' (${q.customerPhone})' : ''}',
      '------------------------',
      ...q.items.map((i) =>
          '• ${i.name} (${i.size}) - ${i.boxes} bx (${i.totalSqft.toStringAsFixed(1)} ft²) @ ₹${i.ratePerSqft}/ft² = ${formatINR(i.lineTotal)}'),
      '------------------------',
      'Subtotal: ${formatINR(q.subtotal)}',
      if (q.discount > 0) 'Discount: -${formatINR(q.discount)}',
      if (q.transport > 0) 'Transport: ${formatINR(q.transport)}',
      '*GRAND TOTAL: ${formatINR(q.grandTotal)}*',
    ];
    final shareText = lines.join('\n');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${q.docType} (${q.quoteNo})'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(shop.name,
                  style: const TextStyle(fontWeight: FontWeight.w900)),
              Text(shop.address, style: const TextStyle(fontSize: 12)),
              Text('Phone: ${shop.phone}',
                  style: const TextStyle(fontSize: 12)),
              if (shop.gstin.isNotEmpty)
                Text('GSTIN: ${shop.gstin}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
              const Text(
                'Composition Taxable Person, not eligible to collect tax on supplies',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
              const Divider(),
              Text('Customer: ${q.customerName}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...q.items.map((i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                            child: Text(
                                '${i.name} (${i.boxes} bx • ${i.totalSqft.toStringAsFixed(1)} ft²)',
                                style: const TextStyle(fontSize: 12))),
                        Text(formatINR(i.lineTotal),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Grand Total',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  Text(formatINR(q.grandTotal),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Colors.green)),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: shareText));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Bill text copied! Paste into WhatsApp.')),
              );
            },
            child: const Text('Copy for WhatsApp'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final quote = _buildQuoteObject();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Customer Bill (Composition)',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 15)),
                    TextButton(
                      onPressed: () {
                        store.clearBill();
                        custNameCtrl.clear();
                        custPhoneCtrl.clear();
                        custSiteCtrl.clear();
                        discountCtrl.text = '0';
                        transportCtrl.text = '0';
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: custNameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Customer Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: custPhoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                            labelText: 'WhatsApp / Mobile',
                            border: OutlineInputBorder()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: docType,
                        decoration: const InputDecoration(
                            labelText: 'Type', border: OutlineInputBorder()),
                        items: const [
                          DropdownMenuItem(
                              value: 'ESTIMATE / QUOTATION',
                              child: Text('Estimate')),
                          DropdownMenuItem(
                              value: 'BILL OF SUPPLY',
                              child: Text('Bill of Supply')),
                        ],
                        onChanged: (v) =>
                            setState(() => docType = v ?? 'ESTIMATE / QUOTATION'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (store.currentBill.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                    'No tiles in bill yet. Add from Catalog or Calculator.'),
              ),
            ),
          )
        else
          ...store.currentBill.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            return Card(
              child: ListTile(
                title: Text(item.name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${item.size} • ${item.boxes} bx (${item.totalSqft.toStringAsFixed(1)} ft²) @ ₹${item.ratePerSqft}/ft²'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(formatINR(item.lineTotal),
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, color: Colors.green)),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => store.removeBillItem(idx),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 10),
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: discountCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Discount (₹)',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: transportCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Transport (₹)',
                            border: OutlineInputBorder()),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                        '${quote.totalBoxes} boxes • ${quote.totalSqft.toStringAsFixed(1)} ft²'),
                    Text(formatINR(quote.grandTotal),
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.green)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: store.currentBill.isEmpty
                            ? null
                            : () {
                                store.saveQuote(quote);
                                store.setTab(3);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          'Saved ${quote.quoteNo} & synced')),
                                );
                              },
                        icon: const Icon(Icons.cloud_upload),
                        label: const Text('Save Quote'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: store.currentBill.isEmpty
                            ? null
                            : () => _showBillPreviewDialog(quote),
                        icon: const Icon(Icons.share),
                        label: const Text('Preview / Share'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 10. TAB 4: SAVED QUOTES HISTORY
// ============================================================================

class SavedQuotesTab extends StatelessWidget {
  final TileProStore store;
  const SavedQuotesTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    if (store.savedQuotes.isEmpty) {
      return const Center(
        child: Text('No saved quotes yet. Create one in the Billing tab.'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: store.savedQuotes.length,
      itemBuilder: (ctx, i) {
        final q = store.savedQuotes[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ListTile(
            title: Text('${q.customerName} (${q.quoteNo})',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(
                '${q.date} • By ${q.createdBy}\n${q.totalBoxes} boxes (${q.totalSqft.toStringAsFixed(1)} ft²)'),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatINR(q.grandTotal),
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, color: Colors.green)),
                InkWell(
                  onTap: () => store.deleteQuote(i),
                  child: const Icon(Icons.delete_outline,
                      size: 18, color: Colors.red),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// 11. TAB 5: OWNER LIVE MONITOR, STAFF MANAGER & FREE CLOUD SETUP
// ============================================================================

class OwnerMonitorTab extends StatelessWidget {
  final TileProStore store;
  const OwnerMonitorTab({super.key, required this.store});

  void _openCloudSetupDialog(BuildContext context) {
    final urlCtrl = TextEditingController(text: store.cloudApiUrl);
    final keyCtrl = TextEditingController(text: store.cloudApiKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Free Cloud Sync (Google Drive)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Paste your Google Drive Apps Script Web App URL (15 GB free, no credit card):',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Google Drive Web App URL',
                  hintText: 'https://script.google.com/macros/s/.../exec',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: keyCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Secret Key (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final ok =
                  await store.testCloudHealth(urlCtrl.text, keyCtrl.text);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok
                        ? 'Cloud Connected Successfully!'
                        : 'Connection failed. Check your Firebase URL & Rules.'),
                  ),
                );
              }
            },
            child: const Text('Test'),
          ),
          FilledButton(
            onPressed: () {
              store.configureCloudSync(urlCtrl.text, keyCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save & Sync'),
          ),
        ],
      ),
    );
  }

  void _openAddStaffDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Staff Login'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'Staff Name (e.g., Vikram Counter 2)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pinCtrl,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '4-Digit PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty &&
                  pinCtrl.text.trim().length == 4) {
                store.addStaff(nameCtrl.text.trim(), pinCtrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openShopProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: store.shop.name);
    final gstinCtrl = TextEditingController(text: store.shop.gstin);
    final phoneCtrl = TextEditingController(text: store.shop.phone);
    final addrCtrl = TextEditingController(text: store.shop.address);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Shop Profile & GSTIN'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Shop Name')),
              TextField(
                  controller: gstinCtrl,
                  decoration: const InputDecoration(labelText: 'GSTIN Number')),
              TextField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone')),
              TextField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(labelText: 'Address')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              store.updateShopProfile(ShopProfile(
                name: nameCtrl.text.trim(),
                gstin: gstinCtrl.text.trim().toUpperCase(),
                phone: phoneCtrl.text.trim(),
                address: addrCtrl.text.trim(),
                ownerPin: store.shop.ownerPin,
              ));
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalSales =
        store.savedQuotes.fold<double>(0, (s, q) => s + q.grandTotal);
    final totalBoxes =
        store.savedQuotes.fold<int>(0, (s, q) => s + q.totalBoxes);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: const Color(0xFF0F172A),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('OWNER LIVE CLOUD MONITOR',
                    style: TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _kpi('Total Billed', formatINR(totalSales), Colors.greenAccent),
                    _kpi('Quotes', '${store.savedQuotes.length}', Colors.amber),
                    _kpi('Boxes', '$totalBoxes', Colors.lightBlueAccent),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (store.isOwner) ...[
          const SizedBox(height: 12),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: const Icon(Icons.cloud_done, color: Colors.blue),
              title: const Text('Google Drive Cloud (15 GB Free)',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(store.cloudApiUrl.isEmpty
                  ? 'Tap Setup to connect Google Drive (No Card)'
                  : store.cloudApiUrl),
              trailing: FilledButton.tonal(
                onPressed: () => _openCloudSetupDialog(context),
                child: const Text('Setup'),
              ),
            ),
          ),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: ListTile(
              leading: const Icon(Icons.store, color: Colors.amber),
              title: const Text('Shop Profile & GSTIN',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${store.shop.name}\nGSTIN: ${store.shop.gstin}'),
              isThreeLine: true,
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _openShopProfileDialog(context),
              ),
            ),
          ),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Staff Logins & PINs',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                      TextButton.icon(
                        onPressed: () => _openAddStaffDialog(context),
                        icon: const Icon(Icons.person_add, size: 18),
                        label: const Text('Add Staff'),
                      ),
                    ],
                  ),
                  ...store.staffMembers.map((s) => ListTile(
                        dense: true,
                        title: Text(s.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('PIN: ${s.pin}'),
                        trailing: store.staffMembers.length > 1
                            ? IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    color: Colors.red),
                                onPressed: () => store.removeStaff(s.id),
                              )
                            : null,
                      )),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text('Live Staff Activity Log',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
        if (store.activityLogs.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('No activity recorded yet.'),
            ),
          )
        else
          ...store.activityLogs.map((log) => Card(
                child: ListTile(
                  dense: true,
                  title: Text('${log.actorName} • ${log.actionType}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12)),
                  subtitle: Text(log.summary),
                  trailing: Text(log.timeFormatted,
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                ),
              )),
      ],
    );
  }

  Widget _kpi(String label, String val, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(val,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w900, fontSize: 17)),
      ],
    );
  }
}
