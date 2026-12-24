using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Collections.Generic;
using System.Security.Cryptography;
[assembly:System.Reflection.AssemblyTitle("Moon Patrol HD — Offline Audio Importer")]
[assembly:System.Reflection.AssemblyDescription("Renders music from the user's verified ROM with the bundled checksum-pinned FBNeo core. Offline setup tool; no game-time emulation.")]
// Fixed libretro ABI. No arbitrary library path or dynamically selected exports.
class RenderAudio {
 const string Core="fbneo_libretro.dll";
 const string CoreSha256="1ec650d32344973db577b9559a66d51ddf98f47bb4b4621b66c8629d9bac091f";
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return:MarshalAs(UnmanagedType.I1)] delegate bool Env(uint c,IntPtr p);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Void();
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Video(IntPtr p,uint w,uint h,UIntPtr pitch);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Sample(short l,short r);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate UIntPtr Batch(IntPtr p,UIntPtr frames);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate short Input(uint port,uint device,uint index,uint id);
 [StructLayout(LayoutKind.Sequential)] struct Game {public IntPtr path,data;public UIntPtr size;public IntPtr meta;}
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_environment(Env callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_video_refresh(Video callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_audio_sample(Sample callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_audio_sample_batch(Batch callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_input_poll(Void callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_set_input_state(Input callback);
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_init();
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_deinit();
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_unload_game();
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_run();
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] static extern void retro_reset();
 [DllImport(Core,CallingConvention=CallingConvention.Cdecl)] [return:MarshalAs(UnmanagedType.I1)] static extern bool retro_load_game(ref Game game);
 static IntPtr dir;
 static int inputFrame;
 static List<Delegate> keep=new List<Delegate>();
 static List<IntPtr> allocations=new List<IntPtr>();
 static MemoryStream pcm;
 static IntPtr Allocate(string value){var ptr=Marshal.StringToHGlobalAnsi(value);allocations.Add(ptr);return ptr;}
 static bool Environment(uint c,IntPtr p){c &= 0xffff;
  if(c==9||c==31||c==30){Marshal.WriteIntPtr(p,dir);return true;}
  if(c==3){Marshal.WriteByte(p,1);return true;}
  if(c==10||c==11||c==18||c==16||c==35||c==37||c==53||c==67||c==69||c==70)return true;
  if(c==17){Marshal.WriteByte(p,0);return true;}
  if(c==15){string key=Marshal.PtrToStringAnsi(Marshal.ReadIntPtr(p));string val=null;
   if(key=="fbneo-allow-patched-romsets")val="enabled";
   if(key=="fbneo-samplerate")val="44100";
   if(val==null)return false;Marshal.WriteIntPtr(p,IntPtr.Size,Allocate(val));return true;}
  if(c==51)return false;
  if(c==52){Marshal.WriteInt32(p,0);return true;}
  if(c==47){Marshal.WriteInt32(p,3);return true;}
  return false;}
 static UIntPtr Audio(IntPtr p,UIntPtr n){int count=checked((int)n.ToUInt64())*4;byte[] b=new byte[count];Marshal.Copy(p,b,0,count);if(pcm!=null)pcm.Write(b,0,b.Length);return n;}
 static short InputState(uint port,uint device,uint index,uint id){if(port!=0||device!=1)return 0;if(id==2&&inputFrame>=60&&inputFrame<66)return 1;if(id==3&&inputFrame>=90&&inputFrame<102)return 1;return 0;}
 static void Wav(string path){byte[] b=pcm.ToArray();using(BinaryWriter w=new BinaryWriter(File.Create(path))){w.Write(System.Text.Encoding.ASCII.GetBytes("RIFF"));w.Write(b.Length+36);w.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));w.Write(16);w.Write((short)1);w.Write((short)2);w.Write(44100);w.Write(176400);w.Write((short)4);w.Write((short)16);w.Write(System.Text.Encoding.ASCII.GetBytes("data"));w.Write(b.Length);w.Write(b);} }
 static int Main(string[] args) {
  bool initialized=false,loaded=false;
  try {
   if(args.Length!=5)throw new ArgumentException("Usage: RenderAudio BUNDLED_CORE OUTPUT_DIRECTORY COMMAND_ROM COMMAND FRAMES");
   string bundled=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,Core);
   if(!string.Equals(Path.GetFullPath(args[0]),bundled,StringComparison.OrdinalIgnoreCase))throw new ArgumentException("Only the bundled FBNeo core is accepted.");
   string output=Path.GetFullPath(args[1]),rom=Path.GetFullPath(args[2]);
   if(output.Length>220)throw new IOException("Import scratch path is too long for the audio core. Choose a shorter RecompLauncher data directory.");
   if(output.TrimEnd('\\','/')==Path.GetPathRoot(output).TrimEnd('\\','/'))throw new ArgumentException("Choose a scratch directory, not a drive root.");
   if(!string.Equals(Path.GetDirectoryName(rom),output,StringComparison.OrdinalIgnoreCase)||!File.Exists(rom))throw new ArgumentException("Verified ROM must be inside the scratch directory.");
   // Hold the checked core read-only through rendering to prevent replacement.
   using(var core=new FileStream(bundled,FileMode.Open,FileAccess.Read,FileShare.Read)) {
    string digest;using(var sha=SHA256.Create())digest=BitConverter.ToString(sha.ComputeHash(core)).Replace("-","").ToLowerInvariant();
    if(digest!=CoreSha256)throw new IOException("FBNeo core checksum mismatch. Restore the original package.");
    Directory.CreateDirectory(output);dir=Allocate(output);
    inputFrame=0;
    Env environment=new Env(Environment);Video video=new Video((p,w,h,s)=>{});Sample sample=new Sample((l,r)=>{});Batch batch=new Batch(Audio);Void poll=new Void(()=>inputFrame++);Input input=new Input(InputState);
    keep.AddRange(new Delegate[]{environment,video,sample,batch,poll,input});
    retro_set_environment(environment);retro_set_video_refresh(video);retro_set_audio_sample(sample);retro_set_audio_sample_batch(batch);retro_set_input_poll(poll);retro_set_input_state(input);
    retro_init();initialized=true;
    Game game=new Game();game.path=Allocate(rom);loaded=retro_load_game(ref game);if(!loaded)throw new IOException("Verified ROM could not be loaded.");
    int command=int.Parse(args[3],System.Globalization.CultureInfo.InvariantCulture);
    int frames=int.Parse(args[4],System.Globalization.CultureInfo.InvariantCulture);
    if(command<22||command>31||frames<1||frames>2000)throw new ArgumentException("Unsupported audio command or render length.");
    for(int tick=0;tick<60;tick++)retro_run();
    using(pcm=new MemoryStream()) {
     for(int tick=0;tick<frames;tick++)retro_run();
     Wav(Path.Combine(output,"cmd-"+command.ToString("D3")+"-"+frames.ToString(System.Globalization.CultureInfo.InvariantCulture)+".wav"));Console.WriteLine("Rendered music command "+command);
    }
    pcm=null;
    retro_unload_game();loaded=false;retro_deinit();initialized=false;
   }
   return 0;
  } catch(Exception error) {Console.Error.WriteLine("Audio import failed: "+error.Message);return 2;}
  finally {
   if(loaded)retro_unload_game();if(initialized)retro_deinit();
   foreach(IntPtr pointer in allocations)Marshal.FreeHGlobal(pointer);allocations.Clear();keep.Clear();
  }
 }
}
