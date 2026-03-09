import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import '../theme/app_theme.dart';

class SensorsScreen extends StatelessWidget {
  const SensorsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation:AppState.instance,builder:(context,_){
      final s=AppState.instance;
      final hc=s.isHighContrast; final bt=s.isBluetoothConnected;
      return ListView(padding:const EdgeInsets.all(16),children:[
        // Live indicator
        Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),
          decoration:BoxDecoration(
            color:hc?Colors.grey[800]:AppColors.farmGreen.withValues(alpha:0.15),
            borderRadius:BorderRadius.circular(14),
            border:Border.all(color:hc?Colors.grey[700]!:AppColors.farmGreen.withValues(alpha:0.3))),
          child:Row(mainAxisSize:MainAxisSize.min,children:[
            Container(width:10,height:10,decoration:BoxDecoration(
              color:bt?(hc?const Color(0xFF00FF00):AppColors.farmGreen):Colors.grey,shape:BoxShape.circle)),
            const SizedBox(width:10),
            Text(bt?s.getString('live_updates'):s.getString('demo_values'),
              style:TextStyle(color:hc?Colors.white70:AppColors.farmGreenDark,fontWeight:FontWeight.w600)),
          ])),
        const SizedBox(height:16),
        // Soil moisture sensor
        _sCard(title:s.getString('soil_moisture'),icon:Icons.water_drop_outlined,
          value:'${s.moisture}%',status:s.getMoistureStatus(),
          statusColor:hc?Colors.greenAccent:AppColors.skyLight,
          statusTextColor:hc?Colors.black:AppColors.farmGreenDark,
          progress:s.moisture/100.0,progressColor:hc?Colors.greenAccent:AppColors.farmGreen,isHighContrast:hc),
        // Temperature sensor
        _sCard(title:s.getString('temperature'),icon:Icons.thermostat_outlined,
          value:'${s.soilTemp.toStringAsFixed(1)}\u00B0C',status:s.getTempStatus(),
          statusColor:hc?Colors.orangeAccent:AppColors.wheatLight.withValues(alpha:0.6),
          statusTextColor:hc?Colors.black:AppColors.wheatGold,
          progress:(s.soilTemp/50.0).clamp(0.0,1.0),progressColor:hc?Colors.orangeAccent:AppColors.wheatGold,isHighContrast:hc),
        // Humidity sensor (NEW)
        _sCard(title:s.getString('humidity'),icon:Icons.cloud_outlined,
          value:'${s.humidity.toStringAsFixed(1)}%',status:s.getHumidityStatus(),
          statusColor:hc?Colors.lightBlueAccent:Colors.blue.withValues(alpha:0.15),
          statusTextColor:hc?Colors.black:Colors.blue,
          progress:s.humidity/100.0,progressColor:hc?Colors.lightBlueAccent:Colors.blue,isHighContrast:hc),
        // NPK detailed
        _npkCard(hc,s),
      ]);
    });
  }

  Widget _sCard({required String title,required IconData icon,required String value,
    required String status,required Color statusColor,required Color statusTextColor,
    required double progress,required Color progressColor,required bool isHighContrast}) {
    final hc=isHighContrast;
    return Container(margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:hc?Colors.grey[900]:Colors.white,borderRadius:BorderRadius.circular(20),
        border:Border.all(color:hc?Colors.grey[700]!:AppColors.creamDark),
        boxShadow:[BoxShadow(color:AppColors.earthBrown.withValues(alpha:hc?0:0.08),blurRadius:12,offset:const Offset(0,4))]),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Row(children:[
            Icon(icon,color:hc?Colors.white:AppColors.farmGreen,size:20),
            const SizedBox(width:8),
            Text(title,style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))]),
          Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),
            decoration:BoxDecoration(color:statusColor,borderRadius:BorderRadius.circular(12)),
            child:Text(status,style:TextStyle(color:statusTextColor,fontSize:12,fontWeight:FontWeight.bold)))]),
        const SizedBox(height:16),
        Text(value,style:const TextStyle(fontSize:32,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        LinearProgressIndicator(value:progress.clamp(0.0,1.0),
          backgroundColor:hc?Colors.grey[700]:AppColors.creamDark,
          color:progressColor,minHeight:8,borderRadius:BorderRadius.circular(4)),
      ]));
  }

  Widget _npkCard(bool hc,AppState s) {
    return Container(margin:const EdgeInsets.only(bottom:16),padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:hc?Colors.grey[900]:Colors.white,borderRadius:BorderRadius.circular(20),
        border:Border.all(color:hc?Colors.grey[700]!:AppColors.creamDark),
        boxShadow:[BoxShadow(color:AppColors.earthBrown.withValues(alpha:hc?0:0.08),blurRadius:12,offset:const Offset(0,4))]),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Row(children:[
            Icon(Icons.layers_rounded,color:hc?Colors.brown[200]:AppColors.earthBrownLight,size:20),
            const SizedBox(width:8),
            Text(s.getString('nutrient_levels'),style:const TextStyle(fontWeight:FontWeight.bold,fontSize:16))]),
          const Text('mg/kg',style:TextStyle(color:Colors.grey,fontSize:12))]),
        const SizedBox(height:16),
        _nRow('${s.getString("nitrogen")} (N)',s.nitrogen,(s.nitrogen/150.0).clamp(0.0,1.0),AppColors.farmGreen,hc),
        const SizedBox(height:12),
        _nRow('${s.getString("phosphorus")} (P)',s.phosphorus,(s.phosphorus/150.0).clamp(0.0,1.0),AppColors.earthBrownLight,hc),
        const SizedBox(height:12),
        _nRow('${s.getString("potassium")} (K)',s.potassium,(s.potassium/150.0).clamp(0.0,1.0),AppColors.wheatGold,hc),
      ]));
  }

  Widget _nRow(String label,int value,double progress,Color color,bool hc) {
    return Column(children:[
      Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        Text(label,style:const TextStyle(fontWeight:FontWeight.w500)),
        Text(value.toString(),style:const TextStyle(fontWeight:FontWeight.bold))]),
      const SizedBox(height:6),
      LinearProgressIndicator(value:progress,
        backgroundColor:hc?Colors.grey[700]:AppColors.creamDark,
        color:color,minHeight:6,borderRadius:BorderRadius.circular(3)),
    ]);
  }
}
