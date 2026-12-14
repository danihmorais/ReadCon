import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unseal/unseal.dart' as unseal;
import 'package:xml/xml.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final readingNotifications = FlutterLocalNotificationsPlugin();
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
  await readingNotifications.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
  runApp(const ReadConApp());
}

class BookHighlight {
  BookHighlight({required this.start, required this.end, required this.quote, this.color = 0xffffeb3b, this.note = ''});
  final int start, end;
  final String quote;
  int color;
  String note;
  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'quote': quote, 'color': color, 'note': note};
  factory BookHighlight.fromJson(Map<String, dynamic> j) => BookHighlight(start: j['start'], end: j['end'], quote: j['quote'], color: j['color'] ?? 0xffffeb3b, note: j['note'] ?? '');
}

class BookFlashcard {
  BookFlashcard({required this.front, required this.back});
  String front, back;
  Map<String,dynamic> toJson()=>{'front':front,'back':back};
  factory BookFlashcard.fromJson(Map<String,dynamic> j)=>BookFlashcard(front:j['front'],back:j['back']);
}

class InkStroke {
  InkStroke({required this.page, required this.points, this.color=0x66ffeb3b, this.width=23});
  final int page;
  final List<Offset> points;
  final int color;
  final double width;
  Map<String,dynamic> toJson()=>{'page':page,'color':color,'width':width,'points':points.map((p)=>[p.dx,p.dy]).toList()};
  factory InkStroke.fromJson(Map<String,dynamic> j)=>InkStroke(page:j['page'],color:j['color']??0x66ffeb3b,width:(j['width'] as num?)?.toDouble()??23,points:(j['points'] as List).map((p)=>Offset((p[0] as num).toDouble(),(p[1] as num).toDouble())).toList());
}

class Book {
  Book({required this.name, required this.ext, required this.data, this.progress = 0, this.note = '', List<BookHighlight>? highlights, List<BookFlashcard>? flashcards, List<InkStroke>? inkStrokes}) : highlights = highlights ?? [], flashcards = flashcards ?? [], inkStrokes=inkStrokes??[];
  String name, ext, data, note;
  double progress;
  final List<BookHighlight> highlights;
  final List<BookFlashcard> flashcards;
  final List<InkStroke> inkStrokes;
  Map<String, dynamic> toJson() => {'name': name, 'ext': ext, 'data': data, 'progress': progress, 'note': note, 'highlights': highlights.map((h) => h.toJson()).toList(), 'flashcards':flashcards.map((c)=>c.toJson()).toList(), 'inkStrokes':inkStrokes.map((s)=>s.toJson()).toList()};
  factory Book.fromJson(Map<String, dynamic> j) => Book(name: j['name'], ext: j['ext'], data: j['data'], progress: (j['progress'] as num?)?.toDouble() ?? 0, note: j['note'] ?? '', highlights: (j['highlights'] as List? ?? []).map((h) => BookHighlight.fromJson(Map<String, dynamic>.from(h))).toList(), flashcards:(j['flashcards'] as List? ?? []).map((c)=>BookFlashcard.fromJson(Map<String,dynamic>.from(c))).toList(), inkStrokes:(j['inkStrokes'] as List? ?? []).map((s)=>InkStroke.fromJson(Map<String,dynamic>.from(s))).toList());
}

