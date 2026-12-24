using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Diagnostics;
using System.Security.Cryptography;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Windows.Forms;
[assembly:System.Reflection.AssemblyTitle("Moon Patrol HD — Setup and Play")]
[assembly:System.Reflection.AssemblyDescription("Offline ROM validation, native game startup and optional local Recomp Achievements integration.")]

// One stable entry point for preparation and play. Never downloads or updates itself.
static class MoonPatrol {
    static readonly string Install = AppDomain.CurrentDomain.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar);
    static readonly JavaScriptSerializer Json = new JavaScriptSerializer { MaxJsonLength = 8388608 };
    static string Data, Cache;
    static bool Managed;
    static string Hash(string file) { using(var stream=File.OpenRead(file)) using(var hash=SHA256.Create()) return BitConverter.ToString(hash.ComputeHash(stream)).Replace("-", "").ToLowerInvariant(); }
    static string Quote(string value) {
        // Windows CommandLineToArgvW quoting, including backslashes before quotes/end.
        var text=new StringBuilder("\""); int slashes=0;
        foreach(char c in value) { if(c=='\\') { slashes++; continue; } if(c=='"') text.Append('\\',slashes*2+1); else text.Append('\\',slashes); text.Append(c); slashes=0; }
        return text.Append('\\',slashes*2).Append('"').ToString();
    }
    public static Action<string> ProgressChanged;
    static void Progress(string message) { Console.WriteLine(message); Console.Out.Flush(); var handler=ProgressChanged; if(handler!=null) handler(message); }
    static string Child(string root,string relative) {
        string full=Path.GetFullPath(Path.Combine(root,relative));
        if(!full.StartsWith(Path.GetFullPath(root).TrimEnd('\\','/')+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase)) throw new IOException("Unsafe data path.");
        return full;
    }
    static void RemoveScratch(string path) {
        path=Child(Cache,Path.GetFileName(path));
        if(!Directory.Exists(path)) return;
        CheckLinks(path);
        Directory.Delete(path,true);
    }
    static void CheckLinks(string path) {
        if((File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0) throw new IOException("Use a regular data folder, not a linked preparation folder.");
        foreach(string entry in Directory.GetFileSystemEntries(path)) {
            if((File.GetAttributes(entry)&FileAttributes.ReparsePoint)!=0) throw new IOException("Linked preparation file refused.");
            if(Directory.Exists(entry)) CheckLinks(entry);
        }
    }
    static ProcessStartInfo ProcessInfo(string program,IEnumerable<string> args,bool capture,bool showWindow=false) {
        var info=new ProcessStartInfo(program,string.Join(" ",args.Select(Quote))) { UseShellExecute=false, CreateNoWindow=!showWindow, WindowStyle=showWindow?ProcessWindowStyle.Normal:ProcessWindowStyle.Hidden, WorkingDirectory=Install, RedirectStandardOutput=capture, RedirectStandardError=capture };
        if(capture) {info.StandardOutputEncoding=Encoding.UTF8; info.StandardErrorEncoding=Encoding.UTF8;}
        if(Managed) {
            // Godot initializes user:// before scripts run. Contain even those engine files.
            info.EnvironmentVariables["APPDATA"]=Child(Cache,"profile");
            info.EnvironmentVariables["LOCALAPPDATA"]=Child(Cache,"local");
            info.EnvironmentVariables["RECOMPLAUNCHER_DATA"]=Data;
        }
        return info;
    }
    static string Fingerprint() {
        string[] names={"import-rom.cjs","decode-assets.cjs","extract-original-course.cjs","rom-manifest.txt","RenderAudio.exe","fbneo_libretro.dll"};
        using(var hash=SHA256.Create()) return BitConverter.ToString(hash.ComputeHash(Encoding.UTF8.GetBytes("mpatrol-content-v1\n"+string.Join("\n",names.Select(n=>n+":"+Hash(Path.Combine(Install,"ImportTools",n))))))).Replace("-","").ToLowerInvariant();
    }
    static Dictionary<string,object> ReadJson(string path) { return Json.Deserialize<Dictionary<string,object>>(File.ReadAllText(path,Encoding.UTF8)); }
    static bool Complete(string folder) {
        try {
            var index=ReadJson(Path.Combine(folder,"asset-index.json"));
            var files=(System.Collections.IEnumerable)index["files"]; int count=0;
            var required=new HashSet<string>(new[]{"original_course.json","sprites.png","tiles.png","background0.png","background1.png","background2.png","music/main_theme.wav","music/game_start.wav","music/stage_clear.wav","music/course_clear.wav","music/game_over.wav","music/life_lost.wav"});
            foreach(Dictionary<string,object> entry in files) {
                string name=(string)entry["name"],file=Child(folder,name.Replace('/',Path.DirectorySeparatorChar));
                if(!File.Exists(file)||new FileInfo(file).Length!=Convert.ToInt64(entry["bytes"])||Hash(file)!=(string)entry["sha256"]) return false;
                required.Remove(name); count++;
            }
            return count==12&&required.Count==0;
        } catch { return false; }
    }
    static void Recover() {
        Directory.CreateDirectory(Cache);
        CheckLinks(Cache);
        string live=Path.Combine(Data,"GameData"),old=Child(Cache,"previous-content");
        if(!Directory.Exists(live)&&Directory.Exists(old)) Directory.Move(old,live);
        RemoveScratch(Child(Cache,"prepare-staging"));
        if(Directory.Exists(live)) RemoveScratch(old);
        // No lock survives a cancelled run. A second active preparation is refused by the OS lock.
    }
    static int Prepare(string game) {
        Directory.CreateDirectory(Data); Directory.CreateDirectory(Cache);
        using(var ownership=new FileStream(Child(Cache,"prepare.lock"),FileMode.OpenOrCreate,FileAccess.ReadWrite,FileShare.None)) {
            Recover();
            string version=Fingerprint(),live=Path.Combine(Data,"GameData"),done=Path.Combine(Data,"prepare.done.json"),retained=Path.Combine(Data,"ROMs","mpatrol.zip");
            if(!string.IsNullOrEmpty(game)&&!File.Exists(game)) {Progress("wrong-input game The selected ROM ZIP is missing or unreadable. Choose it again.");return 2;}
            if(File.Exists(done)&&Complete(live)) {
                try {
                    var previous=ReadJson(done);
                    if((string)previous["version"]==version&&(string)previous["source"]==(string)ReadJson(Path.Combine(live,"asset-index.json"))["sourceSha256"]&&(string.IsNullOrEmpty(game)||Hash(game)==(string)previous["source"])) {
                        Progress("progress 1 Already built"); return 0;
                    }
                } catch { /* A truncated marker is an interrupted run, not a permanent failure. */ }
            }
            if(string.IsNullOrEmpty(game)) game=retained;
            if(!File.Exists(game)) { Progress("wrong-input game Choose your own original Irem mpatrol.zip; no retained ROM is available."); return 2; }
            File.Delete(done); // A cancelled or failed build must never look complete.
            string stage=Child(Cache,"prepare-staging"),generated=Path.Combine(stage,"GameData");
            Directory.CreateDirectory(stage);
            // Copy before import so a source on a portal, removable drive or network can disappear later.
            string copy=Path.Combine(stage,"mpatrol.zip"); File.Copy(game,copy,true);
            Progress("progress 0.05 Verifying your ROM and decoding graphics and courses");
            var info=ProcessInfo(Path.Combine(Install,"ImportTools","node.exe"),new[]{Path.Combine(Install,"ImportTools","import-rom.cjs"),copy,generated},true);
            info.EnvironmentVariables["MPATROL_IMPORT_TMP"]=Path.Combine(stage,"scratch");
            info.EnvironmentVariables["TEMP"]=stage; info.EnvironmentVariables["TMP"]=stage; info.EnvironmentVariables["TMPDIR"]=stage;
            var lines=new List<string>();
            using(var process=new Process {StartInfo=info}) {
                process.OutputDataReceived+=(s,e)=>{if(e.Data!=null) lock(lines) {lines.Add(e.Data); if(e.Data.StartsWith("Decoded")) Progress("progress 0.25 Rendering original music from your ROM");}};
                process.ErrorDataReceived+=(s,e)=>{if(e.Data!=null) lock(lines) lines.Add(e.Data);};
                process.Start(); process.BeginOutputReadLine(); process.BeginErrorReadLine(); process.WaitForExit(); process.WaitForExit();
                if(process.ExitCode!=0) {
                    string reason; lock(lines) reason=string.Join("\n",lines.TakeLastCompat(8));
                    if(string.IsNullOrWhiteSpace(reason)) reason="Import helper stopped with exit code "+process.ExitCode+" without reporting a cause.";
                    try { string logDir=Path.Combine(Data,"logs"); Directory.CreateDirectory(logDir); File.WriteAllText(Path.Combine(logDir,"import.log"),reason+Environment.NewLine,new UTF8Encoding(false)); } catch {}
                    bool wrong=reason.Contains("ROM checksum mismatch")||reason.Contains("ROM ZIP")||reason.Contains("ROM entry")||reason.Contains("ROM archive")||reason.Contains("ZIP directory");
                    Progress((wrong?"wrong-input game ":"")+reason); return wrong?2:3;
                }
            }
            if(!Complete(generated)) { Progress("Imported content is incomplete. Check free disk space and run Set Up again."); return 3; }
            Progress("progress 0.95 Committing verified content");
            Directory.CreateDirectory(Path.GetDirectoryName(retained));
            File.Copy(copy,retained,true);
            string old=Child(Cache,"previous-content");
            if(Directory.Exists(live)) Directory.Move(live,old);
            Directory.Move(generated,live);
            File.WriteAllText(done+".tmp",Json.Serialize(new Dictionary<string,object>{{"version",version},{"source",Hash(copy)}}),new UTF8Encoding(false));
            File.Move(done+".tmp",done);
            Directory.CreateDirectory(Path.Combine(Data,"states"));
            RemoveScratch(stage); RemoveScratch(old);
            Progress("progress 1 Ready to play"); return 0;
        }
    }
    static IEnumerable<T> TakeLastCompat<T>(this IEnumerable<T> values,int count) { var list=values.ToList(); return list.Skip(Math.Max(0,list.Count-count)); }
    [STAThread] static int Main(string[] args) {
        try {Console.SetOut(new StreamWriter(Console.OpenStandardOutput(),new UTF8Encoding(false)) {AutoFlush=true});} catch {}
        bool prepare=args.Contains("--prepare");
        try {
            string requested=Environment.GetEnvironmentVariable("RECOMPLAUNCHER_DATA");
            Managed=!string.IsNullOrEmpty(requested)||File.Exists(Path.Combine(Install,"portable.txt"));
            Data=!string.IsNullOrEmpty(requested)?Path.GetFullPath(requested):Managed?Path.Combine(Install,"recompdata"):Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),"Godot","app_userdata","Moon Patrol – Native Remake");
            Cache=Path.Combine(Data,"cache");
            string game=null,mode="auto"; var forwarded=new List<string>(); var engine=new List<string>();
            for(int i=0;i<args.Length;i++) {
                string arg=args[i];
                if(arg=="--prepare") continue;
                if(arg=="--headless") {engine.Add(arg);continue;}
                if(arg=="--quit-after"&&i+1<args.Length) {engine.Add(arg);engine.Add(args[++i]);continue;}
                if(arg.StartsWith("--game=")) game=arg.Substring(7);
                else if(arg=="--game"&&i+1<args.Length) game=args[++i];
                else if(arg.StartsWith("--window-mode=")) mode=arg.Substring(14);
                else forwarded.Add(arg);
            }
            if(mode!="auto"&&mode!="windowed"&&mode!="fullscreen") throw new ArgumentException("Window mode must be auto, windowed or fullscreen.");
            BundledIntegrity.Verify(Install);
            if(prepare) return Prepare(game);
            if(!args.Contains("--launch-now")) {
                Application.EnableVisualStyles(); Application.SetCompatibleTextRenderingDefault(false);
                var ui=new LauncherForm(Data,Directory.Exists(Path.Combine(Data,"GameData")),args,Prepare);
                ProgressChanged=ui.ReportProgress;
                Application.Run(ui);
                ProgressChanged=null;
                if(!ui.StartRequested) return 0;
                ui.SaveSettings();
                if(!string.IsNullOrEmpty(ui.SelectedRom)) game=ui.SelectedRom;
                mode=ui.SelectedWindowMode;
                args=args.Where(a=>!a.StartsWith("--graphics=")&&!a.StartsWith("--sound=")&&!a.StartsWith("--window-mode=")).ToArray();
            }
            string generated=Path.Combine(Data,"GameData");
            if(!string.IsNullOrEmpty(game)||!Directory.Exists(generated)) {
                if(string.IsNullOrEmpty(game)&&!Managed) {
                    using(var picker=new OpenFileDialog {Title="Select your own original Irem mpatrol.zip",Filter="ROM ZIP (*.zip)|*.zip",CheckFileExists=true}) {if(picker.ShowDialog()!=DialogResult.OK) return 0; game=picker.FileName;}
                }
                int result=Prepare(game); if(result!=0) return result;
            }
            Directory.CreateDirectory(Cache); Directory.CreateDirectory(Path.Combine(Data,"logs"));
            if(Managed) Directory.CreateDirectory(Child(Cache,Path.Combine("profile","Godot","app_userdata","Moon Patrol – Native Remake","logs")));
            string log=Path.Combine(Data,"logs","game.log");
            if(File.Exists(log)) File.Copy(log,Path.Combine(Data,"logs","previous.log"),true);
            var runtime=new List<string>{"--log-file",log};
            runtime.AddRange(engine);
            if(mode=="fullscreen"||(mode=="auto"&&Environment.GetEnvironmentVariable("RECOMPLAUNCHER_MODE")=="bigpicture")) runtime.Add("--fullscreen");
            else if(mode=="windowed") runtime.Add("--windowed");
            runtime.Add("--"); runtime.Add("--data-dir="+generated); runtime.AddRange(forwarded);
            using(var channel=new AchievementChannel()) {
                // Godot needs a normal visible window. The hidden process setting is
                // only for import helpers; applying it here can leave the game hidden
                // behind RecompLauncher even though its process is still running.
                var info=ProcessInfo(Path.Combine(Install,"Runtime","Moon-Patrol-Game.exe"),runtime,channel.Enabled,true);
                if(channel.Enabled) {
                    info.EnvironmentVariables["MPATROL_ACH_EVENTS"]="1";
                    if(forwarded.Any(a=>a.Contains("test")||a.Contains("preview")||a.StartsWith("--section")||a.StartsWith("--distance"))) channel.Casual("debug");
                }
                using(var process=new Process {StartInfo=info}) {
                    if(channel.Enabled) {
                        process.OutputDataReceived+=(sender,e)=>{if(e.Data!=null && !channel.Accept(e.Data)) Console.WriteLine(e.Data);};
                        process.ErrorDataReceived+=(sender,e)=>{if(e.Data!=null) Console.Error.WriteLine(e.Data);};
                    }
                    process.Start();
                    if(channel.Enabled) {process.BeginOutputReadLine();process.BeginErrorReadLine();}
                    process.WaitForExit(); return process.ExitCode;
                }
            }
        } catch(Exception error) {
            Progress("Moon Patrol could not continue: "+error.Message+" Close other preparation runs, check free space, and try Set Up again.");
            if(!prepare&&!Managed) MessageBox.Show(error.Message,"Moon Patrol HD",MessageBoxButtons.OK,MessageBoxIcon.Error);
            return 3;
        }
    }
}
