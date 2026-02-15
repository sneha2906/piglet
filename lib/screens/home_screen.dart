import 'package:flutter/material.dart';
import '../models/goal_model.dart';
import 'goal_detail_screen.dart';
import '../ai_service/ai_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}



class _HomeScreenState extends State<HomeScreen> {
  final AIService _aiService = AIService();
  bool _isAiLoading = false;
  double totalSpent = 0;
  double? totalAllowance;
  String? receiveDate;
  List<Goal> goals = [];

  // LIVE LOGIC
  double get totalSavedForGoals => goals.fold(0, (sum, item) => sum + item.saved);
  double get availableBalance => (totalAllowance ?? 0) - totalSavedForGoals-totalSpent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text("Piglet", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFFFF1AD),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          // If no allowance yet, show big "Add Allowance" button
          child: totalAllowance == null 
              ? _buildInitialSetupView() 
              : _buildMainDashboard(),
              
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isAiLoading ? null : _askPiglet,
        backgroundColor: const Color(0xFFFFF1AD),
        child: _isAiLoading 
            ? const SizedBox(
                width: 24, 
                height: 24, 
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.deepPurple)
              ) 
            : const Icon(Icons.auto_awesome, color: Colors.deepPurple),
      ),
    );
  }

  // UI: The very first button a user sees
  Widget _buildInitialSetupView() {
    return Column(
      children: [
        const SizedBox(height: 60),
        _buildLargeButton("Add Allowance", const Color(0xFFFFF1AD), _showInitialSetupPopup),
      ],
    );
  }

  // UI: The main list with Allowance Card, Saved/Available Card, and Goal list
  Widget _buildMainDashboard() {
    return SingleChildScrollView(
      child: Column(
        children: [
          const SizedBox(height: 20),
          // ALLOWANCE CARD (Yellow)
          GestureDetector(
            onTap: _manageAllowanceFlow, // TRIGGER THE NEW LOGIC
            child: _buildInfoCard(
              "Allowance: Rs. ${totalAllowance?.toInt()}",
              const Color(0xFFFFF1AD), 
              true
            ),
          ),
          const SizedBox(height: 10),
          // SAVED/AVAILABLE CARD (Pink)
          _buildInfoCard(
            "Saved: ${totalSavedForGoals.toInt()}\nAvailable: ${availableBalance.toInt()}", 
            const Color(0xFFFFD1D1), 
            false
          ),
          const SizedBox(height: 20),
          ...goals.map((goal) => _buildGoalCard(goal)),
          const SizedBox(height: 15),
          _buildLargeButton("Add a goal", const Color(0xFFFFF1AD), _showAddGoalPopup, compact: true),
        ],
      ),
    );
  }

  void _askPiglet() async {
  if (goals.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Add a goal first so Piglet can help!"))
    );
    return;
  }

  setState(() => _isAiLoading = true);
  String advice = await _aiService.getPigletAdvice(totalAllowance ?? 0, goals);
  setState(() => _isAiLoading = false);

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("✨ Piglet's Advice"),
      content: Text(advice),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
    ),
  );
}

  // --- LOGIC: THE ADD VS RESET FLOW ---

  void _manageAllowanceFlow() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Update Allowance"),
        content: const Text("Would you like to add money to your current total or reset it to a new amount?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showAmountInputPopup(isReset: true);
            },
            child: const Text("Reset Total", style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showAmountInputPopup(isReset: false);
            },
            child: const Text("Add More"),
          ),
        ],
      ),
    );
  }

  void _showAmountInputPopup({required bool isReset}) {
    TextEditingController amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isReset ? "Reset Total Allowance" : "Add to Allowance"),
        content: TextField(
          controller: amountController,
          decoration: const InputDecoration(hintText: "Enter amount"),
          keyboardType: TextInputType.number,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              double val = double.tryParse(amountController.text) ?? 0;
              setState(() {
                if (isReset) {
                  totalAllowance = val;
                } else {
                  totalAllowance = (totalAllowance ?? 0) + val;
                }
              });
              Navigator.pop(context);
            },
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  // --- UI HELPERS (Back to your original style) ---

  Widget _buildGoalCard(Goal goal) {
    double progress = (goal.saved / goal.price).clamp(0.0, 1.0);
    return GestureDetector(
      onTap: () async {
      await Navigator.push(context, MaterialPageRoute(builder: (context) => GoalDetailScreen(
        goal: goal, 
        totalAllowance: totalAllowance ?? 0,
        allGoals: goals,
        onUpdateSaved: (amount) => setState(() => goal.saved += amount),
        onDelete: () => setState(() => goals.remove(goal)),
        // THIS FIXES THE PERMANENT SPEND LOGIC
        onPermanentSpend: (amount) => setState(() {
          goal.saved -= amount;
          totalSpent += amount;// Subtract from total so it doesn't refund
        }),
        onEditGoal: (name, price) => setState(() { 
          goal.name = name; 
          goal.price = price; 
        }),
      )));
      setState(() {}); 
    },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: goal.isPurchased ? Colors.grey[200] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 40, height: 40,
              child: CircularProgressIndicator(value: progress, strokeWidth: 5),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text("${goal.name}\nSaved: ${goal.saved.toInt()} / ${goal.price.toInt()}"),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeButton(String text, Color color, VoidCallback onTap, {bool compact = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: compact ? 12 : 25),
        decoration: BoxDecoration(
          color: color, 
          borderRadius: BorderRadius.circular(15), 
          border: Border.all(color: Colors.black45)
        ),
        child: Column(
          children: [
            Text(text, style: const TextStyle(fontSize: 18)),
            const Icon(Icons.add_circle_outline, size: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String text, Color color, bool showIcon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color, 
        borderRadius: BorderRadius.circular(12), 
        border: Border.all(color: Colors.black26)
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(text, style: const TextStyle(fontSize: 16)),
          if (showIcon) const Icon(Icons.edit_note),
        ],
      ),
    );
  }

  void _showInitialSetupPopup() {
    TextEditingController controller = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text("Set Allowance"),
      content: TextField(controller: controller, keyboardType: TextInputType.number),
      actions: [ElevatedButton(onPressed: () {
        setState(() {
          totalAllowance = double.tryParse(controller.text);
          
        });
        Navigator.pop(context);
      }, child: const Text("Save"))],
    ));
  }

  void _showAddGoalPopup() {
    TextEditingController nameC = TextEditingController();
    TextEditingController priceC = TextEditingController();
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text("New Goal"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameC, decoration: const InputDecoration(hintText: "Goal Name")),
        TextField(controller: priceC, decoration: const InputDecoration(hintText: "Target Price"), keyboardType: TextInputType.number),
      ]),
      actions: [ElevatedButton(onPressed: () {
        setState(() => goals.add(Goal(name: nameC.text, price: double.parse(priceC.text))));
        Navigator.pop(context);
      }, child: const Text("Create"))],
    ));
  }
}