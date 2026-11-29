using System;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Collections.Generic;
using System.Reflection;
using System.Security.Cryptography;
using System.Windows.Forms;
using System.Drawing;
using System.Diagnostics;
using Microsoft.Win32;

[assembly: AssemblyTitle("Moon Patrol HD Remake Setup")]
[assembly: AssemblyDescription("Moon Patrol HD Remake Arcade PC-Port by edremix")]
[assembly: AssemblyCompany("edremix")]
[assembly: AssemblyProduct("Moon Patrol HD Remake")]
[assembly: AssemblyVersion("1.1.0.0")]
[assembly: AssemblyFileVersion("1.1.0.0")]

static class SetupCore {
    public const string Product = "Moon Patrol HD Remake";
    public const string Credit = "Moon Patrol HD Remake Arcade PC-Port by edremix";
    const string Marker = "edremix.moonpatrol.native.install.v1";
    const string Manifest = "install-manifest.txt";
    const string RegistryPath = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\MoonPatrolHDRemake";
    public static bool IncludesRom {
        get {
return false;
        }
    }
    static string Hash(Stream stream, bool sha1) {
        using (HashAlgorithm algorithm = sha1 ? (HashAlgorithm)SHA1.Create() : SHA256.Create())
            return BitConverter.ToString(algorithm.ComputeHash(stream)).Replace("-", "").ToLowerInvariant();
    }
    static string HashFile(string path) { using (var f = File.OpenRead(path)) return Hash(f, false); }
    static string ResourceText(string name) {
        using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(name)) {
            if (stream == null) throw new IOException("Missing setup resource: " + name);
            using (var reader = new StreamReader(stream)) return reader.ReadToEnd();
        }
    }
    public static void ValidateRom(Stream stream) {
        var expected = ResourceText("rom-manifest.txt").Split(new[]{'\r','\n'}, StringSplitOptions.RemoveEmptyEntries);
        using (var zip = new ZipArchive(stream, ZipArchiveMode.Read, true)) {
            if (zip.Entries.Count > 100 || zip.Entries.Sum(e => e.Length) > 4194304)
                throw new InvalidDataException("The selected ROM archive is too large or has too many entries.");
            var entries = new Dictionary<string, ZipArchiveEntry>(StringComparer.OrdinalIgnoreCase);
            foreach (var entry in zip.Entries) {
                string name = entry.FullName.Replace('\\','/');
                if (name.StartsWith("/") || name.Split('/').Any(p => p == "..") || name.Contains(":"))
                    throw new InvalidDataException("Unsafe path in ROM archive.");
                if (name.EndsWith("/")) continue;
                string basename = name.Split('/').Last();
                if (entries.ContainsKey(basename)) throw new InvalidDataException("Duplicate ROM name: " + basename);
                entries.Add(basename, entry);
            }
            foreach (string line in expected) {
                var fields = line.Split('|'); ZipArchiveEntry entry;
                if (!entries.TryGetValue(fields[2], out entry) || entry.Length != long.Parse(fields[1]))
                    throw new InvalidDataException("Missing or incorrect ROM file: " + fields[2] + ". Select the original mpatrol.zip set used by this build.");
                using (var content = entry.Open())
                    if (Hash(content, true) != fields[0]) throw new InvalidDataException("ROM checksum mismatch: " + fields[2]);
            }
        }
    }
    public static void ValidateRomFile(string path) {
        if (String.IsNullOrWhiteSpace(path) || !File.Exists(path)) throw new IOException("Select your mpatrol.zip ROM archive first.");
        if (new FileInfo(path).Length > 4194304) throw new IOException("The selected ROM archive is too large.");
        using (var stream = File.OpenRead(path)) ValidateRom(stream);
    }
    static string Root(string path) {
        string root = Path.GetFullPath(path).TrimEnd(Path.DirectorySeparatorChar);
        if (root.Length < 8 || root == Path.GetPathRoot(root).TrimEnd('\\')) throw new IOException("Choose a dedicated application folder.");
        for (var d = new DirectoryInfo(root); d != null; d = d.Parent)
            if (d.Exists && (d.Attributes & FileAttributes.ReparsePoint) != 0) throw new IOException("Linked installation folders are not supported.");
        return root;
    }
    static string Inside(string root, string relative) {
        string full = Path.GetFullPath(Path.Combine(root, relative));
        if (Path.IsPathRooted(relative) || !full.StartsWith(root + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase))
            throw new IOException("A package path is outside the installation folder.");
        for (var d = new DirectoryInfo(Path.GetDirectoryName(full)); d != null && d.FullName.Length >= root.Length; d = d.Parent)
            if (d.Exists && (d.Attributes & FileAttributes.ReparsePoint) != 0) throw new IOException("Linked installation folders are not supported.");
        if (File.Exists(full) && (File.GetAttributes(full) & FileAttributes.ReparsePoint) != 0) throw new IOException("Linked files are not supported.");
        return full;
    }
    static Dictionary<string,string> ReadManifest(string root) {
        string path = Inside(root, Manifest);
        if (!File.Exists(path)) return null;
        var lines = File.ReadAllLines(path);
        if (lines.Length == 0 || lines[0] != Marker) throw new IOException("This folder is not a recognized Moon Patrol installation.");
        var result = new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
        foreach (string line in lines.Skip(1)) {
            int separator = line.IndexOf('|');
            if (separator != 64) throw new IOException("Invalid installation manifest.");
            string relative = line.Substring(separator + 1); Inside(root, relative);
            result.Add(relative, line.Substring(0, separator));
        }
        return result;
    }
    static void CleanKnownFiles(string root, IEnumerable<string> names) {
        var directories = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (string name in names) {
            string full = Inside(root, name);
            if (File.Exists(full)) File.Delete(full);
            for (string dir = Path.GetDirectoryName(full); dir.Length > root.Length; dir = Path.GetDirectoryName(dir)) directories.Add(dir);
        }
        foreach (string dir in directories.OrderByDescending(d => d.Length))
            if (Directory.Exists(dir) && !Directory.EnumerateFileSystemEntries(dir).Any()) Directory.Delete(dir, false);
        if (Directory.Exists(root) && !Directory.EnumerateFileSystemEntries(root).Any()) Directory.Delete(root, false);
    }
    static void ImportAssets(string staging,string archive,List<string> staged) {
        string output=Inside(staging,"GameData"),node=Inside(staging,"ImportTools/node.exe"),script=Inside(staging,"ImportTools/import-rom.cjs");
        var start=new ProcessStartInfo(node,"\""+script+"\" \""+Path.GetFullPath(archive)+"\" \""+output+"\"") {UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true,WorkingDirectory=Path.GetDirectoryName(node)};
        var stdout=new StringBuilder();var stderr=new StringBuilder();
        try {
            using(var process=new Process {StartInfo=start}) {
                process.OutputDataReceived+=(s,e)=>{if(e.Data!=null)lock(stdout)stdout.AppendLine(e.Data);};
                process.ErrorDataReceived+=(s,e)=>{if(e.Data!=null)lock(stderr)stderr.AppendLine(e.Data);};
                process.Start();process.BeginOutputReadLine();process.BeginErrorReadLine();
                if(!process.WaitForExit(360000)){process.Kill();process.WaitForExit();throw new IOException("ROM asset generation timed out.");}
                process.WaitForExit();
                if(process.ExitCode!=0)throw new IOException("ROM asset generation failed. "+stderr.ToString());
            }
            if(!File.Exists(Path.Combine(output,"asset-index.json")))throw new IOException("The ROM importer did not generate its asset index.");
        } finally {
            if(Directory.Exists(output))foreach(string file in Directory.GetFiles(output,"*",SearchOption.AllDirectories)) {
                string relative=file.Substring(staging.Length+1).Replace('\\','/');Inside(staging,relative);staged.Add(relative);
            }
            var temporary=staged.Where(n=>n.StartsWith("ImportTools/",StringComparison.OrdinalIgnoreCase)).ToList();
            CleanKnownFiles(staging,temporary);staged.RemoveAll(n=>temporary.Contains(n));
        }
    }
    public static string Install(string destination, string romPath, bool integrateWindows, bool desktopShortcut) {
        string root = Root(destination);
        var old = ReadManifest(root);
        if (Directory.Exists(root) && Directory.EnumerateFileSystemEntries(root).Any() && old == null)
            throw new IOException("Choose an empty folder or an existing installation created by this setup.");
        if (!IncludesRom) ValidateRomFile(romPath);
        string parent = Path.GetDirectoryName(root);
        Directory.CreateDirectory(parent);
        string staging = Root(Path.Combine(parent, ".moonpatrol-stage-" + Guid.NewGuid().ToString("N")));
        string backup = Root(Path.Combine(parent, ".moonpatrol-backup-" + Guid.NewGuid().ToString("N")));
        var staged = new List<string>(); var backedUp = new List<string>(); var written = new List<string>();
        bool hadManifest = File.Exists(Path.Combine(root, Manifest));
        try {
            Directory.CreateDirectory(staging);
            using (var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("payload.zip"))
            using (var zip = new ZipArchive(stream, ZipArchiveMode.Read)) {
                if (IncludesRom) {
                    var rom = zip.GetEntry("ROMs/mpatrol.zip");
                    if (rom == null) throw new IOException("The bundled ROM archive is missing.");
                    using (var check = new MemoryStream()) { using (var input = rom.Open()) input.CopyTo(check); check.Position = 0; ValidateRom(check); }
                }
                foreach (var entry in zip.Entries) {
                    if (entry.FullName.EndsWith("/")) continue;
                    string path = Inside(staging, entry.FullName);
                    if (File.Exists(path)) throw new IOException("Duplicate file in setup payload.");
                    Directory.CreateDirectory(Path.GetDirectoryName(path));
                    using (var input = entry.Open()) using (var output = File.Create(path)) input.CopyTo(output);
                    staged.Add(entry.FullName);
                }
            }
            if (!IncludesRom) {
                ImportAssets(staging,romPath,staged);
                string rom = Inside(staging, "ROMs/mpatrol.zip"); Directory.CreateDirectory(Path.GetDirectoryName(rom));
                File.Copy(romPath, rom); ValidateRomFile(rom); staged.Add("ROMs/mpatrol.zip");
            }
            string index=File.ReadAllText(Inside(staging,"GameData/asset-index.json"));
            string importedHash=System.Text.RegularExpressions.Regex.Match(index,"\"sourceSha256\"\\s*:\\s*\"([a-f0-9]{64})\"").Groups[1].Value;
            if(importedHash!=HashFile(Inside(staging,"ROMs/mpatrol.zip")))throw new IOException("The generated assets do not match the installed ROM archive.");
            var manifest = new List<string> { Marker };
            foreach (string name in staged) manifest.Add(HashFile(Inside(staging, name)) + "|" + name);
            File.WriteAllLines(Path.Combine(staging, Manifest), manifest.ToArray(), new UTF8Encoding(false));
            staged.Add(Manifest);
            Directory.CreateDirectory(root);
            foreach (string name in staged) {
                string target = Inside(root, name);
                if (File.Exists(target)) {
                    if (name != Manifest && (old == null || !old.ContainsKey(name))) throw new IOException("Setup will not overwrite an unrelated file: " + name);
                    string copy = Inside(backup, name); Directory.CreateDirectory(Path.GetDirectoryName(copy)); File.Copy(target, copy); backedUp.Add(name);
                }
                Directory.CreateDirectory(Path.GetDirectoryName(target)); File.Copy(Inside(staging, name), target, true); written.Add(name);
            }
            if (integrateWindows) RegisterWindows(root, desktopShortcut);
            return root;
        } catch {
            foreach (string name in written.AsEnumerable().Reverse()) {
                string target = Inside(root, name);
                if (backedUp.Contains(name)) File.Copy(Inside(backup, name), target, true);
                else if (File.Exists(target)) File.Delete(target);
            }
            if (!hadManifest && File.Exists(Path.Combine(root, Manifest))) File.Delete(Path.Combine(root, Manifest));
            throw;
        } finally {
            if (Directory.Exists(staging)) CleanKnownFiles(staging, staged);
            if (Directory.Exists(backup)) CleanKnownFiles(backup, backedUp);
        }
    }
    static string ShortcutPath(bool desktop) {
        return Path.Combine(Environment.GetFolderPath(desktop ? Environment.SpecialFolder.DesktopDirectory : Environment.SpecialFolder.Programs), Product + ".lnk");
    }
    static void Shortcut(string path, string target, string arguments, string icon) {
        Type type = Type.GetTypeFromProgID("WScript.Shell"); object shell = Activator.CreateInstance(type); object link = null;
        try {
            link = type.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[]{path}); Type t = link.GetType();
            t.InvokeMember("TargetPath", BindingFlags.SetProperty, null, link, new object[]{target});
            t.InvokeMember("Arguments", BindingFlags.SetProperty, null, link, new object[]{arguments});
            t.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, link, new object[]{Path.GetDirectoryName(target)});
            t.InvokeMember("IconLocation", BindingFlags.SetProperty, null, link, new object[]{icon});
            t.InvokeMember("Save", BindingFlags.InvokeMethod, null, link, null);
        } finally {if(link!=null) System.Runtime.InteropServices.Marshal.FinalReleaseComObject(link); System.Runtime.InteropServices.Marshal.FinalReleaseComObject(shell);}
    }
    public static void TestShortcut(string path,string target){Shortcut(path,target,"",target);}
    static bool ShortcutPointsTo(string path,string expected) {
        Type type=Type.GetTypeFromProgID("WScript.Shell");object shell=Activator.CreateInstance(type),link=null;
        try {
            link=type.InvokeMember("CreateShortcut",BindingFlags.InvokeMethod,null,shell,new object[]{path});
            string target=link.GetType().InvokeMember("TargetPath",BindingFlags.GetProperty,null,link,null) as string;
            return String.Equals(target,expected,StringComparison.OrdinalIgnoreCase);
        } finally {if(link!=null)System.Runtime.InteropServices.Marshal.FinalReleaseComObject(link);System.Runtime.InteropServices.Marshal.FinalReleaseComObject(shell);}
    }
    static void RegisterWindows(string root, bool desktop) {
        string exe = Inside(root, "Moon-Patrol.exe"), uninstaller = Inside(root, "Uninstall.exe");
        using (var key = Registry.CurrentUser.CreateSubKey(RegistryPath)) {
            key.SetValue("DisplayName", Product + " 1.1.0"); key.SetValue("DisplayVersion", "1.1.0"); key.SetValue("Publisher", "edremix");
            key.SetValue("InstallLocation", root); key.SetValue("DisplayIcon", exe); key.SetValue("UninstallString", "\"" + uninstaller + "\"");
            key.SetValue("NoModify", 1, RegistryValueKind.DWord); key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
        }
        Shortcut(ShortcutPath(false), exe, "", exe);
        if (desktop) Shortcut(ShortcutPath(true), exe, "", exe);
    }
    public static void Uninstall(string destination, bool integrateWindows) {
        string root = Root(destination); var manifest = ReadManifest(root);
        if (manifest == null) throw new IOException("No recognized installation manifest found.");
        var unchanged = new List<string>();
        foreach (var file in manifest) {string path = Inside(root, file.Key); if (File.Exists(path) && HashFile(path) == file.Value) unchanged.Add(file.Key);}
        // Preserve modified and untracked files, and all saves outside the install folder.
        CleanKnownFiles(root, unchanged);
        if (integrateWindows) {
            using (var key = Registry.CurrentUser.OpenSubKey(RegistryPath)) {
                if (key != null && String.Equals(key.GetValue("InstallLocation") as string, root, StringComparison.OrdinalIgnoreCase)) {
                    foreach (bool desktop in new[]{false,true}) {string shortcut = ShortcutPath(desktop); if(File.Exists(shortcut) && ShortcutPointsTo(shortcut,Inside(root,"Moon-Patrol.exe"))) File.Delete(shortcut);}
                    Registry.CurrentUser.DeleteSubKey(RegistryPath, false);
                }
            }
        }
        CleanKnownFiles(root, new[]{Manifest});
    }
}

