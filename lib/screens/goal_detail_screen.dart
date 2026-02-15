import 'package:flutter/material.dart';
import '../models/goal_model.dart';

class GoalDetailScreen extends StatefulWidget {
  final Goal goal;
  final double totalAllowance;
  final List<Goal> allGoals;
  final Function(double) onUpdateSaved;
  final Function(String, double) onEditGoal; 
  final Function(double) onPermanentSpend;
  final VoidCallback onDelete;

  const GoalDetailScreen({
    super.key,
    required this.goal,
    required this.totalAllowance,
    required this.allGoals,
    required this.onUpdateSaved,
    required this.onEditGoal,
    required this.onPermanentSpend,
    required this.onDelete,
  });

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {

  
  String _getCurrentTimestamp() {
    DateTime now = DateTime.now();
    int hour = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    String amPm = now.hour >= 12 ? "pm" : "am";
    String minute = now.minute.toString().padLeft(2, '0');
    return "${now.day}/${now.month}/${now.year} at $hour:$minute $amPm";
  }
  
  // Logic: Always calculates the live balance based on total allowance - all savings
  double get liveAvailableBalance {
    double totalSaved = widget.allGoals.fold(0, (sum, item) => sum + item.saved);
    return widget.totalAllowance - totalSaved;
  }

  // Helper: This is the "Hard Stop" popup you asked for
  void _showWarning(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Wait!"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Delete Goal?"),
      content: Text(
        "You have saved Rs. ${widget.goal.saved.toInt()} for '${widget.goal.name}'.\n\nWhat would you like to do with this money?"
      ),
      actions: [
        // OPTION 1: DELETE WITHOUT REFUND (Permanent Spend)
        TextButton(
          onPressed: () {
            // Subtract the saved amount from total allowance before deleting
            widget.onPermanentSpend(widget.goal.saved);
            widget.onDelete(); // Remove from the list
            Navigator.pop(context); // Close dialog
            Navigator.pop(context); // Go back to Home
          },
          child: const Text("Discard Money", style: TextStyle(color: Colors.red)),
        ),
        
        // OPTION 2: DELETE WITH REFUND
        ElevatedButton(
          onPressed: () {
            // Simply deleting after refunding logic (already handled by home screen)
            widget.onUpdateSaved(-widget.goal.saved); 
            widget.onDelete(); // Remove from the list
            Navigator.pop(context); // Close dialog
            Navigator.pop(context); // Go back to Home
          },
          child: const Text("Refund to Allowance"),
        ),
        
        // CANCEL
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
        ),
      ],
    ),
  );
}
  void _showAddMoneyDialog() {
    TextEditingController addController = TextEditingController();
    double remainingNeeded = widget.goal.price - widget.goal.saved;
    double currentAvailable = liveAvailableBalance;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Add to ${widget.goal.name}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Available: Rs. ${currentAvailable.toInt()}", 
                 style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: addController,
              decoration: const InputDecoration(hintText: "Enter amount"),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              double amount = double.tryParse(addController.text) ?? 0;
              
              // 1. HARD STOP: Goal Cap Check
              if (amount > remainingNeeded) {
                Navigator.pop(context); // Close input
                _showWarning("You only need Rs. ${remainingNeeded.toInt()} more. You can't save more than the goal price!");
                return;
              }

              // 2. HARD STOP: Balance Check
              if (amount > currentAvailable) {
                Navigator.pop(context); // Close input
                _showWarning("You only have Rs. ${currentAvailable.toInt()} available in your allowance!");
                return;
              }

              if (amount > 0) {
                widget.onUpdateSaved(amount);
                setState(() {
                  widget.goal.history.add("+ Rs. ${amount.toInt()} on ${_getCurrentTimestamp()}");
                });
                Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          )
        ],
      ),
    );
  }

  void _showWithdrawOptions() {
    TextEditingController amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Withdraw Amount"),
        content: TextField(controller: amountController, decoration: const InputDecoration(hintText: "e.g. 200"), keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              double amount = double.tryParse(amountController.text) ?? 0;
              if (amount > widget.goal.saved) {
                _showWarning("You only have Rs. ${widget.goal.saved.toInt()} saved here.");
                return;
              }
              Navigator.pop(context);
              _confirmWithdrawType(amount);
            },
            child: const Text("Next"),
          )
        ],
      ),
    );
  }

  void _confirmWithdrawType(double amount) {
  showDialog(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text("Where should this money go?"),
      children: [
        SimpleDialogOption(
          onPressed: () {
            widget.onUpdateSaved(-amount); // This refunds it
            setState(() => widget.goal.history.add("- Rs. ${amount.toInt()} (Refunded) on ${_getCurrentTimestamp()}"));
            Navigator.pop(context);
          },
          child: const ListTile(
            leading: Icon(Icons.refresh, color: Colors.green),
            title: Text("Add back to allowance"),
          ),
        ),
        SimpleDialogOption(
          onPressed: () {
            // THIS CALLS THE NEW LOGIC WE ADDED TO HOME SCREEN
            widget.onPermanentSpend(amount); 
            setState(() => widget.goal.history.add("- Rs. ${amount.toInt()} (Spent) on ${_getCurrentTimestamp()}"));
            Navigator.pop(context);
          },
          child: const ListTile(
            leading: Icon(Icons.shopping_bag, color: Colors.orange),
            title: Text("Mark as spent permanently"),
          ),
        ),
      ],
    ),
  );
}
  @override
  Widget build(BuildContext context) {
    double progress = (widget.goal.saved / widget.goal.price).clamp(0.0, 1.0);
    bool isCompleted = progress >= 1.0;

    // ONE-TIME CONGRATULATIONS
    if (isCompleted && !widget.goal.hasCelebrated) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("🥳", style: TextStyle(fontSize: 80)),
              const Text("Goal Completed!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => setState(() => widget.goal.hasCelebrated = true),
                child: const Text("OK"), 
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.goal.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: _showDeleteDialog,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(width: 160, height: 160, child: CircularProgressIndicator(value: progress, strokeWidth: 10)),
                  Text("${(progress * 100).toInt()}%", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text("Saved: Rs. ${widget.goal.saved.toInt()} / ${widget.goal.price.toInt()}", style: const TextStyle(fontSize: 18)),
            
            if (isCompleted && !widget.goal.isPurchased)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text("MARK AS PURCHASED"),
                  onPressed: () => setState(() => widget.goal.isPurchased = true),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                ),
              ),
            
            const Divider(height: 40),
            const Align(alignment: Alignment.centerLeft, child: Text("History", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
            ...widget.goal.history.map((h) => ListTile(title: Text(h), dense: true, leading: const Icon(Icons.history, size: 16))),
            
            const SizedBox(height: 20),
            if (!widget.goal.isPurchased && !isCompleted)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(onPressed: _showWithdrawOptions, child: const Text("Withdraw")),
                  ElevatedButton(onPressed: _showAddMoneyDialog, child: const Text("Add Money")),
                ],
              ),
            if (widget.goal.isPurchased)
              const Chip(label: Text("Goal Purchased"), backgroundColor: Colors.grey),
          ],
        ),
      ),
    );
  }
}