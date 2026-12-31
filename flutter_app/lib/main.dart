import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

const bg = Color(0xFF10151F);
const panel = Color(0xFF202A38);
const panel2 = Color(0xFF293445);
const purple = Color(0xFF7C6CF2);
const teal = Color(0xFF35C9B0);

void main() => runApp(const SpatialSketchApp());

class SpatialSketchApp extends StatelessWidget {
  const SpatialSketchApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SpatialSketch', debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: Brightness.dark, colorScheme: ColorScheme.fromSeed(seedColor: purple, brightness: Brightness.dark), scaffoldBackgroundColor: bg, useMaterial3: true),
    home: const WorkspacePage(),
  );
}

enum ToolMode { freehand, curve, orbit }

class V3 {
  const V3(this.x, this.y, this.z);
  final double x, y, z;
  V3 operator +(V3 b) => V3(x+b.x,y+b.y,z+b.z);
  V3 operator -(V3 b) => V3(x-b.x,y-b.y,z-b.z);
  V3 operator *(double s) => V3(x*s,y*s,z*s);
  double dot(V3 b) => x*b.x+y*b.y+z*b.z;
  V3 cross(V3 b) => V3(y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x);
  double get length => math.sqrt(dot(this));
  V3 get unit => length == 0 ? this : this*(1/length);
  Map<String,double> toJson()=>{'x':x,'y':y,'z':z};
  factory V3.fromJson(Map<String,dynamic> j)=>V3((j['x'] as num).toDouble(),(j['y'] as num).toDouble(),(j['z'] as num).toDouble());
}

class Stroke {
  Stroke(this.points,this.color,this.width);
  final List<V3> points;
  final Color color;
  final double width;
  Map<String,dynamic> toJson()=>{'points':points.map((p)=>p.toJson()).toList(),'color':color.toARGB32(),'width':width};
  factory Stroke.fromJson(Map<String,dynamic> j)=>Stroke((j['points'] as List).map((p)=>V3.fromJson(Map<String,dynamic>.from(p))).toList(),Color((j['color'] as num).toInt()),(j['width'] as num).toDouble());
}

