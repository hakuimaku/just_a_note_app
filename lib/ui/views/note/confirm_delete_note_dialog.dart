import 'package:flutter/material.dart' hide Theme;
import '../../../core/theme.dart';

class ConfirmDelete {
   static Future<bool?> show(BuildContext context,{required String title})
   {
     return showDialog<bool>(
       context: context,
       barrierDismissible: true,
       builder: (BuildContext dialogContext) {
         return AlertDialog(
           backgroundColor: Theme.backgroundColor,
           shape: RoundedRectangleBorder(
             borderRadius: BorderRadius.circular(Theme.cardRadius),
           ),
           title: const Row(
             children: [
                Icon(Icons.warning, color:Theme.dangerColor),
                SizedBox(width: 8,),
                Text(
                 "Xác nhận xóa",
                 style: TextStyle(
                   fontSize: Theme.fontSize,
                   fontWeight: FontWeight.bold,
                   color: Theme.foregroundColor,
                 ),
               )
             ]
           ),
           content: Text(
             title.trim().isNotEmpty
                 ? 'Bạn có chắc chắn muốn xóa ghi chú "$title" không?'
                 : 'Bạn có chắc chắn muốn xóa ghi chú này không?',
             style: const TextStyle(
               fontSize: Theme.fontSizeSmall,
               color: Theme.secondaryTextColor,
             ),
           ),
           actions: [
             // Nút hủy
             TextButton(
               onPressed: () => Navigator.pop(dialogContext,false),
               child: const Text(
                 'Hủy',
                 style: TextStyle(
                   fontSize: Theme.fontSizeSmall,
                   color: Theme.hintColor,
                 ),
               ),
             ),
             // Nút xóa có đổ bóng
             ElevatedButton(
               style: ElevatedButton.styleFrom(
                 backgroundColor: Theme.dangerColor,
                 foregroundColor: Theme.backgroundColor,
                 shape: RoundedRectangleBorder(
                   borderRadius: BorderRadius.circular(8),
                 ),
               ),
               onPressed: () => Navigator.pop(dialogContext,true),
               child: const Text(
                 'Xóa',
                 style: TextStyle(
                   fontSize: Theme.fontSizeSmall,
                 ),
               ),
             ),
           ]
         );
       }
     );
   }
}