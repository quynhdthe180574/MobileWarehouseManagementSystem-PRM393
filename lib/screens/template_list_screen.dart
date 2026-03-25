// import 'package:flutter/material.dart';
// import '../models/template_model.dart';
// import '../services/template_service.dart';
// import 'template_create_screen.dart';
// import 'goods_receipt_screen.dart';
// import 'goods_issue_screen.dart';
// import '../models/template_model.dart';
// class TemplateListScreen extends StatefulWidget {
//   const TemplateListScreen({super.key});

//   @override
//   State<TemplateListScreen> createState() => _TemplateListScreenState();
// }

// class _TemplateListScreenState extends State<TemplateListScreen> {
//   final TemplateService _templateService = TemplateService();
//   List<TemplateModel> _templates = [];
//   bool _isLoading = true;

//   @override
//   void initState() {
//     super.initState();
//     _loadTemplates();
//   }

//   Future<void> _loadTemplates() async {
//     setState(() => _isLoading = true);
//     try {
//       final templates = await _templateService.getTemplates();
//       setState(() {
//         _templates = templates;
//         _isLoading = false;
//       });
//     } catch (e) {
//       setState(() => _isLoading = false);
//       if (mounted) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Error loading templates: $e')),
//         );
//       }
//     }
//   }

//   Future<void> _deleteTemplate(TemplateModel template) async {
//     final confirmed = await _showConfirmDialog(
//       'Delete Template',
//       'Are you sure you want to delete "${template.name}"?',
//     );
    
//     if (confirmed) {
//       try {
//         await _templateService.deleteTemplate(template.id);
//         await _loadTemplates();
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Template deleted successfully')),
//           );
//         }
//       } catch (e) {
//         if (mounted) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text('Error deleting template: $e')),
//           );
//         }
//       }
//     }
//   }

//   Future<void> _useTemplate(TemplateModel template) async {
//     final wasUsedRecently = await _templateService.wasUsedRecently(template.id);
    
//     if (wasUsedRecently) {
//       final shouldContinue = await _showConfirmDialog(
//         'Template Used Recently',
//         'This template was used recently. Continue?',
//       );
//       if (!shouldContinue) return;
//     }

//     await _templateService.updateLastUsed(template.id);

//     Widget targetScreen;
//     if (template.movementType == '101') {
//       targetScreen = GoodsReceiptScreen(template: template);
//     } else {
//       targetScreen = GoodsIssueScreen(template: template);
//     }

//     if (mounted) {
//       Navigator.push(
//         context,
//         MaterialPageRoute(builder: (_) => targetScreen),
//       );
//     }
//   }

//   Future<bool> _showConfirmDialog(String title, String message) async {
//     final result = await showDialog<bool>(
//       context: context,
//       builder: (context) => AlertDialog(
//         title: Text(title),
//         content: Text(message),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context, false),
//             child: const Text('Cancel'),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(context, true),
//             child: const Text('Continue'),
//           ),
//         ],
//       ),
//     );
//     return result ?? false;
//   }

//   String _getMovementTypeDescription(String movementType) {
//     switch (movementType) {
//       case '101':
//         return 'Goods Receipt';
//       case '201':
//         return 'Goods Issue';
//       case '311':
//         return 'Stock Transfer';
//       default:
//         return 'Unknown';
//     }
//   }

//   String _formatLastUsed(DateTime? lastUsed) {
//     if (lastUsed == null) return 'Never used';
    
//     final now = DateTime.now();
//     final difference = now.difference(lastUsed);
    