class ReadConApp extends StatefulWidget {
  const ReadConApp({super.key});
  @override State<ReadConApp> createState() => _ReadConAppState();
}
class _ReadConAppState extends State<ReadConApp> {
  bool dark = false;
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'ReadCon',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff56745c), brightness: dark ? Brightness.dark : Brightness.light), useMaterial3: true, scaffoldBackgroundColor: dark ? const Color(0xff171a17) : const Color(0xfff7f7f1)),
    home: LibraryPage(onTheme: () => setState(() => dark = !dark), dark: dark));
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.onTheme, required this.dark});
  final VoidCallback onTheme; final bool dark;
  @override State<LibraryPage> createState() => _LibraryPageState();
}
class _LibraryPageState extends State<LibraryPage> {
  final List<Book> books = []; final List<String> catalogs=[]; final Set<String> readingDays={}; final FlutterTts tts = FlutterTts(); bool loading = true; int tab = 0; int dailyGoal = 20; int minutes = 0; String searchQuery='';
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final p = await SharedPreferences.getInstance(); final list = p.getStringList('books') ?? []; if (!mounted) return; setState(() { books.addAll(list.map((e) => Book.fromJson(jsonDecode(e)))); catalogs.addAll(p.getStringList('catalogs')??[]); readingDays.addAll(p.getStringList('readingDays')??[]); minutes = p.getInt('minutes') ?? 0; dailyGoal = p.getInt('goal') ?? 20; loading = false; }); }
  Future<void> _save() async { final p = await SharedPreferences.getInstance(); await p.setStringList('books', books.map((e) => jsonEncode(e.toJson())).toList()); await p.setStringList('catalogs',catalogs); await p.setStringList('readingDays',readingDays.toList()); await p.setInt('minutes', minutes); await p.setInt('goal', dailyGoal); }
  Future<void> _import() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['txt','md','html','htm','epub','pdf','cbz','mobi','azw','azw3','fb2','docx','odt','rtf']);
    for (final f in files) { final ext = (f.extension ?? '').toLowerCase(); if (!['txt','md','html','htm','epub','pdf','cbz','mobi','azw','azw3','fb2','docx','odt','rtf'].contains(ext)) continue; final bytes = await f.readAsBytes(); if (bytes.length > 8 * 1024 * 1024) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${f.name}: limite local de 8 MB'))); continue; }
      var outputExt = ext; var outputBytes = bytes; var outputName = f.name;
      if (['mobi','azw','azw3','fb2','docx','odt','rtf'].contains(ext)) {
        try {
          final parsed = await unseal.Unseal.read(bytes);
          final extracted = parsed.files.html.map((file) => file.plainText).where((value) => value.trim().isNotEmpty).join('\n\n');
          if (extracted.isEmpty) throw const FormatException('O arquivo não contém texto que possa ser convertido.');
          outputBytes = _makeEpub(f.name.replaceFirst(RegExp(r'\.[^.]+$'), ''), extracted);
          outputExt = 'epub'; outputName = f.name.replaceFirst(RegExp(r'\.[^.]+$'), '.epub');
        } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível converter ${f.name}: $e'))); continue; }
      }
      var text = '';
      if (['txt','md','html','htm'].contains(outputExt)) text = utf8.decode(outputBytes, allowMalformed: true);
      if (outputExt == 'epub') { try { final zip = ZipDecoder().decodeBytes(outputBytes); final html = zip.files.where((e) => e.isFile && (e.name.endsWith('.xhtml') || e.name.endsWith('.html'))).toList(); text = html.map((e) => utf8.decode(e.content as List<int>, allowMalformed: true)).join('\n'); } catch (_) {} }
      if (['html','htm','epub'].contains(outputExt)) text = text.replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), ' ').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim();
      setState(() => books.add(Book(name: outputName, ext: outputExt, data: base64Encode(outputBytes))));
    }
    await _save();
  }
  Uint8List _makeEpub(String title, String text) {
    final escaped = text.split(RegExp(r'\n+')).map((line) => '<p>${line.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')}</p>').join();
    final archive = Archive();
    void add(String path, String value) { final bytes = utf8.encode(value); archive.addFile(ArchiveFile(path, bytes.length, bytes)); }
    final mime = utf8.encode('application/epub+zip'); archive.addFile(ArchiveFile.noCompress('mimetype', mime.length, mime));
    add('META-INF/container.xml', '<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>');
    add('OEBPS/content.opf', '<?xml version="1.0" encoding="UTF-8"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="bookid">readcon-${DateTime.now().millisecondsSinceEpoch}</dc:identifier><dc:title>${title.replaceAll('&','&amp;').replaceAll('<','&lt;')}</dc:title><dc:language>pt</dc:language></metadata><manifest><item id="chapter" href="chapter.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="chapter"/></spine></package>');
    add('OEBPS/chapter.xhtml', '<?xml version="1.0" encoding="UTF-8"?><html xmlns="http://www.w3.org/1999/xhtml"><head><title>$title</title><meta charset="utf-8"/></head><body><h1>$title</h1>$escaped</body></html>');
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
  void _open(Book b) { Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderPage(book: b, onSave: _save, onMinute: () { setState(() { minutes++; readingDays.add(DateTime.now().toIso8601String().substring(0,10)); }); _save(); }))).then((_) => setState(() {})); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ReadCon', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, letterSpacing: -1)), actions: [IconButton(tooltip:'Estatísticas',onPressed:_stats,icon:const Icon(Icons.insights_outlined)),PopupMenuButton<String>(tooltip: 'Cópias e lembretes', onSelected: (v) { if(v=='backup')_backup(); else if(v=='restore')_restore(); else if(v=='remind')_reminder(); else _cancelReminder(); }, itemBuilder: (_) => const [PopupMenuItem(value: 'backup', child: Text('Exportar cópia')), PopupMenuItem(value: 'restore', child: Text('Restaurar cópia')), PopupMenuItem(value:'remind',child:Text('Definir lembrete diário')),PopupMenuItem(value:'cancelReminder',child:Text('Desativar lembrete'))]), IconButton(tooltip: 'Tema', onPressed: widget.onTheme, icon: Icon(widget.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined)), IconButton(tooltip: 'Meta diária', onPressed: _goal, icon: const Icon(Icons.track_changes))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : tab == 0 ? _library() : _discover(),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Biblioteca'), NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Descobrir')]),
    floatingActionButton: FloatingActionButton.extended(onPressed: _import, icon: const Icon(Icons.add), label: const Text('Importar')));
  Widget _library() => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 100), children: [
    Text('Seu próximo capítulo começa aqui.', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 6), Text('$minutes min lidos hoje  ·  Meta: $dailyGoal min', style: Theme.of(context).textTheme.bodyMedium), const SizedBox(height: 12), LinearProgressIndicator(value: (minutes / dailyGoal).clamp(0,1), minHeight: 5, borderRadius: BorderRadius.circular(8)), const SizedBox(height: 28),
    TextField(onChanged:(v)=>setState(()=>searchQuery=v.toLowerCase()),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Buscar na biblioteca',border:OutlineInputBorder())),const SizedBox(height:12),
    Row(children: [Text('Minha biblioteca', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)), const Spacer(), Text('${books.length} livros')]), const SizedBox(height: 14),
    if (books.isEmpty) _empty() else ...books.where((b)=>b.name.toLowerCase().contains(searchQuery)).map((b) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(leading: Container(width: 48,height: 58,decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer,borderRadius: BorderRadius.circular(8)),child: Icon(_icon(b.ext),color: Theme.of(context).colorScheme.primary)),title: Text(b.name,maxLines: 2,overflow: TextOverflow.ellipsis,style: const TextStyle(fontWeight: FontWeight.w600)),subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start,children:[Text('${b.ext.toUpperCase()}  ·  ${(b.progress*100).round()}% lido'),const SizedBox(height:5),LinearProgressIndicator(value:b.progress,minHeight:3)]),isThreeLine:true,trailing: IconButton(icon: const Icon(Icons.more_vert),onPressed:()=>_bookMenu(b)),onTap:()=>_open(b))))]);
  Widget _empty() => Container(padding: const EdgeInsets.all(28),decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18)),child: Column(children:[const Icon(Icons.auto_stories_outlined,size:48),const SizedBox(height:12),const Text('Sua estante está esperando',style:TextStyle(fontSize:18,fontWeight:FontWeight.w600)),const SizedBox(height:8),const Text('Importe EPUB, PDF, CBZ, TXT, Markdown ou HTML para começar.',textAlign:TextAlign.center),const SizedBox(height:14),OutlinedButton.icon(onPressed:_import,icon:const Icon(Icons.folder_open),label:const Text('Escolher arquivos'))]));
  Widget _discover() => ListView(padding: const EdgeInsets.all(22),children:[Text('Descobrir',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:16),const Card(child:ListTile(leading:Icon(Icons.language),title:Text('Leitor web'),subtitle:Text('Salve artigos e capítulos como HTML para ler offline.'))),FilledButton.icon(onPressed:_addUrl,icon:const Icon(Icons.link),label:const Text('Salvar artigo por URL')),const SizedBox(height:18),Text('Catálogos OPDS',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:8),FilledButton.tonalIcon(onPressed:_addCatalog,icon:const Icon(Icons.add),label:const Text('Adicionar catálogo')), ...catalogs.map((url)=>Card(child:ListTile(leading:const Icon(Icons.rss_feed),title:Text(url,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()=>_openCatalog(url),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>catalogs.remove(url));_save();}))))]);
  Future<void> _addUrl() async { final c=TextEditingController(); await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Salvar artigo'),content:TextField(controller:c,decoration:const InputDecoration(hintText:'https://…')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d),child:const Text('Salvar'))])); if(c.text.trim().isEmpty)return; try { final uri=Uri.parse(c.text.trim()); if(!['https','http'].contains(uri.scheme)||uri.host.isEmpty)throw const FormatException('Informe uma URL HTTP ou HTTPS.'); final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('O servidor respondeu ${response.statusCode}.'); final html=await response.transform(utf8.decoder).join(); client.close(); final title=RegExp(r'<title[^>]*>([\s\S]*?)</title>',caseSensitive:false).firstMatch(html)?.group(1)?.replaceAll(RegExp(r'<[^>]+>'),' ').trim()??uri.host; setState(()=>books.add(Book(name:title.isEmpty?uri.host:title,ext:'html',data:base64Encode(utf8.encode(html))))); await _save(); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Artigo salvo para leitura offline.'))); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível salvar o artigo: $e'))); } }
  Future<void> _addCatalog() async { final c=TextEditingController(); await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Adicionar catálogo OPDS'),content:TextField(controller:c,keyboardType:TextInputType.url,decoration:const InputDecoration(hintText:'https://exemplo.org/catalog.atom')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d),child:const Text('Adicionar'))])); final url=c.text.trim(); if(url.isEmpty)return; if(!catalogs.contains(url)){setState(()=>catalogs.add(url));await _save();} await _openCatalog(url); }
  Future<void> _openCatalog(String raw) async { try { final uri=Uri.parse(raw); final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('Resposta ${response.statusCode}'); final xml=XmlDocument.parse(await response.transform(utf8.decoder).join()); client.close(); final entries=xml.findAllElements('entry').map((entry){final titles=entry.findElements('title'); final title=titles.isEmpty?'Livro':titles.first.innerText.trim(); final links=entry.findElements('link').toList(); final acquisitions=links.where((e)=>(e.getAttribute('rel')??'').contains('acquisition')).toList(); final link=acquisitions.isNotEmpty?acquisitions.first.getAttribute('href'):links.isNotEmpty?links.first.getAttribute('href'):null; return (title:title,href:link);}).where((e)=>e.href!=null).toList(); if(!mounted)return; await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(d)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(d).height*.75,child:ListView(children:[ListTile(title:Text('Livros · ${entries.length}',style:const TextStyle(fontWeight:FontWeight.bold))),...entries.map((e)=>ListTile(title:Text(e.title),trailing:const Icon(Icons.download_outlined),onTap:(){Navigator.pop(d);_downloadCatalogBook(uri.resolve(e.href!),e.title);} ))])))); } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Falha ao abrir o catálogo: $e')));} }
  Future<void> _downloadCatalogBook(Uri uri,String title) async { try { final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('Resposta ${response.statusCode}'); final builder=BytesBuilder(copy:false); await for(final chunk in response) { builder.add(chunk); if(builder.length>8*1024*1024)throw const FormatException('O livro excede o limite local de 8 MB.'); } client.close(); final bytes=builder.takeBytes(); setState(()=>books.add(Book(name:'$title.epub',ext:'epub',data:base64Encode(bytes))));await _save(); } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível baixar o livro: $e')));} }
  Future<void> _backup() async { final payload=jsonEncode({'schema':1,'books':books.map((b)=>b.toJson()).toList(),'minutes':minutes,'goal':dailyGoal,'readingDays':readingDays.toList(),'catalogs':catalogs}); await FilePicker.saveFile(fileName:'readcon-backup.json',mimeType:'application/json',bytes:Uint8List.fromList(utf8.encode(payload))); }
  Future<void> _restore() async { final files=await FilePicker.pickFiles(type:FileType.custom,allowedExtensions:['json']); if(files.isEmpty)return; try { final data=jsonDecode(utf8.decode(await files.first.readAsBytes())) as Map<String,dynamic>; if(data['schema']!=1||data['books'] is! List)throw const FormatException('Arquivo de cópia incompatível.'); final restored=(data['books'] as List).map((v)=>Book.fromJson(Map<String,dynamic>.from(v))).toList(); final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Restaurar biblioteca?'),content:Text('A cópia contém ${restored.length} livros e seus marca-textos. Ela substituirá a biblioteca atual.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Restaurar'))])); if(yes==true){setState((){books..clear()..addAll(restored);minutes=data['minutes']??0;dailyGoal=data['goal']??20;readingDays..clear()..addAll((data['readingDays'] as List? ?? []).cast<String>());catalogs..clear()..addAll((data['catalogs'] as List? ?? []).cast<String>());});await _save();} } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível restaurar: $e'))); } }
  void _goal() async { final c=TextEditingController(text:'$dailyGoal'); await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Meta diária de leitura'),content:TextField(controller:c,keyboardType:TextInputType.number,decoration:const InputDecoration(suffixText:'minutos')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:(){setState(()=>dailyGoal=int.tryParse(c.text)??20);_save();Navigator.pop(d);},child:const Text('Salvar'))])); }
  void _stats() { var streak=0; var day=DateTime.now(); if(!readingDays.contains(day.toIso8601String().substring(0,10)))day=day.subtract(const Duration(days:1)); while(readingDays.contains(day.toIso8601String().substring(0,10))){streak++;day=day.subtract(const Duration(days:1));} final highlights=books.fold<int>(0,(n,b)=>n+b.highlights.length); final cards=books.fold<int>(0,(n,b)=>n+b.flashcards.length); showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Estatísticas de leitura'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Tempo registrado: $minutes minutos'),Text('Sequência atual: $streak ${streak==1?'dia':'dias'}'),Text('Dias com leitura: ${readingDays.length}'),Text('Livros na biblioteca: ${books.length}'),Text('Marca-textos: $highlights'),Text('Flashcards: $cards'),const SizedBox(height:10),const Text('O tempo é contado enquanto um livro está aberto.')]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Fechar'))])); }
  Future<void> _reminder() async { final now=TimeOfDay.now(); final time=await showTimePicker(context:context,initialTime:now); if(time==null)return; try { final android=readingNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>(); final permitted=await android?.requestNotificationsPermission(); if(permitted==false){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Permita notificações do ReadCon nas configurações do Android.')));return;} final current=tz.TZDateTime.now(tz.local); var next=tz.TZDateTime(tz.local,current.year,current.month,current.day,time.hour,time.minute); if(!next.isAfter(current))next=next.add(const Duration(days:1)); await readingNotifications.zonedSchedule(id:4101,title:'Hora de ler',body:'Reserve alguns minutos para continuar sua leitura.',scheduledDate:next,notificationDetails:const NotificationDetails(android:AndroidNotificationDetails('readcon_reading','Lembretes de leitura',channelDescription:'Lembrete diário da sua meta de leitura',importance:Importance.defaultImportance)),androidScheduleMode:AndroidScheduleMode.inexact,matchDateTimeComponents:DateTimeComponents.time); final p=await SharedPreferences.getInstance(); await p.setString('readcon_reminder','${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}'); if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lembrete diário definido para ${time.format(context)}.'))); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível definir o lembrete: $e'))); } }
  Future<void> _cancelReminder() async { await readingNotifications.cancel(id:4101); final p=await SharedPreferences.getInstance(); await p.remove('readcon_reminder'); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Lembrete desativado.'))); }
  void _bookMenu(Book b) => showModalBottomSheet(context:context,builder:(c)=>SafeArea(child:Wrap(children:[ListTile(leading:const Icon(Icons.edit_note),title:const Text('Anotações e destaques'),onTap:(){Navigator.pop(c);_note(b);}),ListTile(leading:const Icon(Icons.style_outlined),title:Text('Estudar flashcards (${b.flashcards.length})'),onTap:(){Navigator.pop(c);Navigator.push(context,MaterialPageRoute(builder:(_)=>StudyPage(book:b,onSave:_save)));}),ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Remover da biblioteca'),onTap:(){setState(()=>books.remove(b));_save();Navigator.pop(c);})])));
  void _note(Book b) async {final c=TextEditingController(text:b.note);await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Notas do livro'),content:TextField(controller:c,maxLines:6,decoration:const InputDecoration(hintText:'Guarde uma citação, destaque ou nota…')),actions:[FilledButton(onPressed:(){b.note=c.text;_save();Navigator.pop(d);},child:const Text('Salvar'))]));}
  IconData _icon(String e) => e=='pdf'?Icons.picture_as_pdf:e=='cbz'?Icons.collections_bookmark:e=='epub'?Icons.auto_stories:Icons.description;
}

class ReaderPage extends StatefulWidget { const ReaderPage({super.key,required this.book,required this.onSave,required this.onMinute}); final Book book; final Future<void> Function() onSave; final VoidCallback onMinute; @override State<ReaderPage> createState()=>_ReaderPageState(); }
class _ReaderPageState extends State<ReaderPage> {
  double size = 19;
  bool sepia = false;
  bool stylusMode = false;
  final tts = FlutterTts();
  late final Uint8List bytes;
  late String text;
  late List<ArchiveFile> comicPages;
  final scroll = ScrollController();
  final comicController=PageController();
  final pdfController=PdfViewerController();
  Timer? readingTimer;
  int? selectionStart, selectionEnd;
  int comicPageIndex = 0;
  String selectedText = '';
  double speechRate = .48;
  Timer? sleepTimer;
  int? inkPointerId;
  int inkPage=0;
  List<Offset>? activeInkPoints;
  int? fingerPointerId;
  Offset? fingerDownPosition;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs){if(mounted)setState(()=>stylusMode=prefs.getBool('readcon_stylus_highlighter')??false);});
    readingTimer = Timer.periodic(const Duration(minutes: 1), (_) => widget.onMinute());
    bytes = base64Decode(widget.book.data);
    text = utf8.decode(bytes, allowMalformed: true);
    comicPages = [];
    if (widget.book.ext == 'epub' || widget.book.ext == 'cbz') {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        if (widget.book.ext == 'cbz') {
          comicPages = archive.files.where((f) => f.isFile && RegExp(r'\.(png|jpe?g|webp|gif)$', caseSensitive: false).hasMatch(f.name)).toList()..sort((a,b) => a.name.compareTo(b.name));
        } else {
          text = archive.files.where((f) => f.isFile && (f.name.endsWith('.xhtml') || f.name.endsWith('.html'))).map((f) => utf8.decode(f.content as List<int>, allowMalformed: true)).join('\n');
        }
      } catch (_) {}
    }
    text = text.replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), ' ').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent * widget.book.progress); });
  }

  @override
  void dispose() { readingTimer?.cancel(); sleepTimer?.cancel(); tts.stop(); scroll.dispose(); comicController.dispose(); super.dispose(); }

  Future<void> _toggleStylusMode() async {
    setState(()=>stylusMode=!stylusMode);final p=await SharedPreferences.getInstance();await p.setBool('readcon_stylus_highlighter',stylusMode);
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(stylusMode?'Modo S Pen ligado: arraste a caneta para grifar; toque com o dedo para virar a página.':'Modo S Pen desligado.')));
  }

  Future<void> _undoInkStroke() async { final page=_currentInkPage(MediaQuery.sizeOf(context)); final index=widget.book.inkStrokes.lastIndexWhere((s)=>s.page==page); if(index<0)return; setState(()=>widget.book.inkStrokes.removeAt(index));await widget.onSave(); }
  int _currentInkPage(Size size){if(widget.book.ext=='cbz')return comicPageIndex;if(widget.book.ext=='pdf'){try{return pdfController.pageNumber??1;}catch(_){return 1;}}return scroll.hasClients&&size.height>0?(scroll.offset/size.height).floor():0;}
  bool _isStylus(PointerEvent e)=>e.kind==PointerDeviceKind.stylus||e.kind==PointerDeviceKind.invertedStylus;
  void _pointerDown(PointerDownEvent e,Size area){
    if(_isStylus(e)){inkPointerId=e.pointer;inkPage=_currentInkPage(area);activeInkPoints=[Offset((e.localPosition.dx/area.width).clamp(0,1),(e.localPosition.dy/area.height).clamp(0,1))];setState((){});return;}
    if(e.kind==PointerDeviceKind.touch){fingerPointerId=e.pointer;fingerDownPosition=e.localPosition;}
  }
  void _pointerMove(PointerMoveEvent e,Size area){
    if(_isStylus(e)&&e.pointer==inkPointerId&&activeInkPoints!=null){activeInkPoints!.add(Offset((e.localPosition.dx/area.width).clamp(0,1),(e.localPosition.dy/area.height).clamp(0,1)));setState((){});return;}
    if(e.pointer==fingerPointerId&&fingerDownPosition!=null&&(e.localPosition-fingerDownPosition!).distance>12){fingerPointerId=null;fingerDownPosition=null;}
  }
  void _pointerUp(PointerUpEvent e,Size area){
    if(_isStylus(e)&&e.pointer==inkPointerId&&activeInkPoints!=null){widget.book.inkStrokes.add(InkStroke(page:inkPage,points:List<Offset>.of(activeInkPoints!)));activeInkPoints=null;inkPointerId=null;setState((){});widget.onSave();return;}
    if(e.kind==PointerDeviceKind.touch&&e.pointer==fingerPointerId&&fingerDownPosition!=null&&(e.localPosition-fingerDownPosition!).distance<=12){_turnPageByFinger(e.localPosition,area);}
    fingerPointerId=null;fingerDownPosition=null;
  }
  void _pointerCancel(PointerCancelEvent e){if(e.pointer==inkPointerId){activeInkPoints=null;inkPointerId=null;setState((){});}if(e.pointer==fingerPointerId){fingerPointerId=null;fingerDownPosition=null;}}
  void _turnPageByFinger(Offset tap,Size area){
    final step=tap.dx<area.width*.35?-1:1;
    if(widget.book.ext=='cbz'){if(comicPages.isEmpty||!comicController.hasClients)return;final next=(comicPageIndex+step).clamp(0,comicPages.length-1);comicController.animateToPage(next,duration:const Duration(milliseconds:220),curve:Curves.easeOut);return;}
    if(widget.book.ext=='pdf'){try{final next=((pdfController.pageNumber??1)+step).clamp(1,pdfController.pageCount);pdfController.goToPage(pageNumber:next);}catch(_){}return;}
    if(!scroll.hasClients)return;final next=(scroll.offset+area.height*step).clamp(0.0,scroll.position.maxScrollExtent).toDouble();scroll.animateTo(next,duration:const Duration(milliseconds:220),curve:Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final isPdf = widget.book.ext == 'pdf';
    return Scaffold(
      backgroundColor: sepia ? const Color(0xfff1e7d1) : null,
      appBar: AppBar(title: Text(widget.book.name, maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
        if(widget.book.ext=='cbz') IconButton(tooltip:'OCR da página do quadrinho', onPressed:_ocrComicPage, icon:const Icon(Icons.document_scanner_outlined)),
        IconButton(tooltip: 'Marca-textos salvos', onPressed: _showHighlights, icon: const Icon(Icons.edit_note)),
        IconButton(tooltip:'Buscar no livro',onPressed:_searchBook,icon:const Icon(Icons.search)),
        IconButton(tooltip: 'Diminuir texto', onPressed: () => setState(() => size = (size - 1).clamp(14, 34)), icon: const Icon(Icons.text_decrease)),
        IconButton(tooltip: 'Aumentar texto', onPressed: () => setState(() => size = (size + 1).clamp(14, 34)), icon: const Icon(Icons.text_increase)),
        IconButton(tooltip: 'Tema sépia', onPressed: () => setState(() => sepia = !sepia), icon: const Icon(Icons.palette_outlined)),
        PopupMenuButton<String>(itemBuilder: (_) => [PopupMenuItem(value:'stylus',child:Row(children:[Icon(stylusMode?Icons.check_box:Icons.check_box_outline_blank),const SizedBox(width:10),const Text('S Pen grifa; toque vira página') ])),if(stylusMode)const PopupMenuItem(value:'undo-ink',child:Text('Desfazer último traço da caneta')),const PopupMenuItem(value: 'tts', child: Text('Ler em voz alta')), const PopupMenuItem(value:'voice',child:Text('Velocidade da voz')),const PopupMenuItem(value:'sleep',child:Text('Temporizador de leitura')), const PopupMenuItem(value: 'note', child: Text('Anotação do livro'))], onSelected: (v) async {
          if(v=='stylus'){await _toggleStylusMode();return;}
          if(v=='undo-ink'){await _undoInkStroke();return;}
          if (v == 'tts') { await _speak(); }
          if (v == 'voice') await _voiceSettings();
          if (v == 'sleep') await _sleepSettings();
          if (v == 'note') { final c = TextEditingController(text: widget.book.note); await showDialog(context: context, builder: (d) => AlertDialog(title: const Text('Anotação do livro'), content: TextField(controller: c, maxLines: 5), actions: [FilledButton(onPressed: () { widget.book.note = c.text; widget.onSave(); Navigator.pop(d); }, child: const Text('Salvar'))])); }
        }),
      ]),
      body: LayoutBuilder(builder:(context,constraints){
        final reader = isPdf ? PdfViewer.data(bytes, sourceName: widget.book.name, controller:pdfController, params: PdfViewerParams(textSelectionParams: PdfTextSelectionParams(onTextSelectionChange: (selection) async { if(!selection.hasSelectedText){if(mounted)setState(()=>selectedText='');return;} final quote=(await selection.getSelectedText()).trim(); if(mounted)setState(()=>selectedText=quote); })))
          : widget.book.ext == 'cbz' ? PageView.builder(controller:comicController,physics:stylusMode?const NeverScrollableScrollPhysics():null,itemCount: comicPages.length, itemBuilder: (c,i) => InteractiveViewer(child: Center(child: Image.memory(Uint8List.fromList(comicPages[i].content as List<int>), fit: BoxFit.contain))), onPageChanged: (i) { comicPageIndex=i; if(comicPages.isNotEmpty) { widget.book.progress = (i + 1) / comicPages.length; widget.onSave(); } })
          : NotificationListener<ScrollNotification>(onNotification: (n) { if (n.metrics.maxScrollExtent > 0) { widget.book.progress = (n.metrics.pixels / n.metrics.maxScrollExtent).clamp(0, 1); widget.onSave(); } return false; }, child: ListView(controller: scroll,physics:stylusMode?const NeverScrollableScrollPhysics():null, padding: const EdgeInsets.fromLTRB(26,28,26,100), children: [
              Text(widget.book.name.replaceAll(RegExp(r'\.[^.]+$'), ''), style: TextStyle(fontSize: size + 8, fontWeight: FontWeight.bold)),
              const SizedBox(height: 26),
              SelectableText.rich(TextSpan(style: TextStyle(fontSize: size, height: 1.75), children: _textSpans()), onSelectionChanged: (s, cause) {
                if (s.isValid && !s.isCollapsed && s.start >= 0 && s.end <= text.length) setState(() { selectionStart = s.start; selectionEnd = s.end; selectedText = text.substring(s.start, s.end).trim(); });
              }),
            ]));
        if(!stylusMode)return reader;
        return Stack(fit:StackFit.expand,children:[IgnorePointer(child:reader),CustomPaint(painter:_InkPainter(strokes:widget.book.inkStrokes,page:_currentInkPage(constraints.biggest),active:activeInkPoints==null?null:InkStroke(page:inkPage,points:activeInkPoints!))),Positioned(top:8,left:12,right:12,child:IgnorePointer(child:Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),decoration:BoxDecoration(color:Colors.black.withOpacity(.55),borderRadius:BorderRadius.circular(16)),child:const Text('S Pen: grifar  ·  toque à esquerda/direita: virar página',style:TextStyle(color:Colors.white,fontSize:12)))))),Positioned.fill(child:Listener(behavior:HitTestBehavior.opaque,onPointerDown:(e)=>_pointerDown(e,constraints.biggest),onPointerMove:(e)=>_pointerMove(e,constraints.biggest),onPointerUp:(e)=>_pointerUp(e,constraints.biggest),onPointerCancel:(e)=>_pointerCancel(e),child:const SizedBox.expand()))]);
      }),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), child: Row(children: [
        if (selectedText.isNotEmpty) TextButton.icon(onPressed: _addHighlight, icon: const Icon(Icons.edit_note), label: const Text('Grifar')),
        if (selectedText.isNotEmpty) IconButton(tooltip:'Traduzir trecho',onPressed:_translateSelection,icon:const Icon(Icons.translate)),
        if (selectedText.isNotEmpty) IconButton(tooltip: 'Criar flashcard com o trecho', onPressed: _addFlashcard, icon: const Icon(Icons.style_outlined)),
        IconButton(tooltip: 'Parar voz', onPressed: () => tts.stop(), icon: const Icon(Icons.stop_circle_outlined)),
        IconButton(tooltip: 'Ler em voz alta', onPressed: _speak, icon: const Icon(Icons.volume_up_outlined)),
        const Spacer(), Text('${(widget.book.progress * 100).round()}%'),
      ]))),
    );
  }

  List<InlineSpan> _textSpans() {
    final marks = [...widget.book.highlights]..sort((a,b) => a.start.compareTo(b.start));
    final spans = <InlineSpan>[]; var position = 0;
    for (final mark in marks) {
      final start = mark.start.clamp(position, text.length); final end = mark.end.clamp(start, text.length);
      if (start > position) spans.add(TextSpan(text: text.substring(position, start)));
      if (end > start) { spans.add(TextSpan(text: text.substring(start, end), style: TextStyle(backgroundColor: Color(mark.color), decoration: TextDecoration.underline, decorationColor: Color(mark.color), decorationThickness: 3))); position = end; }
    }
    if (position < text.length) spans.add(TextSpan(text: text.substring(position)));
    if (spans.isEmpty) spans.add(TextSpan(text: text));
    return spans;
  }

  Future<void> _addHighlight() async {
    final start = selectionStart, end = selectionEnd; final quote = selectedText;
    if (quote.isEmpty || ((start == null || end == null) && widget.book.ext != 'pdf')) return;
    const colors = [0xffffeb3b, 0xff80cbc4, 0xffffab91, 0xffce93d8];
    final color = await showModalBottomSheet<int>(context: context, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Escolha a cor do marca-texto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), const SizedBox(height: 16), Wrap(spacing: 14, children: colors.map((v) => InkWell(onTap: () => Navigator.pop(c, v), child: CircleAvatar(backgroundColor: Color(v), child: const Icon(Icons.edit_note, color: Colors.black87)))).toList())]))));
    if (color == null || !mounted) return;
    final note = TextEditingController();
    final accepted = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Salvar marca-texto'), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: double.infinity, padding: const EdgeInsets.all(10), color: Color(color), child: Text(quote, maxLines: 5, overflow: TextOverflow.ellipsis)), const SizedBox(height: 12), TextField(controller: note, decoration: const InputDecoration(labelText: 'Nota opcional'))]), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Grifar'))]));
    if (accepted != true) return;
    widget.book.highlights.add(BookHighlight(start: start ?? 0, end: end ?? 0, quote: quote, color: color, note: note.text));
    await widget.onSave(); if (mounted) setState(() => selectedText = '');
  }

  Future<void> _addFlashcard() async {
    if (selectedText.isEmpty) return;
    final question = TextEditingController(); final answer = TextEditingController(text: selectedText);
    final accepted = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Novo flashcard'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: question, decoration: const InputDecoration(labelText: 'Pergunta')), const SizedBox(height: 10), TextField(controller: answer, maxLines: 3, decoration: const InputDecoration(labelText: 'Resposta'))]), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Salvar'))]));
    if (accepted != true || question.text.trim().isEmpty || answer.text.trim().isEmpty) return;
    widget.book.flashcards.add(BookFlashcard(front: question.text.trim(), back: answer.text.trim())); await widget.onSave();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Flashcard adicionado ao livro.')));
  }

  Future<void> _translateSelection() async {
    if(selectedText.isEmpty)return;
    try {
      final translator=OnDeviceTranslator(sourceLanguage:TranslateLanguage.english,targetLanguage:TranslateLanguage.portuguese);
      final translated=await translator.translateText(selectedText); await translator.close();
      if(!mounted)return;
      await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Tradução offline · Inglês → Português'),content:SelectableText(translated),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Fechar'))]));
    } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Falha na tradução. Na primeira utilização, o modelo precisa ser baixado: $e'))); }
  }

  Future<void> _ocrComicPage() async {
    if(comicPages.isEmpty)return;
    final script=await showModalBottomSheet<TextRecognitionScript>(context:context,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[const ListTile(title:Text('Idioma do texto da página')), ...<TextRecognitionScript, String>{TextRecognitionScript.latin:'Latino',TextRecognitionScript.chinese:'Chinês',TextRecognitionScript.japanese:'Japonês',TextRecognitionScript.korean:'Coreano',TextRecognitionScript.devanagiri:'Devanágari'}.entries.map((e)=>ListTile(title:Text(e.value),onTap:()=>Navigator.pop(c,e.key)))])));
    if(script==null)return;
    final entry=comicPages[comicPageIndex]; final ext=RegExp(r'\.(png|jpe?g|webp)$',caseSensitive:false).firstMatch(entry.name)?.group(1)??'png'; final file=File('${Directory.systemTemp.path}${Platform.pathSeparator}readcon-ocr-${DateTime.now().microsecondsSinceEpoch}.$ext');
    TextRecognizer? recognizer;
    try {
      await file.writeAsBytes(entry.content as List<int>,flush:true);
      recognizer=TextRecognizer(script:script);
      final result=await recognizer.processImage(InputImage.fromFilePath(file.path));
      if(!mounted)return;
      await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Texto reconhecido'),content:SizedBox(width:420,child:SingleChildScrollView(child:SelectableText(result.text.isEmpty?'Nenhum texto reconhecido nesta página.':result.text))),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Fechar'))]));
    } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não consegui reconhecer esta página: $e'))); }
    finally { await recognizer?.close(); if(await file.exists())await file.delete(); }
  }

  void _showHighlights() => showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (c) => SafeArea(child: widget.book.highlights.isEmpty
      ? const Padding(padding: EdgeInsets.all(24), child: Text('Ainda não há marca-textos. Selecione uma frase no livro e toque em “Grifar trecho”.'))
      : ListView(shrinkWrap: true, children: [const ListTile(title: Text('Marca-textos salvos', style: TextStyle(fontWeight: FontWeight.bold))), ...widget.book.highlights.asMap().entries.map((e) => ListTile(leading: CircleAvatar(backgroundColor: Color(e.value.color)), title: Text(e.value.quote, maxLines: 3, overflow: TextOverflow.ellipsis), subtitle: e.value.note.isEmpty ? null : Text(e.value.note), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { setState(() => widget.book.highlights.removeAt(e.key)); await widget.onSave(); if (c.mounted) Navigator.pop(c); }))) ])));

  Future<void> _speak() async { await tts.setSpeechRate(speechRate); await tts.speak(text); }
  Future<void> _voiceSettings() async { double value=speechRate; await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setDialog)=>AlertDialog(title:const Text('Velocidade da leitura em voz alta'),content:Column(mainAxisSize:MainAxisSize.min,children:[Slider(value:value,min:.25,max:.75,divisions:10,label:'${(value*100).round()}%',onChanged:(v)=>setDialog(()=>value=v)),Text('${(value*100).round()}% da velocidade normal')]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:(){setState(()=>speechRate=value);Navigator.pop(d);},child:const Text('Salvar'))]))); }
  Future<void> _sleepSettings() async { final mins=await showModalBottomSheet<int?>(context:context,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[const ListTile(title:Text('Parar a voz após')),for(final m in [15,30,60])ListTile(title:Text('$m minutos'),onTap:()=>Navigator.pop(c,m)),ListTile(title:const Text('Desativar temporizador'),onTap:()=>Navigator.pop(c,0))]))); if(mins==null)return; sleepTimer?.cancel(); if(mins==0){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Temporizador desativado.')));return;} sleepTimer=Timer(Duration(minutes:mins),()=>tts.stop()); if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('A voz vai parar em $mins minutos.'))); }
  Future<void> _searchBook() async { final c=TextEditingController(); final query=await showDialog<String>(context:context,builder:(d)=>AlertDialog(title:const Text('Buscar no livro'),content:TextField(controller:c,autofocus:true,decoration:const InputDecoration(hintText:'Palavra ou frase')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,c.text),child:const Text('Buscar'))])); if(query==null||query.trim().isEmpty||text.isEmpty)return; final position=text.toLowerCase().indexOf(query.trim().toLowerCase()); if(position<0){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Trecho não encontrado.')));return;} if(scroll.hasClients)scroll.animateTo(scroll.position.maxScrollExtent*position/text.length,duration:const Duration(milliseconds:350),curve:Curves.easeOut); }
}

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.book, required this.onSave});
  final Book book;
  final Future<void> Function() onSave;
  @override State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  int index = 0;
  bool reveal = false;
  @override
  Widget build(BuildContext context) {
    final cards = widget.book.flashcards;
    if (cards.isEmpty) return Scaffold(appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')), body: const Center(child: Text('Selecione um trecho no leitor e crie seu primeiro flashcard.')));
    return Scaffold(
      appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text('${index + 1} de ${cards.length}'),
          const SizedBox(height: 20),
          Expanded(child: InkWell(
            onTap: () => setState(() => reveal = !reveal),
            child: Card(color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Center(child: Padding(padding: const EdgeInsets.all(28),
                child: Text(reveal ? cards[index].back : cards[index].front, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              )),
            ),
          )),
          const SizedBox(height: 10),
          Text(reveal ? 'Resposta' : 'Toque no cartão para ver a resposta'),
          const SizedBox(height: 18),
          Row(children: [
            IconButton(tooltip: 'Excluir cartão', onPressed: () async { setState(() { cards.removeAt(index); if(cards.isNotEmpty) index %= cards.length; else index = 0; reveal = false; }); await widget.onSave(); }, icon: const Icon(Icons.delete_outline)),
            const Spacer(),
            if(cards.length > 1) FilledButton.icon(onPressed: () => setState(() { index = (index + 1) % cards.length; reveal = false; }), icon: const Icon(Icons.arrow_forward), label: const Text('Próximo')),
          ]),
        ]),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.strokes,required this.page,this.active});
  final List<InkStroke> strokes;
  final int page;
  final InkStroke? active;
  @override
  void paint(Canvas canvas,Size size){
    final visible=[...strokes.where((s)=>s.page==page),if(active!=null)active!];
    for(final stroke in visible){
      if(stroke.points.isEmpty)continue;
      final paint=Paint()..color=Color(stroke.color)..style=PaintingStyle.stroke..strokeWidth=stroke.width*(size.width/400).clamp(.7,1.5)..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
      if(stroke.points.length==1){canvas.drawCircle(Offset(stroke.points.first.dx*size.width,stroke.points.first.dy*size.height),paint.strokeWidth/2,paint..style=PaintingStyle.fill);continue;}
      final path=Path()..moveTo(stroke.points.first.dx*size.width,stroke.points.first.dy*size.height);
      for(final point in stroke.points.skip(1)){path.lineTo(point.dx*size.width,point.dy*size.height);}
      canvas.drawPath(path,paint);
    }
  }
  @override bool shouldRepaint(covariant _InkPainter oldDelegate)=>true;
}