sealed class SetupWindow : Form {
    bool busy;
    readonly TextBox destination = new TextBox(), rom = new TextBox();
    readonly Button install = new Button(); readonly CheckBox desktop = new CheckBox(), launch = new CheckBox();
    readonly Label status = new Label(); readonly ProgressBar progress = new ProgressBar();
    public SetupWindow() {
        Text = "Moon Patrol HD Remake Setup 1.1.0"; ClientSize = new Size(700, 530); FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen; Font = new Font("Segoe UI", 10); BackColor = Color.FromArgb(244,246,250);
        Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        var header = new Panel {BackColor = Color.FromArgb(17,27,60), Bounds = new Rectangle(0,0,700,105)}; Controls.Add(header);
        header.Controls.Add(new Label {Text = "Moon Patrol HD Remake", ForeColor = Color.White, Font = new Font("Segoe UI",23,FontStyle.Bold), Bounds = new Rectangle(24,16,650,43)});
        header.Controls.Add(new Label {Text = "Arcade PC-Port by edremix  |  ROM import edition 1.1.0", ForeColor = Color.FromArgb(126,245,232), Bounds = new Rectangle(27,65,650,25)});
        AddLabel(SetupCore.IncludesRom ? "ROM archive included: setup validates and installs mpatrol.zip." : "ROM archive not included: select your original mpatrol.zip to continue.",24,119,650,28);
        AddLabel(SetupCore.IncludesRom?"Prepared original assets included. The game runs natively.":"Original graphics, courses and music are generated from your ROM during setup.",24,149,650,28);
        AddLabel("Installation folder",24,192,620,22);
        destination.SetBounds(24,218,548,29); destination.Text=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs", "Moon Patrol HD Remake"); Controls.Add(destination);
        var folder = new Button {Text="Browse...",Bounds=new Rectangle(581,216,94,31)};
        folder.Click += (s,e)=>{using(var dialog=new FolderBrowserDialog()){dialog.Description="Select a dedicated installation folder";if(dialog.ShowDialog(this)==DialogResult.OK)destination.Text=dialog.SelectedPath;}}; Controls.Add(folder);
        AddLabel(SetupCore.IncludesRom ? "Bundled ROM: verified original mpatrol.zip" : "Original ROM archive (.zip)",24,264,650,23);
        rom.SetBounds(24,290,548,29); rom.ReadOnly = true; rom.Text=SetupCore.IncludesRom?"Included in this installer":""; Controls.Add(rom);
        var browse=new Button {Text="Browse...",Bounds=new Rectangle(581,288,94,31),Enabled=!SetupCore.IncludesRom};
        browse.Click+=(s,e)=>{using(var dialog=new OpenFileDialog()){dialog.Filter="Moon Patrol ROM archive (*.zip)|*.zip";dialog.Title="Locate your original mpatrol.zip";if(dialog.ShowDialog(this)==DialogResult.OK)rom.Text=dialog.FileName;}};Controls.Add(browse);
        desktop.Text="Create a desktop shortcut"; desktop.Checked=true;desktop.SetBounds(24,341,350,26);Controls.Add(desktop);
        launch.Text="Launch the game after setup";launch.SetBounds(24,372,350,26);Controls.Add(launch);
        status.SetBounds(24,410,650,28);status.Text="Installs for your Windows user. No administrator account required.";Controls.Add(status);
        progress.SetBounds(24,445,650,12);progress.Visible=false;Controls.Add(progress);
        install.Text="Install";install.SetBounds(475,478,95,33);install.Click+=InstallClicked;Controls.Add(install);
        var cancel=new Button {Text="Close",Bounds=new Rectangle(580,478,95,33)};cancel.Click+=(s,e)=>Close();Controls.Add(cancel);
    }
    void AddLabel(string text,int x,int y,int w,int h){Controls.Add(new Label {Text=text,Bounds=new Rectangle(x,y,w,h)});}
    public void PreviewPath(){destination.Text=@"%LOCALAPPDATA%\Programs\Moon Patrol HD Remake";destination.SelectionLength=0;destination.SelectionStart=0;}
    protected override void OnFormClosing(FormClosingEventArgs e){if(busy)e.Cancel=true;base.OnFormClosing(e);}
    async void InstallClicked(object sender,EventArgs e) {
        string folder=destination.Text,archive=rom.Text; bool makeDesktop=desktop.Checked, run=launch.Checked;
        busy=true;foreach(Control c in Controls)c.Enabled=false;progress.Visible=true;progress.Style=ProgressBarStyle.Marquee;status.Text=SetupCore.IncludesRom?"Validating and installing...":"Importing ROM graphics, courses and music. Please wait...";
        try {
            string installed=await System.Threading.Tasks.Task.Run(()=>SetupCore.Install(folder,archive,true,makeDesktop));
            status.Text="Installation complete. Your save states have not been changed.";
            MessageBox.Show(this,"Installation complete.\n\n"+SetupCore.Credit,"Setup complete",MessageBoxButtons.OK,MessageBoxIcon.Information);
            if(run)Process.Start(new ProcessStartInfo(Path.Combine(installed,"Moon-Patrol.exe")){WorkingDirectory=installed,UseShellExecute=true});
            busy=false;Close();
        } catch(Exception error){status.Text="Installation was not completed.";MessageBox.Show(this,error.Message,"Setup could not continue",MessageBoxButtons.OK,MessageBoxIcon.Error);}
        finally {busy=false;if(!IsDisposed){foreach(Control c in Controls)c.Enabled=true;progress.Visible=false;}}
    }
}