//     if (difference.inDays == 0) {
//       return 'Today ${lastUsed.hour.toString().padLeft(2, '0')}:${lastUsed.minute.toString().padLeft(2, '0')}';
//     } else if (difference.inDays == 1) {
//       return 'Yesterday';
//     } else if (difference.inDays < 7) {
//       return '${difference.inDays} days ago';
//     } else {
//       return '${lastUsed.day}/${lastUsed.month}/${lastUsed.year}';
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Templates'),
//         actions: [
//           IconButton(
//             icon: const Icon(Icons.refresh),
//             onPressed: _loadTemplates,
//           ),
//         ],
//       ),
//       body: _isLoading
//           ? const Center(child: CircularProgressIndicator())
//           : _templates.isEmpty
//               ? _buildEmptyState()
//               : _buildTemplateList(),
//       floatingActionButton: FloatingActionButton(
//         onPressed: () async {
//           final result = await Navigator.push(
//             context,
//             MaterialPageRoute(builder: (_) => const TemplateCreateScreen()),
//           );
//           if (result == true) {
//             _loadTemplates();
//           }
//         },
//         child: const Icon(Icons.add),
//       ),
//     );
//   }

//   Widget _buildEmptyState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(
//             Icons.description_outlined,
//             size: 64,
//             color: Colors.grey[400],
//           ),
//           const SizedBox(height: 16),
//           Text(
//             'No templates yet',
//             style: TextStyle(
//               fontSize: 18,
//               color: Colors.grey[600],
//             ),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             'Create your first template to get started',
//             style: TextStyle(
//               fontSize: 14,
//               color: Colors.grey[500],
//             ),
//           ),
//           const SizedBox(height: 24),
//           ElevatedButton.icon(
//             onPressed: () async {
//               final result = await Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (_) => const TemplateCreateScreen()),
//               );
//               if (result == true) {
//                 _loadTemplates();
//               }
//             },
//             icon: const Icon(Icons.add),
//             label: const Text('Create Template'),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTemplateList() {
//     return ListView.builder(
//       padding: const EdgeInsets.all(16),
//       itemCount: _templates.length,
//       itemBuilder: (context, index) {
//         final template = _templates[index];
//         return Card(
//           margin: const EdgeInsets.only(bottom: 12),
//           elevation: 2,
//           child: ListTile(
//             contentPadding: const EdgeInsets.all(16),
//             leading: CircleAvatar(
//               backgroundColor: _getMovementTypeColor(template.movementType),
//               child: Text(
//                 template.movementType,
//                 style: const TextStyle(
//                   color: Colors.white,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//             title: Text(
//               template.name,
//               style: const TextStyle(fontWeight: FontWeight.bold),
//             ),
//             subtitle: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const SizedBox(height: 4),
//                 Text(_getMovementTypeDescription(template.movementType)),
//                 const SizedBox(height: 2),
//                 Text(
//                   '${template.items.length} items',
//                   style: TextStyle(color: Colors.grey[600]),
//                 ),
//                 const SizedBox(height: 2),
//                 Text(
//                   'Last used: ${_formatLastUsed(template.lastUsed)}',
//                   style: TextStyle(
//                     color: Colors.grey[600],
//                     fontSize: 12,
//                   ),
//                 ),
//               ],
//             ),
//             trailing: PopupMenuButton<String>(
//               onSelected: (value) {
//                 if (value == 'use') {
//                   _useTemplate(template);
//                 } else if (value == 'delete') {
//                   _deleteTemplate(template);
//                 }
//               },
//               itemBuilder: (context) => [
//                 const PopupMenuItem(
//                   value: 'use',
//                   child: Row(
//                     children: [
//                       Icon(Icons.play_arrow),
//                       SizedBox(width: 8),
//                       Text('Use Template'),
//                     ],
//                   ),
//                 ),
//                 const PopupMenuItem(
//                   value: 'delete',
//                   child: Row(
//                     children: [
//                       Icon(Icons.delete, color: Colors.red),
//                       SizedBox(width: 8),
//                       Text('Delete', style: TextStyle(color: Colors.red)),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//             onTap: () => _useTemplate(template),
//           ),
//         );
//       },
//     );
//   }

//   Color _getMovementTypeColor(String movementType) {
//     switch (movementType) {
//       case '101':
//         return Colors.orange;
//       case '201':
//         return Colors.red;
//       case '311':
//         return Colors.blue;
//       default:
//         return Colors.grey;
//     }
//   }
// }