class CameraRig {
  double yaw=.65, pitch=.72, distance=15;
  V3 target=const V3(0,0,0);
  V3 get position=>target+V3(math.sin(yaw)*math.cos(pitch),math.sin(pitch),math.cos(yaw)*math.cos(pitch))*distance;
  ({V3 right,V3 up,V3 forward,V3 position}) basis(){
    final pos=position, forward=(target-pos).unit;
    final right=forward.cross(const V3(0,1,0)).unit;
    return (right:right,up:right.cross(forward).unit,forward:forward,position:pos);
  }
  Offset? project(V3 p,Size s){
    final b=basis(), r=p-b.position, depth=r.dot(b.forward);
    if(depth<=.05)return null;
    final f=s.height*.92;
    return Offset(s.width/2+r.dot(b.right)*f/depth,s.height/2-r.dot(b.up)*f/depth);
  }
  V3? ground(Offset p,Size s){
    final b=basis(), f=s.height*.92;
    final ray=(b.forward+b.right*((p.dx-s.width/2)/f)+b.up*(-(p.dy-s.height/2)/f)).unit;
    if(ray.y.abs()<.0001)return null;
    final t=-b.position.y/ray.y;
    if(t<=0)return null;
    final hit=b.position+ray*t;
    return V3(hit.x,0,hit.z);
  }
  void zoom(double factor){distance=(distance/factor).clamp(2.5,55);}
  void pan(Offset d,double h){
    final b=basis(), scale=distance*1.7/h;
    target=target-b.right*(d.dx*scale)+b.up*(d.dy*scale);
  }
  void orbit(Offset d){yaw-=d.dx*.008;pitch=(pitch-d.dy*.008).clamp(.08,1.48);}
}

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});
  @override State<WorkspacePage> createState()=>_WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  final camera=CameraRig();
  final strokes=<Stroke>[], redoStack=<Stroke>[];
  List<V3> active=[];
  ToolMode tool=ToolMode.freehand;
  Color color=teal;
  double brush=3.5, gestureScale=1;
  Offset lastFocal=Offset.zero;
  bool dirty=false;
  String projectName='Untitled Sketch';
  static const colors=[teal,purple,Color(0xFFFF8066),Color(0xFFF2C94C),Colors.white,Color(0xFF4B91E8),Color(0xFFE66BD1),Color(0xFF9AA8BA)];

  void start(ScaleStartDetails d,Size size){
    lastFocal=d.focalPoint; gestureScale=1;
    if(d.pointerCount==1 && tool!=ToolMode.orbit){
      final p=camera.ground(d.localFocalPoint,size);
      if(p!=null)setState(()=>active=[p]);
    }
  }
  void update(ScaleUpdateDetails d,Size size){
    if(d.pointerCount>=2){
      if(active.length>1)finishStroke();
      final delta=d.focalPoint-lastFocal;
      setState((){
        camera.pan(delta,size.height);
        if(d.scale.isFinite && d.scale>0){camera.zoom(d.scale/gestureScale);gestureScale=d.scale;}
      });
    }else if(tool==ToolMode.orbit){
      setState(()=>camera.orbit(d.focalPoint-lastFocal));
    }else{
      final p=camera.ground(d.localFocalPoint,size);
      if(p!=null)setState((){
        if(active.isEmpty||(active.last-p).length>.045)active.add(p);
      });
    }
    lastFocal=d.focalPoint;
  }
  void end(ScaleEndDetails d){if(active.length>1)finishStroke();setState((){});}
  List<V3> smooth(List<V3> a){
    if(a.length<3)return List.of(a);
    final out=<V3>[a.first];
    for(var i=0;i<a.length-1;i++){
      final p0=a[math.max(0,i-1).toInt()], p1=a[i], p2=a[i+1], p3=a[math.min(a.length-1,i+2).toInt()];
      for(var n=1;n<=5;n++){
        final t=n/5,t2=t*t,t3=t2*t;
        double c(double a0,double a1,double a2,double a3)=>.5*((2*a1)+(-a0+a2)*t+(2*a0-5*a1+4*a2-a3)*t2+(-a0+3*a1-3*a2+a3)*t3);
        out.add(V3(c(p0.x,p1.x,p2.x,p3.x),0,c(p0.z,p1.z,p2.z,p3.z)));
      }
    }
    return out;
  }
  void finishStroke(){
    if(active.length>1){
      strokes.add(Stroke(tool==ToolMode.curve?smooth(active):List.of(active),color,brush));
      redoStack.clear();dirty=true;
    }
    active=[];
  }
  void undo(){if(strokes.isNotEmpty)setState((){redoStack.add(strokes.removeLast());dirty=true;});}
  void redo(){if(redoStack.isNotEmpty)setState((){strokes.add(redoStack.removeLast());dirty=true;});}

  Future<void> save() async {
    try{
      final dir=await getApplicationDocumentsDirectory();
      final folder=Directory('${dir.path}/SpatialSketch');await folder.create(recursive:true);
      final safe=projectName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'),'_');
      final file=File('${folder.path}/$safe.spatial.json');
      final data={'format':'spatial-sketch','version':1,'name':projectName,'camera':{'yaw':camera.yaw,'pitch':camera.pitch,'distance':camera.distance,'target':camera.target.toJson()},'strokes':strokes.map((s)=>s.toJson()).toList()};
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
      setState(()=>dirty=false);
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Saved: ${file.path}')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Save failed: $e')));}
  }
  Future<void> load() async {
    try{
      final dir=await getApplicationDocumentsDirectory(), folder=Directory('${dir.path}/SpatialSketch');
      if(!await folder.exists())return;
      final files=folder.listSync().whereType<File>().where((f)=>f.path.endsWith('.spatial.json')).toList()..sort((a,b)=>b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if(files.isEmpty){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('No saved projects yet')));return;}
      final file=await showModalBottomSheet<File>(context:context,backgroundColor:panel,builder:(context)=>SafeArea(child:ListView(shrinkWrap:true,children:[const ListTile(title:Text('Open project')),...files.map((f)=>ListTile(leading:const Icon(Icons.folder_open),title:Text(f.uri.pathSegments.last),onTap:()=>Navigator.pop(context,f)))])));
      if(file==null)return;
      final j=jsonDecode(await file.readAsString()) as Map<String,dynamic>;
      setState((){
        projectName=j['name'] as String? ?? 'Untitled Sketch';
        strokes..clear()..addAll((j['strokes'] as List).map((s)=>Stroke.fromJson(Map<String,dynamic>.from(s))));
        final c=Map<String,dynamic>.from(j['camera'] as Map);
        camera.yaw=(c['yaw'] as num).toDouble();camera.pitch=(c['pitch'] as num).toDouble();camera.distance=(c['distance'] as num).toDouble();camera.target=V3.fromJson(Map<String,dynamic>.from(c['target']));
        redoStack.clear();active=[];dirty=false;
      });
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Open failed: $e')));}
  }
  Future<void> rename() async {
    final c=TextEditingController(text:projectName);
    final value=await showDialog<String>(context:context,builder:(context)=>AlertDialog(title:const Text('Project name'),content:TextField(controller:c,autofocus:true),actions:[TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(context,c.text.trim()),child:const Text('Save'))]));
    if(value!=null&&value.isNotEmpty)setState(()=>projectName=value);
  }
  Widget toolButton(ToolMode mode,IconData icon,String tip){
    final selected=tool==mode;
    return Tooltip(message:tip,child:IconButton.filledTonal(style:IconButton.styleFrom(backgroundColor:selected?purple:panel2,foregroundColor:Colors.white,minimumSize:const Size(44,44)),onPressed:(){if(active.length>1)finishStroke();setState(()=>tool=mode);},icon:Icon(icon,size:20)));
  }
  Widget toolStrip({bool vertical=false}){
    final items=[toolButton(ToolMode.freehand,Icons.gesture,'Freehand'),toolButton(ToolMode.curve,Icons.show_chart,'Smooth curve'),toolButton(ToolMode.orbit,Icons.threed_rotation,'Orbit camera')];
    return Container(padding:const EdgeInsets.all(7),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),child:vertical?Column(mainAxisSize:MainAxisSize.min,children:items):Row(mainAxisSize:MainAxisSize.min,children:items));
  }
  Widget palette()=>Wrap(spacing:9,runSpacing:9,children:colors.map((c)=>GestureDetector(onTap:()=>setState(()=>color=c),child:Container(width:27,height:27,decoration:BoxDecoration(color:c,shape:BoxShape.circle,border:Border.all(color:c==color?Colors.white:Colors.white24,width:c==color?3:1))))).toList());
  Widget properties()=>Container(width:190,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('BRUSH',style:TextStyle(fontSize:11,letterSpacing:1.4,color:Colors.white60)),const SizedBox(height:10),Text('Size ${brush.toStringAsFixed(1)}'),Slider(value:brush,min:1,max:12,onChanged:(v)=>setState(()=>brush=v)),
    const SizedBox(height:8),const Text('COLOR',style:TextStyle(fontSize:11,letterSpacing:1.4,color:Colors.white60)),const SizedBox(height:10),palette(),
    const SizedBox(height:16),OutlinedButton.icon(onPressed:()=>setState((){camera.yaw=.65;camera.pitch=.72;camera.distance=15;camera.target=const V3(0,0,0);}),icon:const Icon(Icons.center_focus_strong,size:16),label:const Text('Reset camera'))
  ]));
  Widget topBar()=>Container(height:56,padding:const EdgeInsets.symmetric(horizontal:12),decoration:const BoxDecoration(color:panel,border:Border(bottom:BorderSide(color:Colors.white10))),child:Row(children:[
    const Icon(Icons.view_in_ar,color:purple),const SizedBox(width:8),Expanded(child:GestureDetector(onTap:rename,child:Text(projectName,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)))),
    IconButton(tooltip:'Undo',onPressed:undo,icon:const Icon(Icons.undo)),IconButton(tooltip:'Redo',onPressed:redo,icon:const Icon(Icons.redo)),IconButton(tooltip:'Open',onPressed:load,icon:const Icon(Icons.folder_open)),IconButton(tooltip:'Save',onPressed:save,icon:Icon(Icons.save,color:dirty?teal:Colors.white70))
  ]));
  Widget mobileColor()=>PopupMenuButton<Color>(tooltip:'Brush color',color:panel,onSelected:(c)=>setState(()=>color=c),itemBuilder:(context)=>colors.map((c)=>PopupMenuItem(value:c,child:Row(children:[CircleAvatar(radius:10,backgroundColor:c),const SizedBox(width:10),Text('#${c.toARGB32().toRadixString(16).substring(2).toUpperCase()}')]))).toList(),child:Container(width:44,height:44,decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(13),border:Border.all(color:Colors.white24)),child:Icon(Icons.palette_outlined,color:color)));
  Widget mobileBrush()=>IconButton.filledTonal(
    tooltip:'Brush size',
    style:IconButton.styleFrom(backgroundColor:panel,foregroundColor:Colors.white,minimumSize:const Size(44,44)),
    onPressed:()=>showModalBottomSheet<void>(
      context:context,backgroundColor:panel,
      builder:(context)=>StatefulBuilder(builder:(context,update)=>SafeArea(
        child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('Brush size  ${brush.toStringAsFixed(1)}'),
          Slider(value:brush,min:1,max:12,onChanged:(v){setState(()=>brush=v);update((){});}),
          const SizedBox(height:8),
          const Text('Two fingers: pan and zoom  •  Select Orbit to rotate'),
        ])),
      )),
    ),
    icon:const Icon(Icons.line_weight_rounded),
  );
  Widget viewport()=>LayoutBuilder(builder:(context,c){
    final size=Size(c.maxWidth,c.maxHeight);
    return GestureDetector(behavior:HitTestBehavior.opaque,onScaleStart:(d)=>start(d,size),onScaleUpdate:(d)=>update(d,size),onScaleEnd:end,child:CustomPaint(size:Size.infinite,painter:ViewportPainter(camera:camera,strokes:strokes,active:active,color:color,width:brush)));
  });

  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,c){
    final wide=c.maxWidth>=760;
    return Scaffold(body:SafeArea(child:Column(children:[
      topBar(),
      Expanded(child:wide?Row(children:[Padding(padding:const EdgeInsets.all(10),child:toolStrip(vertical:true)),Expanded(child:viewport()),Padding(padding:const EdgeInsets.all(10),child:properties())]):Stack(children:[
        Positioned.fill(child:viewport()),
        Positioned(right:10,top:10,child:mobileColor()),
        Positioned(right:10,top:62,child:mobileBrush()),
        Positioned(left:0,right:0,bottom:10,child:Center(child:toolStrip()))
      ])),
      if(!wide)Container(height:46,padding:const EdgeInsets.symmetric(horizontal:14),color:panel,child:Row(children:[
        Text(tool.name.toUpperCase(),style:const TextStyle(fontSize:11,letterSpacing:1.2,color:teal)),const Spacer(),Text('${strokes.length} strokes',style:const TextStyle(color:Colors.white60,fontSize:12)),const SizedBox(width:12),
        IconButton(visualDensity:VisualDensity.compact,onPressed:()=>setState(()=>camera.zoom(1.12)),icon:const Icon(Icons.add_circle_outline,size:19)),
        IconButton(visualDensity:VisualDensity.compact,onPressed:()=>setState(()=>camera.zoom(.9)),icon:const Icon(Icons.remove_circle_outline,size:19))
      ]))
    ])));
  });
}