static class Program {
    [STAThread] static int Main(string[] args) {
        System.Threading.Thread.CurrentThread.CurrentCulture=System.Globalization.CultureInfo.GetCultureInfo("en-US");
        System.Threading.Thread.CurrentThread.CurrentUICulture=System.Globalization.CultureInfo.GetCultureInfo("en-US");
        try {
            if(args.Length>0 && args[0]=="--cleanup") {
                string root=Path.GetFullPath(args[1]);
                if(Path.GetDirectoryName(Application.ExecutablePath).Equals(root,StringComparison.OrdinalIgnoreCase))throw new IOException("Cleanup helper must run outside the installation.");
                try {var process=Process.GetProcessById(int.Parse(args[2]));if(!process.WaitForExit(15000))throw new IOException("The uninstaller is still running.");}catch(ArgumentException){}
                SetupCore.Uninstall(root,true);return 0;
            }
            if(args.Length>0 && args[0]=="--test-rom"){SetupCore.ValidateRomFile(args[1]);Console.WriteLine("ROM validation passed");return 0;}
            if(args.Length>0 && args[0]=="--test-install"){Console.WriteLine(SetupCore.Install(args[1],args.Length>2?args[2]:"",false,false));return 0;}
            if(args.Length>0 && args[0]=="--test-uninstall"){SetupCore.Uninstall(args[1],false);Console.WriteLine("Uninstall passed");return 0;}
            if(args.Length>0 && args[0]=="--test-shortcut"){SetupCore.TestShortcut(args[1],args[2]);Console.WriteLine("Shortcut created");return 0;}
            Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
#if UNINSTALLER
            string directory=Path.GetDirectoryName(Application.ExecutablePath);
            if(MessageBox.Show("Uninstall Moon Patrol HD Remake?\n\nSave states and modified or untracked files will be kept.","Uninstall",MessageBoxButtons.YesNo,MessageBoxIcon.Question)!=DialogResult.Yes)return 0;
            string helper=Path.Combine(Path.GetTempPath(),"MoonPatrol-Uninstall-"+Guid.NewGuid().ToString("N")+".exe");File.Copy(Application.ExecutablePath,helper);
            Process.Start(new ProcessStartInfo(helper,"--cleanup \""+directory+"\" "+Process.GetCurrentProcess().Id){UseShellExecute=false,CreateNoWindow=true});return 0;
#else
            using(var form=new SetupWindow()) {
                if(args.Length>0 && args[0]=="--preview"){form.PreviewPath();form.Show();Application.DoEvents();using(var image=new Bitmap(form.Width,form.Height)){form.DrawToBitmap(image,new Rectangle(0,0,form.Width,form.Height));image.Save(args[1]);}return 0;}
                Application.Run(form);
            }
            return 0;
#endif
        }catch(Exception error){Console.Error.WriteLine(error.Message);if(args.Length==0)MessageBox.Show(error.Message,"Setup error",MessageBoxButtons.OK,MessageBoxIcon.Error);return 1;}
    }
}

