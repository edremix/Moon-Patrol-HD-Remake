using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Collections.Generic;
class RenderAudio {
 [DllImport("kernel32",CharSet=CharSet.Unicode)] static extern IntPtr LoadLibrary(string n);
 [DllImport("kernel32")] static extern IntPtr GetProcAddress(IntPtr h,string n);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Void();
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Setter(IntPtr f);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return:MarshalAs(UnmanagedType.I1)] delegate bool Env(uint c,IntPtr p);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Video(IntPtr p,uint w,uint h,UIntPtr pitch);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate void Sample(short l,short r);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate UIntPtr Batch(IntPtr p,UIntPtr frames);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate short Input(uint port,uint device,uint index,uint id);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] [return:MarshalAs(UnmanagedType.I1)] delegate bool Load(ref Game g);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate IntPtr Memory(uint id);
 [StructLayout(LayoutKind.Sequential)] struct Game {public IntPtr path,data;public UIntPtr size;public IntPtr meta;}
 static IntPtr lib,dir;static List<Delegate> keep=new List<Delegate>();static MemoryStream pcm;static int frame;static string mode;
 static T Get<T>(string n) where T:class {return Marshal.GetDelegateForFunctionPointer(GetProcAddress(lib,n),typeof(T)) as T;}
 static void Set(string n,Delegate d){keep.Add(d);Get<Setter>(n)(Marshal.GetFunctionPointerForDelegate(d));}
 static bool Environment(uint c,IntPtr p){c &= 0xffff;
  if(c==9||c==31||c==30){Marshal.WriteIntPtr(p,dir);return true;}
  if(c==3){Marshal.WriteByte(p,1);return true;}
  if(c==10||c==11||c==18||c==16||c==35||c==37||c==53||c==67||c==69||c==70)return true;
  if(c==17){Marshal.WriteByte(p,0);return true;}
  if(c==15){string key=Marshal.PtrToStringAnsi(Marshal.ReadIntPtr(p));string val=null;
   if(key=="fbneo-allow-patched-romsets")val="enabled";
   if(key=="fbneo-samplerate")val="44100";
   if(val==null)return false;Marshal.WriteIntPtr(p,IntPtr.Size,Marshal.StringToHGlobalAnsi(val));return true;}
  if(c==51)return false;
  if(c==52){Marshal.WriteInt32(p,0);return true;}
  if(c==47){Marshal.WriteInt32(p,3);return true;}
  return false;}
 static UIntPtr Audio(IntPtr p,UIntPtr n){int count=checked((int)n.ToUInt64())*4;byte[] b=new byte[count];Marshal.Copy(p,b,0,count);if(pcm!=null)pcm.Write(b,0,b.Length);return n;}
 static void Wav(string path){byte[] b=pcm.ToArray();using(BinaryWriter w=new BinaryWriter(File.Create(path))){w.Write(System.Text.Encoding.ASCII.GetBytes("RIFF"));w.Write(b.Length+36);w.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));w.Write(16);w.Write((short)1);w.Write((short)2);w.Write(44100);w.Write(176400);w.Write((short)4);w.Write((short)16);w.Write(System.Text.Encoding.ASCII.GetBytes("data"));w.Write(b.Length);w.Write(b);} }
 static void Main(string[] args){lib=LoadLibrary(Path.GetFullPath(args[0]));if(lib==IntPtr.Zero)throw new Exception("DLL load failed");dir=Marshal.StringToHGlobalAnsi(Path.GetFullPath(args[1]));mode=args.Length>3?args[3]:"scan";
  Set("retro_set_environment",new Env(Environment));Set("retro_set_video_refresh",new Video((p,w,h,s)=>{}));Set("retro_set_audio_sample",new Sample((l,r)=>{}));Set("retro_set_audio_sample_batch",new Batch(Audio));Set("retro_set_input_poll",new Void(()=>{}));Set("retro_set_input_state",new Input((port,device,index,id)=>(short)(mode=="game"&&((id==2&&frame>=90&&frame<95)||(id==3&&frame>=150&&frame<155))?1:0)));
  Get<Void>("retro_init")();Game game=new Game();game.path=Marshal.StringToHGlobalAnsi(Path.GetFullPath(args[2]));if(!Get<Load>("retro_load_game")(ref game))throw new Exception("ROM failed");
  var run=Get<Void>("retro_run");var reset=Get<Void>("retro_reset");var mem=Get<Memory>("retro_get_memory_data");
  if(mode=="game"){pcm=new MemoryStream();int prior=0;for(frame=0;frame<3400;frame++){run();IntPtr ram=mem(2);int wp=Marshal.ReadByte(ram,0x1de);if(wp!=prior){Console.Write("frame "+frame+": ");for(int k=0;k<8;k++)Console.Write(Marshal.ReadByte(ram,k)+" ");Console.WriteLine();prior=wp;}}Wav(Path.Combine(args[1],"original-game.wav"));return;}
  int[] commands = mode=="theme" ? new int[] {24} : new int[] {22,23,24,25,26,27,28,29,30,31};
  foreach(int cmd in commands){reset();for(int i=0;i<60;i++)run();IntPtr ram=mem(2);if(ram==IntPtr.Zero)throw new Exception("No RAM");Marshal.WriteByte(ram,0,(byte)cmd);pcm=new MemoryStream();int frames=mode=="theme"?1450:1200;for(frame=0;frame<frames;frame++)run();string name=Path.Combine(args[1],"cmd-"+cmd.ToString("D3")+".wav");Wav(name);byte[] data=pcm.ToArray();long energy=0;for(int j=0;j<data.Length;j+=8)energy+=Math.Abs((int)BitConverter.ToInt16(data,j));Console.WriteLine(cmd+" energy="+energy);pcm=null;}
  Get<Void>("retro_unload_game")();Get<Void>("retro_deinit")();
 }
}