class ViewportPainter extends CustomPainter {
  ViewportPainter({required this.camera,required this.strokes,required this.active,required this.color,required this.width});
  final CameraRig camera;final List<Stroke> strokes;final List<V3> active;final Color color;final double width;
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero&size,Paint()..color=bg);
    final minor=Paint()..color=const Color(0xFF29394B)..strokeWidth=.7;
    final major=Paint()..color=const Color(0xFF40536A)..strokeWidth=1.1;
    for(var i=-20;i<=20;i++){
      final a=camera.project(V3(i.toDouble(),0,-20),size),b=camera.project(V3(i.toDouble(),0,20),size);
      final c=camera.project(V3(-20,0,i.toDouble()),size),d=camera.project(V3(20,0,i.toDouble()),size);
      if(a!=null&&b!=null)canvas.drawLine(a,b,i==0?major:minor);
      if(c!=null&&d!=null)canvas.drawLine(c,d,i==0?major:minor);
    }
    axis(canvas,size,const V3(5,0,0),const Color(0xFFE86B67));
    axis(canvas,size,const V3(0,0,5),const Color(0xFF4B91E8));
    for(final s in strokes)drawStroke(canvas,size,s.points,s.color,s.width);
    drawStroke(canvas,size,active,color,width);
    const labels=['X','Y','Z'],axisColors=[Color(0xFFE86B67),teal,Color(0xFF4B91E8)];
    for(var i=0;i<3;i++){
      final p=Offset(size.width-24,24+i*22);canvas.drawCircle(p,9,Paint()..color=axisColors[i]);
      final tp=TextPainter(text:TextSpan(text:labels[i],style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.bold)),textDirection:TextDirection.ltr)..layout();
      tp.paint(canvas,p-Offset(tp.width/2,tp.height/2));
    }
  }
  void axis(Canvas canvas,Size size,V3 end,Color color){
    final a=camera.project(const V3(0,0,0),size),b=camera.project(end,size);
    if(a!=null&&b!=null)canvas.drawLine(a,b,Paint()..color=color..strokeWidth=2);
  }
  void drawStroke(Canvas canvas,Size size,List<V3> points,Color color,double width){
    if(points.length<2)return;final path=Path();var started=false;
    for(final point in points){
      final p=camera.project(point+const V3(0,.025,0),size);if(p==null)continue;
      if(!started){path.moveTo(p.dx,p.dy);started=true;}else{path.lineTo(p.dx,p.dy);}
    }
    if(started)canvas.drawPath(path,Paint()..color=color..strokeWidth=width..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round);
  }
  @override bool shouldRepaint(covariant ViewportPainter old)=>true;
}
