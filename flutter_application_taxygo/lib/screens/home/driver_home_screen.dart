import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../driver/driver_profile_screen.dart';
import '../../config/api_config.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  bool _isAvailable = false;
  bool _isLoading = false;
  bool _statusLoading = true; // chargement initial du statut

  int? _driverId;
  Timer? _pollingTimer;
  int _unreadCount = 0;
  List rides = [];
  bool _ridesLoading = true;

  // ✅ NOUVEAU : filtre sélectionné pour l'historique
  // valeurs possibles : "all", "pending", "accepted", "cancelled"
  String _selectedFilter = "all";

  // ✅ NOUVEAU : demandes de courses en attente (type ride_request, non lues)
  // affichées directement dans l'onglet "En attente" avec Accepter/Refuser
  List _pendingRequests = [];
  bool _pendingLoading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt("user_id");
    setState(() => _driverId = userId);

    await _fetchDriverStatus(); // 🔄 récupère le vrai statut en ligne/hors ligne
    await _fetchDriverRides();
    await _fetchPendingRequests();
    _fetchUnreadCount();

    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchUnreadCount();
      _fetchDriverRides();
      _fetchPendingRequests();
    });
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("token");
  }

  // =====================================
  // 🔄 RÉCUPÉRER LE VRAI STATUT DEPUIS LE SERVEUR
  // =====================================
  Future<void> _fetchDriverStatus() async {
    final token = await _getToken();
    if (token == null) {
      if (mounted) setState(() => _statusLoading = false);
      return;
    }

    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/api/driver/status"),
        headers: {"Authorization": "Bearer $token"},
      );

      debugPrint("🔍 fetchDriverStatus status=${response.statusCode}");
      debugPrint("🔍 fetchDriverStatus body=${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final driverData = data is Map && data.containsKey("data")
            ? data["data"]
            : data;

        debugPrint("🔍 driverData=$driverData");

        if (mounted) {
          setState(() {
            _isAvailable = driverData["is_available"] ?? false;
          });
        }
      } else {
        debugPrint(
          "⚠️ fetchDriverStatus: endpoint a renvoyé ${response.statusCode}, vérifie l'URL",
        );
      }
    } catch (e) {
      debugPrint("❌ Erreur fetchDriverStatus : $e");
    } finally {
      if (mounted) setState(() => _statusLoading = false);
    }
  }

  // =====================================
  // COMPTEUR DE NOTIFICATIONS NON LUES
  // =====================================
  Future<void> _fetchUnreadCount() async {
    if (_driverId == null) return;

    final token = await _getToken();
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse(
          "${ApiConfig.baseUrl}/notifications/unread-count?user_id=$_driverId",
        ),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            _unreadCount = data["count"] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // =====================================
  // LISTE DES NOTIFICATIONS (BOTTOM SHEET AUTO-REFRESH)
  // =====================================
  Future<void> _openNotifications() async {
    if (_driverId == null) return;
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return _NotificationsSheet(
          driverId: _driverId!,
          getToken: _getToken,
          onAccept: _acceptRide,
          onRefuse: _refuseRide,
          onMarkAsRead: _markAsRead,
        );
      },
    ).whenComplete(() {
      _fetchUnreadCount(); // rafraîchit le badge après fermeture
    });
  }

  Future<void> _markAsRead(int notifId) async {
    final token = await _getToken();
    if (token == null) return;

    try {
      final response = await http.patch(
        Uri.parse("${ApiConfig.baseUrl}/notifications/$notifId/read"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        await _fetchUnreadCount();

        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint("Erreur markAsRead : $e");
    }
  }

  Future<void> _acceptRide(int rideId, int notifId) async {
    final token = await _getToken();
    if (token == null || _driverId == null) return;

    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/rides/$rideId/accept"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"driver_id": _driverId}),
      );

      await _markAsRead(notifId);
      // ✅ on rafraîchit tout de suite les courses pour mettre à jour
      // le compteur "Courses", le "Gain du jour" et la liste des demandes en attente
      await _fetchDriverRides();
      await _fetchPendingRequests();

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Course acceptée avec succès 🚕"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final data = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data["error"] ?? "Cette course a déjà été prise"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Erreur de connexion au serveur"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _refuseRide(int rideId, int notifId) async {
    final token = await _getToken();
    if (token == null || _driverId == null) return;

    try {
      await http.post(
        Uri.parse("${ApiConfig.baseUrl}/rides/$rideId/refuse"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"driver_id": _driverId}),
      );
      await _markAsRead(notifId);
      await _fetchDriverRides();
      await _fetchPendingRequests();
    } catch (e) {
      debugPrint("Erreur refus course : $e");
    }
  }

  Future<void> _fetchDriverRides() async {
    if (_driverId == null) return;

    final token = await _getToken();
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/rides/driver/$_driverId"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // 🔍 DEBUG temporaire : affiche tous les statuts reçus du backend
        // pour vérifier leur orthographe exacte (majuscules, accents, etc.)
        if (data is List) {
          for (final r in data) {
            debugPrint("🔍 ride id=${r["id"]} status=\"${r["status"]}\"");
          }
        }

        setState(() {
          rides = data;
          _ridesLoading = false;
        });
      } else {
        setState(() {
          _ridesLoading = false;
        });
      }
    } catch (e) {
      debugPrint(e.toString());

      setState(() {
        _ridesLoading = false;
      });
    }
  }

  // =====================================
  // ✅ NOUVEAU : DEMANDES DE COURSES EN ATTENTE
  // (notifications type ride_request non encore traitées)
  // =====================================
  Future<void> _fetchPendingRequests() async {
    if (_driverId == null) return;

    final token = await _getToken();
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/notifications?user_id=$_driverId"),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data is List ? data : (data["data"] ?? []);

        // On ne garde que les demandes de course actives : type ride_request
        // et pas encore marquées comme lues (donc pas encore acceptées/refusées)
        final filtered = list.where((n) {
          final isRideRequest = n["type"] == "ride_request";
          final isUnread = !(n["is_read"] ?? false);
          return isRideRequest && isUnread;
        }).toList();

        if (mounted) {
          setState(() {
            _pendingRequests = filtered;
            _pendingLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _pendingLoading = false);
      }
    } catch (e) {
      debugPrint("Erreur fetchPendingRequests : $e");
      if (mounted) setState(() => _pendingLoading = false);
    }
  }

  // =====================================
  // TOGGLE DISPONIBILITÉ
  // =====================================
  Future<void> _toggleAvailability(bool value) async {
    setState(() => _isLoading = true);

    final token = await _getToken();
    if (token == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/api/driver/availability"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"is_available": value}),
      );

      if (response.statusCode == 200) {
        setState(() => _isAvailable = value);
      } else {
        final data = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data["error"] ?? "Erreur lors de la mise à jour"),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Erreur de connexion au serveur"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!context.mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Déconnexion"),
        content: const Text("Voulez-vous vraiment vous déconnecter ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Déconnexion"),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      _logout(context);
    }
  }

  // =====================================
  // ✅ NOUVEAU : HELPERS DE CALCUL DES STATS
  // =====================================

  /// Normalise le statut d'une course en minuscule pour comparaison sûre.
  String _statusOf(dynamic ride) {
    return (ride["status"] ?? "").toString().toLowerCase();
  }

  /// Vérifie si un statut correspond à "accepté".
  /// Adapte cette liste si ton backend utilise d'autres libellés
  /// (ex: "in_progress", "completed", "confirmed"...).
  bool _isAccepted(dynamic ride) {
    final s = _statusOf(ride);
    return s == "accepted" ||
        s == "completed" ||
        s == "confirmed" ||
        s == "in_progress";
  }

  bool _isPending(dynamic ride) {
    final s = _statusOf(ride);
    return s == "pending" || s == "en_attente" || s == "waiting";
  }

  bool _isCancelled(dynamic ride) {
    final s = _statusOf(ride);
    return s == "cancelled" ||
        s == "canceled" ||
        s == "refused" ||
        s == "annulee" ||
        s == "annulée";
  }

  /// Nombre total de courses acceptées.
  int get _acceptedCount => rides.where(_isAccepted).length;

  /// Somme des prix de toutes les courses acceptées (gain du jour).
  /// ⚠️ Si ton backend renvoie une date (ex: "created_at"), on peut
  /// filtrer uniquement les courses du jour. Pour l'instant on additionne
  /// toutes les courses acceptées retournées par l'API.
  double get _todayEarnings {
    double total = 0;
    for (final ride in rides) {
      if (_isAccepted(ride)) {
        final priceRaw = ride["price"];
        final price = priceRaw is num
            ? priceRaw.toDouble()
            : double.tryParse(priceRaw?.toString() ?? "") ?? 0;
        total += price;
      }
    }
    return total;
  }

  /// Liste filtrée selon le filtre sélectionné par l'utilisateur.
  List get _filteredRides {
    switch (_selectedFilter) {
      case "accepted":
        return rides.where(_isAccepted).toList();
      case "pending":
        return rides.where(_isPending).toList();
      case "cancelled":
        return rides.where(_isCancelled).toList();
      default:
        return rides;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          "Accueil",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
        ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_rounded,
                  color: Colors.black87,
                ),
                tooltip: "Notifications",
                onPressed: _openNotifications,
              ),
              if (_unreadCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      "$_unreadCount",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.person_rounded, color: Colors.black87),
            tooltip: "Mon profil",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DriverProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.black87),
            tooltip: "Déconnexion",
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Carte de bienvenue
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.green, Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.drive_eta_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Bienvenue 👋",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Prêt à prendre des courses ?",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Toggle en ligne / hors ligne
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isAvailable
                          ? Icons.wifi_tethering_rounded
                          : Icons.wifi_tethering_off_rounded,
                      color: Colors.green,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isAvailable ? "En ligne" : "Hors ligne",
                        style: const TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    (_isLoading || _statusLoading)
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.green,
                            ),
                          )
                        : Switch(
                            value: _isAvailable,
                            onChanged: _toggleAvailability,
                            activeColor: Colors.green,
                          ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ✅ Stats maintenant CALCULÉES dynamiquement
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      icon: Icons.attach_money_rounded,
                      label: "Gains du jour",
                      value: "${_todayEarnings.toStringAsFixed(2)} DT",
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      icon: Icons.local_taxi_rounded,
                      label: "Courses acceptées",
                      value: "$_acceptedCount",
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              Text(
                "Historique des courses",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade800,
                ),
              ),

              const SizedBox(height: 14),

              // ✅ NOUVEAU : filtres (Toutes / En attente / Acceptées / Annulées)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip("all", "Toutes"),
                    const SizedBox(width: 8),
                    _filterChip("pending", "En attente"),
                    const SizedBox(width: 8),
                    _filterChip("accepted", "Acceptées"),
                    const SizedBox(width: 8),
                    _filterChip("cancelled", "Annulées"),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ✅ NOUVEAU : si le filtre "En attente" est sélectionné, on
              // affiche les demandes de courses actives (comme dans les
              // notifications) avec les boutons Accepter/Refuser, au lieu
              // de l'historique classique.
              if (_selectedFilter == "pending")
                _buildPendingRequestsSection()
              else if (_ridesLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_filteredRides.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.history, size: 40, color: Colors.grey),
                      SizedBox(height: 12),
                      Text("Aucune course"),
                    ],
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _filteredRides.length,
                  itemBuilder: (context, index) {
                    final ride = _filteredRides[index];

                    final photo = ride["client_photo"] ?? "";

                    final imageUrl = photo.toString().isNotEmpty
                        ? "${ApiConfig.baseUrl}$photo"
                        : "";

                    final statusColor = _isAccepted(ride)
                        ? Colors.green
                        : _isCancelled(ride)
                        ? Colors.red
                        : Colors.orange;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 15),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: imageUrl.isNotEmpty
                                  ? NetworkImage(imageUrl)
                                  : null,
                              child: imageUrl.isEmpty
                                  ? const Icon(Icons.person, size: 30)
                                  : null,
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ride["client_name"] ?? "",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    ride["client_phone"] ?? "",
                                    style: TextStyle(
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        color: Colors.green,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        child: Text(ride["pickup"] ?? ""),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.flag,
                                        color: Colors.red,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 5),
                                      Expanded(
                                        child: Text(ride["destination"] ?? ""),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "${ride["price"]} DT",
                                    style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      ride["status"].toString(),
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  // ✅ NOUVEAU : widget de chip de filtre
  Widget _filterChip(String value, String label) {
    final bool selected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: Colors.green,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: selected ? Colors.green : Colors.grey.shade300),
      ),
    );
  }

  // =====================================
  // ✅ NOUVEAU : SECTION "EN ATTENTE"
  // Affiche les demandes de courses actives directement dans l'historique
  // avec les boutons Accepter / Refuser, comme dans la bottom sheet notifs.
  // =====================================
  Widget _buildPendingRequestsSection() {
    if (_pendingLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_pendingRequests.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Column(
          children: [
            Icon(Icons.hourglass_empty_rounded, size: 40, color: Colors.grey),
            SizedBox(height: 12),
            Text("Aucune demande en attente"),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _pendingRequests.length,
      itemBuilder: (context, index) {
        final notif = _pendingRequests[index];
        final int? rideId = notif["ride_id"];
        final int notifId = notif["id"];

        return Container(
          margin: const EdgeInsets.only(bottom: 15),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.orange.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.local_taxi_rounded,
                    color: Colors.orange,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      notif["title"] ?? "Nouvelle demande de course",
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                notif["message"] ?? "",
                style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
              ),
              if (rideId != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _refuseRide(rideId, notifId),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                        child: const Text("Refuser"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _acceptRide(rideId, notifId),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        child: const Text(
                          "Accepter",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

// =====================================
// WIDGET SÉPARÉ : BOTTOM SHEET NOTIFICATIONS
// AVEC AUTO-REFRESH (WEB + MOBILE)
// =====================================
class _NotificationsSheet extends StatefulWidget {
  final int driverId;
  final Future<String?> Function() getToken;
  final Future<void> Function(int rideId, int notifId) onAccept;
  final Future<void> Function(int rideId, int notifId) onRefuse;
  final Future<void> Function(int notifId) onMarkAsRead;

  const _NotificationsSheet({
    required this.driverId,
    required this.getToken,
    required this.onAccept,
    required this.onRefuse,
    required this.onMarkAsRead,
  });

  @override
  State<_NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<_NotificationsSheet> {
  List notifications = [];
  bool loading = true;
  bool loadError = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
    _refreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _fetchNotifications(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchNotifications({bool silent = false}) async {
    final token = await widget.getToken();
    if (token == null) return;

    if (!silent && mounted) {
      setState(() => loading = true);
    }

    try {
      final response = await http.get(
        Uri.parse(
          "${ApiConfig.baseUrl}/notifications?user_id=${widget.driverId}",
        ),
        headers: {"Authorization": "Bearer $token"},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data is List ? data : (data["data"] ?? []);
        if (mounted) {
          setState(() {
            notifications = list;
            loadError = false;
          });
        }
      } else {
        if (mounted) setState(() => loadError = true);
      }
    } catch (e) {
      if (mounted) setState(() => loadError = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.3,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Notifications",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: loading && notifications.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : loadError && notifications.isEmpty
                  ? const Center(child: Text("Erreur de chargement"))
                  : notifications.isEmpty
                  ? Center(
                      child: Text(
                        "Aucune notification",
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notif = notifications[index];
                        return _buildTile(notif);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTile(dynamic notif) {
    final bool isRead = notif["is_read"] ?? false;
    final bool isRideRequest = notif["type"] == "ride_request";
    final bool isRideTaken = notif["type"] == "ride_taken";
    final bool isRideCancelled =
        notif["type"] == "ride_cancelled" || notif["title"] == "Course annulée";
    final int? rideId = notif["ride_id"];
    final int notifId = notif["id"];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isRead ? Colors.white : Colors.green.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isRead ? Colors.grey.shade200 : Colors.green.shade100,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isRideRequest
                    ? Icons.local_taxi_rounded
                    : isRideTaken
                    ? Icons.block_rounded
                    : isRideCancelled
                    ? Icons.cancel
                    : Icons.notifications_rounded,
                color: isRideRequest
                    ? Colors.green
                    : isRideTaken
                    ? Colors.orange
                    : isRideCancelled
                    ? Colors.red
                    : Colors.blueGrey,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  notif["title"] ?? "",
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (!isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            notif["message"] ?? "",
            style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
          ),
          if (isRideRequest && rideId != null && !isRead) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await widget.onRefuse(rideId, notifId);
                      await _fetchNotifications(silent: true);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text("Refuser"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await widget.onAccept(rideId, notifId);
                      await _fetchNotifications(silent: true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text(
                      "Accepter",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ] else if (isRideRequest && rideId != null && isRead) ...[
            const SizedBox(height: 8),
            Text(
              "Traitée",
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ] else if (!isRead) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  await widget.onMarkAsRead(notifId);
                  await _fetchNotifications(silent: true);
                },
                child: const Text("Marquer comme lu"),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
