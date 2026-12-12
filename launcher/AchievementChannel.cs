using System;
using System.IO;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;
using System.Text;
using System.Threading;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Web.Script.Serialization;

// Game-specific events client for Recomp Achievements protocol v1.
// No account, HTTP, memory rules or achievement unlocking logic lives here.
sealed class AchievementChannel : IDisposable {
    public const string Prefix = "MPATROL_ACH ";
    readonly BlockingCollection<string> queue = new BlockingCollection<string>(256);
    readonly Thread worker;
    FileStream pipe;
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern SafeFileHandle CreateFile(string name,uint access,uint share,IntPtr security,uint creation,uint flags,IntPtr template);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern bool WaitNamedPipe(string name,uint timeout);
    volatile bool stopped;
    public readonly bool Enabled;
    readonly Action<Exception> diagnostic;
    public AchievementChannel(Action<Exception> diagnostic = null) {
        this.diagnostic=diagnostic;
        string session=Environment.GetEnvironmentVariable("RL_SESSION") ?? "";
        if(session.StartsWith(@"\\.\pipe\",StringComparison.OrdinalIgnoreCase)) session=session.Substring(9);
        Enabled=session.StartsWith("RecompLauncher-",StringComparison.Ordinal) && session.Length<200 && session.IndexOfAny(new[]{'\\','/','\r','\n'})<0;
        if(!Enabled) return;
        worker=new Thread(()=>Run(session)); worker.IsBackground=true; worker.Start();
    }
    void Send(object message) {
        if(stopped || queue.IsAddingCompleted) return;
        try { if(!queue.TryAdd(new JavaScriptSerializer().Serialize(message))) Stop(); }
        catch(InvalidOperationException) {}
    }
    public void Casual(string reason) { Send(new {t="casual",reason=reason}); }
    public bool Accept(string line) {
        if(!line.StartsWith(Prefix,StringComparison.Ordinal)) return false;
        if(!Enabled || stopped) return true;
        try {
            if(line.Length>4096) {Stop();return true;}
            var data=new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(line.Substring(Prefix.Length));
            string kind=Convert.ToString(data["t"]);
            if(kind=="event" && Convert.ToString(data["name"]).Length<=80) Send(new {t=kind,name=Convert.ToString(data["name"]),frame=Frame(data)});
            else if(kind=="save_loaded") Send(new {t=kind,frame=Frame(data)});
            else if(kind=="casual") Casual(Convert.ToString(data["reason"]).Substring(0,Math.Min(80,Convert.ToString(data["reason"]).Length)));
            else if(kind=="lboard" && Convert.ToInt32(data["id"])==1) Send(new {t=kind,id=1,value=Convert.ToInt32(data["value"]),frame=Frame(data)});
            else if(kind=="presence" && Convert.ToString(data["text"]).Length<=160) Send(new {t=kind,text=Convert.ToString(data["text"])});
            else Stop(); // Fail closed rather than continuing Ranked after malformed game output.
        } catch {Stop();}
        return true;
    }
    static long Frame(Dictionary<string,object> data) {long n=Convert.ToInt64(data["frame"]);if(n<0)throw new FormatException();return n;}
    void Write(StreamWriter writer,string line) {
        var task=writer.WriteLineAsync(line);
        if(!task.Wait(750)) throw new IOException("Channel timeout");
        task=writer.FlushAsync(); if(!task.Wait(750)) throw new IOException("Channel timeout");
    }
    void Run(string session) {
        try {
            // Use the documented Win32 pipe path directly, as the official C SDK does.
            // Framework NamedPipeClientStream can remap the namespace in packaged hosts.
            string path=@"\\.\pipe\"+session;
            SafeFileHandle handle=null;
            for(int attempt=0;attempt<4;attempt++) {
                handle=CreateFile(path,0xc0000000,0,IntPtr.Zero,3,0x40000000,IntPtr.Zero);
                if(!handle.IsInvalid)break;
                int error=Marshal.GetLastWin32Error();handle.Dispose();
                if(error!=231)throw new IOException("Achievement pipe unavailable");
                WaitNamedPipe(path,150);
            }
            if(handle==null || handle.IsInvalid)throw new IOException("Achievement pipe busy");
            pipe=new FileStream(handle,FileAccess.ReadWrite,4096,true);
            var writer=new StreamWriter(pipe,new UTF8Encoding(false),4096,true);
            Write(writer,"{\"t\":\"hello\",\"sdk\":1,\"console\":\"\",\"memory\":false,\"version\":\"1.3.0\"}");
            var reader=new Thread(Read);reader.IsBackground=true;reader.Start();
            foreach(string message in queue.GetConsumingEnumerable()) {if(stopped)break;Write(writer,message);}
        } catch(Exception error) {if(diagnostic!=null)diagnostic(error);} finally {Stop();}
    }
    void Read() {
        try {
            var reader=new StreamReader(pipe,new UTF8Encoding(false,true),false,4096,true);
            var line=new StringBuilder();
            while(!stopped) {
                int ch=reader.Read();if(ch<0)break;
                if(ch!=10) {if(line.Length>=262144)break;line.Append((char)ch);continue;}
                try {
                    var message=new JavaScriptSerializer {MaxJsonLength=262144}.Deserialize<Dictionary<string,object>>(line.ToString());
                    if(Convert.ToString(message["t"])=="list") Send(new {t="list_ok",rules=0,boards=0,presence=false});
                } catch {} line.Clear();
            }
        } catch {} finally {Stop();}
    }
    void Stop() {stopped=true;queue.CompleteAdding();try {if(pipe!=null)pipe.Dispose();}catch {}}
    public void Dispose() {
        queue.CompleteAdding();
        if(worker!=null && !worker.Join(1800)) Stop();
        Stop();
    }
}

