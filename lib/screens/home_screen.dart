import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Widget _liveDot() => Container(width:6,height:6,margin:const EdgeInsets.only(left:6),
    decoration:BoxDecoration(color:Colors.greenAccent,shape:BoxShape.circle,
    boxShadow:[BoxShadow(color:Colors.greenAccent.withValues(alpha:0.5),blurRadius:4)]));

  Widget _btChip(bool bt, AppState s) {
    final c = bt ? AppColors.farmGreen : Colors.grey;
    return Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
      decoration:BoxDecoration(color:c.withValues(alpha:0.15),borderRadius:BorderRadius.circular(12),
        border:Border.all(color:c.withValues(alpha:0.3))),
      child:Row(mainAxisSize:MainAxisSize.min,children:[
        Icon(bt?Icons.bluetooth_connected:Icons.bluetooth_disabled,size:14,color:c),
        const SizedBox(width:4),
        Text(bt?s.getString('live_from_device'):s.getString('demo_values'),
          style:TextStyle(fontSize:10,fontWeight:FontWeight.w600,color:c)),
    ]));
  }

  Widget _sc(BuildContext x,IconData ic,String t,String v,String st,Color sc,Color ib,Color? icl,bool lv,bool hc) {
    return Container(margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:hc?Colors.grey[900]:Colors.white,borderRadius:BorderRadius.circular(20),
        border:Border.all(color:hc?Colors.grey[700]!:AppColors.creamDark),
        boxShadow:[BoxShadow(color:AppColors.earthBrown.withValues(alpha:hc?0:0.08),blurRadius:12,offset:const Offset(0,4))]),
      child:Row(children:[
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Icon(ic,size:20,color:hc?Colors.white70:AppColors.earthBrownLight),const SizedBox(width:8),
            Text(t,style:TextStyle(fontWeight:FontWeight.w600,fontSize:16,color:hc?Colors.white:AppColors.soil)),
            if(lv) _liveDot()]),
          const SizedBox(height:12),
          Text(v,style:TextStyle(fontSize:28,fontWeight:FontWeight.bold,color:hc?Colors.white:AppColors.soil)),
          const SizedBox(height:4),
          Text(st,style:TextStyle(color:sc,fontWeight:FontWeight.bold)),
        ])),
        Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:ib,shape:BoxShape.circle),
          child:Icon(ic,size:32,color:icl??(hc?const Color(0xFF00FF00):AppColors.farmGreen))),
    ]));
  }

  Widget _npkItem(String l,String v,Color c,bool hc) => Column(children:[
    Text(l,style:TextStyle(color:hc?Colors.white70:AppColors.soil.withValues(alpha:0.8),fontSize:12)),
    const SizedBox(height:4),
    Text(v,style:TextStyle(color:c,fontSize:20,fontWeight:FontWeight.bold))]);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation:AppState.instance,builder:(context,_){
      final s=AppState.instance; final hc=s.isHighContrast; final bt=s.isBluetoothConnected;
      final name=s.currentUserName;
      final wt=(name!=null&&name.isNotEmpty)
        ?'${s.getString("welcome_back")}, $name!':s.getString('welcome_back');
      return ListView(padding:const EdgeInsets.all(16),children:[
        Text(wt,style:Theme.of(context).textTheme.headlineSmall?.copyWith(
          color:hc?const Color(0xFF00FF00):AppColors.farmGreenDark,fontWeight:FontWeight.bold)),
        const SizedBox(height:4),
        Row(children:[Expanded(child:Text(s.getString('farm_overview'),
          style:Theme.of(context).textTheme.bodyMedium?.copyWith(
            color:hc?Colors.white70:AppColors.soil.withValues(alpha:0.8)))),_btChip(bt,s)]),
        const SizedBox(height:20),
        // Hero image
        ClipRRect(borderRadius:BorderRadius.circular(20),
          child:Stack(alignment:Alignment.bottomLeft,children:[
            Container(height:180,width:double.infinity,
              decoration:BoxDecoration(color:AppColors.farmGreen.withValues(alpha:0.3)),
              child:Image.network('https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=800&q=80',
                fit:BoxFit.cover,errorBuilder:(_,__,___)=>Center(
                  child:Icon(Icons.agriculture,size:72,color:AppColors.farmGreen.withValues(alpha:0.7))))),
            Container(width:double.infinity,padding:const EdgeInsets.all(16),
              decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,
                end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.black54])),
              child:Row(children:[
                const Icon(Icons.photo_camera_rounded,color:Colors.white70,size:22),
                const SizedBox(width:8),
                Text(s.getString('my_farm_view'),style:const TextStyle(
                  color:Colors.white,fontWeight:FontWeight.bold,fontSize:16)),
              ])),
          ])),
        const SizedBox(height:20),
        // Soil Moisture
        _sc(context,Icons.water_drop_outlined,s.getString('soil_moisture'),
          '${s.moisture}%',s.getMoistureStatus(),
          hc?const Color(0xFF00FF00):AppColors.farmGreen,
          hc?AppColors.farmGreen.withValues(alpha:0.3):AppColors.skyLight,null,bt,hc),
        // Soil Temp
        _sc(context,Icons.thermostat_outlined,s.getString('soil_temp'),
          '${s.soilTemp.toStringAsFixed(1)}\u00B0C',s.getTempStatus(),
          hc?const Color(0xFF00FF00):AppColors.wheatGold,
          hc?AppColors.wheatGold.withValues(alpha:0.3):AppColors.wheatLight.withValues(alpha:0.5),AppColors.wheatGold,bt,hc),
        // Humidity (NEW)
        _sc(context,Icons.cloud_outlined,s.getString('humidity'),
          '${s.humidity.toStringAsFixed(1)}%',s.getHumidityStatus(),
          hc?const Color(0xFF00FF00):Colors.blue,
          hc?Colors.blue.withValues(alpha:0.3):Colors.blue.withValues(alpha:0.1),Colors.blue,bt,hc),
        // NPK
        _buildNpk(context),
      ]);
    });
  }

  Widget _buildNpk(BuildContext context) {
    final s=AppState.instance; final hc=s.isHighContrast; final bt=s.isBluetoothConnected;
    return Container(margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:hc?Colors.grey[900]:Colors.white,borderRadius:BorderRadius.circular(20),
        border:Border.all(color:hc?Colors.grey[700]!:AppColors.creamDark),
        boxShadow:[BoxShadow(color:AppColors.earthBrown.withValues(alpha:hc?0:0.08),blurRadius:12,offset:const Offset(0,4))]),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          Icon(Icons.layers_rounded,size:20,color:hc?Colors.white70:AppColors.earthBrownLight),
          const SizedBox(width:8),
          Text(s.getString('soil_npk'),style:TextStyle(fontWeight:FontWeight.w600,fontSize:16,color:hc?Colors.white:AppColors.soil)),
          if(bt) _liveDot()]),
        const SizedBox(height:16),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          _npkItem(s.getString('nitrogen'),'${s.nitrogen}',hc?const Color(0xFF00FF00):AppColors.farmGreen,hc),
          _npkItem(s.getString('phosphorus'),'${s.phosphorus}',hc?const Color(0xFF00FF00):AppColors.earthBrownLight,hc),
          _npkItem(s.getString('potassium'),'${s.potassium}',hc?const Color(0xFF00FF00):AppColors.wheatGold,hc),
        ]),
        const SizedBox(height:14),const Divider(),
        Center(child:Text('Status: ${s.getNpkStatus()}',style:TextStyle(color:AppColors.wheatGold,fontWeight:FontWeight.bold))),
      ]));
  }
}
