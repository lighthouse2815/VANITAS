using UAssetAPI;
using UAssetAPI.UnrealTypes;
using System.Text;
using System.Text.Json.Nodes;
static JsonNode? Value(JsonNode? n) {
 if(n is JsonArray a) {
 if(a.Count>0 && a.All(x=>x is JsonObject && x["Name"]!=null && ((string?)x["$type"])?.Contains("PropertyTypes.Objects.")==true) && a.Select(x=>(string)x!["Name"]!).Distinct().Count()==a.Count) {
 var fields=new JsonObject();foreach(var x in a)fields[(string)x!["Name"]!]=Value(x);return fields;}
 var arr=new JsonArray();foreach(var x in a)arr.Add(Value(x));return arr;}
 if(n is JsonObject o) {
  if(o.ContainsKey("Value"))return Value(o["Value"]);
  var result=new JsonObject();foreach(var p in o)if(p.Key!="$type")result[p.Key]=Value(p.Value);return result;
 }
 return n?.DeepClone();
}
if(args.Length==4 && args[3]=="--mesh-references") {
 var result=new JsonObject();var sources=System.Text.Json.JsonSerializer.Deserialize<string[]>(File.ReadAllText(args[1]))!;
 foreach(var relative in sources) {
  var asset=new UAsset(Path.Combine(args[0],relative),EngineVersion.VER_UE4_27);var references=new JsonObject();
  foreach(var item in asset.Imports) {
   string type=item.ClassName.ToString();if(type!="MaterialInstanceConstant" && type!="Material")continue;
   string name=item.ObjectName.ToString();var parent=item;
   while(parent.OuterIndex.Index<0)parent=asset.Imports[-parent.OuterIndex.Index-1];
   string package=parent.ObjectName.ToString();
   if(package.StartsWith("/Game/"))references[name]=package.Substring(6)+".mat";
  }
  result[Path.ChangeExtension(relative,".gltf").Replace('\\','/')]=references;
 }
 File.WriteAllText(args[2],result.ToJsonString());Console.WriteLine("Resolved mesh references: "+sources.Length);return;
}
if(args.Length==3 && args[2]=="--memory-banks") {
 Directory.CreateDirectory(args[1]);int banks=0;
 foreach(var path in Directory.EnumerateFiles(args[0],"CueSheet*.uasset",SearchOption.AllDirectories)) {
  var asset=new UAsset(path,EngineVersion.VER_UE4_27);int bankIndex=0;
  foreach(var export in asset.Exports) {
   var data=export.Extras;if(data==null || data.Length<16)continue;
   int cursor=0;
   while(cursor<data.Length-16) {
    int found=data.AsSpan(cursor).IndexOf("AFS2"u8);if(found<0)break;
    int start=cursor+found;cursor=start+4;
    int width=data[start+5];int ids=BitConverter.ToUInt16(data,start+6);int entryCount=BitConverter.ToInt32(data,start+8);
    if((width!=2 && width!=4) || (ids!=2 && ids!=4) || entryCount<=0)continue;
    long last=start+16L+entryCount*(long)ids+entryCount*(long)width;
    if(last+width>data.Length)continue;
    long length=width==4?BitConverter.ToUInt32(data,(int)last):BitConverter.ToUInt16(data,(int)last);
    if(length<16 || start+length>data.Length)continue;
    string target=Path.Combine(args[1],Path.GetFileNameWithoutExtension(path)+"_memory_"+(++bankIndex).ToString("D2")+".awb");
    File.WriteAllBytes(target,data.AsSpan(start,(int)length).ToArray());banks++;
    cursor=start+(int)length;
   }
  }
 }
 Console.WriteLine("Extracted memory banks: "+banks);return;
}
if(args.Length==2) {var a=new UAsset(args[0],EngineVersion.VER_UE4_27);File.WriteAllText(args[1],a.SerializeJson());return;}
using var output=new StreamWriter(args[1]);using var errors=new StreamWriter(args[2]);
int count=0;
foreach(var path in Directory.EnumerateFiles(args[0],"*.uasset",SearchOption.AllDirectories)) {
 var bytes=File.ReadAllBytes(path);var names=Encoding.UTF8.GetString(bytes);
 if(!names.Contains("PaperSprite")&&!names.Contains("PaperFlipbook"))continue;
 if(args.Length>4 && !names.Contains("PaperFlipbook"))continue;
 try {
 var asset=new UAsset(path,EngineVersion.VER_UE4_27);
 var d=JsonNode.Parse(asset.SerializeJson())!;var imports=d["Imports"]!.AsArray();
 foreach(var ex in d["Exports"]!.AsArray()) {
  int cls=(int)ex!["ClassIndex"]!;if(cls>=0)continue;
  string kind=(string)imports[-cls-1]!["ObjectName"]!;
  if(kind!="PaperSprite"&&kind!="PaperFlipbook")continue;
 if(args.Length>4 && kind!="PaperFlipbook")continue;
  var props=new JsonObject();foreach(var p in ex["Data"]!.AsArray())props[(string)p!["Name"]!]=Value(p);
  var refs=new JsonArray();foreach(var i in imports)refs.Add(new JsonObject{{"name",(string)i!["ObjectName"]!},{"outer",(int)i["OuterIndex"]!}});
  output.WriteLine(new JsonObject{{"path",Path.GetRelativePath(args[0],path).Replace('\\','/')},{"kind",kind},{"name",(string)ex["ObjectName"]!},{"properties",props},{"imports",refs}}.ToJsonString());count++;
 }
 }catch(Exception e){errors.WriteLine(path+"\t"+e.Message);}
 if(count>0 && count%1000==0){output.Flush();Console.WriteLine(count);}
}
Console.WriteLine("Exported records: "+count);
