param([Parameter(Mandatory=$true)][string]$Executable,[Parameter(Mandatory=$true)][string]$Icon)
# Apply to an export template BEFORE Godot appends its embedded game pack.
$ErrorActionPreference='Stop'
Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.ComponentModel;
public static class NativeIconResource {
  delegate bool EnumName(IntPtr module,IntPtr type,IntPtr name,IntPtr param);
  delegate bool EnumLang(IntPtr module,IntPtr type,IntPtr name,ushort lang,IntPtr param);
  [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)] static extern IntPtr LoadLibraryEx(string path,IntPtr file,uint flags);
  [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr module);
  [DllImport("kernel32.dll",EntryPoint="EnumResourceNamesW",SetLastError=true)] static extern bool EnumResourceNames(IntPtr module,IntPtr type,EnumName callback,IntPtr param);
  [DllImport("kernel32.dll",EntryPoint="EnumResourceLanguagesW",SetLastError=true)] static extern bool EnumResourceLanguages(IntPtr module,IntPtr type,IntPtr name,EnumLang callback,IntPtr param);
  [DllImport("kernel32.dll",EntryPoint="BeginUpdateResourceW",CharSet=CharSet.Unicode,SetLastError=true)] static extern IntPtr BeginUpdateResource(string path,bool deleteExisting);
  [DllImport("kernel32.dll",EntryPoint="UpdateResourceW",SetLastError=true)] static extern bool UpdateResource(IntPtr update,IntPtr type,IntPtr name,ushort lang,byte[] data,uint length);
  [DllImport("kernel32.dll",EntryPoint="EndUpdateResourceW",SetLastError=true)] static extern bool EndUpdateResource(IntPtr update,bool discard);
  class Target { public int id; public string name; public ushort lang; }
  static void Check(bool success) { if(!success) throw new Win32Exception(Marshal.GetLastWin32Error()); }
  public static void Apply(string path,string icon) {
    byte[] ico=File.ReadAllBytes(icon);
    if(BitConverter.ToUInt16(ico,2)!=1) throw new Exception("Expected ICO");
    int count=BitConverter.ToUInt16(ico,4);
    var targets=new List<Target>();
    IntPtr module=LoadLibraryEx(path,IntPtr.Zero,2);
    if(module==IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
    try {
      EnumName names=(m,t,n,p)=>{
        long value=n.ToInt64();
        EnumLang langs=(mm,tt,nn,l,pp)=>{ targets.Add(new Target {id=value<=65535?(int)value:0,name=value>65535?Marshal.PtrToStringUni(n):null,lang=l});return true;};
        Check(EnumResourceLanguages(m,t,n,langs,IntPtr.Zero));return true;
      };
      Check(EnumResourceNames(module,new IntPtr(14),names,IntPtr.Zero));
    } finally {FreeLibrary(module);}
    if(targets.Count==0) throw new Exception("No icon group found in template");
    byte[] group=new byte[6+count*14];Array.Copy(ico,0,group,0,6);
    for(int i=0;i<count;i++) {
      Array.Copy(ico,6+i*16,group,6+i*14,12);
      Array.Copy(BitConverter.GetBytes((ushort)(1000+i)),0,group,6+i*14+12,2);
    }
    IntPtr update=BeginUpdateResource(path,false);
    if(update==IntPtr.Zero) throw new Win32Exception(Marshal.GetLastWin32Error());
    bool commit=false;
    try {
      foreach(var target in targets) {
        for(int i=0;i<count;i++) {
          int size=BitConverter.ToInt32(ico,6+i*16+8),offset=BitConverter.ToInt32(ico,6+i*16+12);
          byte[] pixels=new byte[size];Array.Copy(ico,offset,pixels,0,size);
          Check(UpdateResource(update,new IntPtr(3),new IntPtr(1000+i),target.lang,pixels,(uint)size));
        }
        IntPtr name=target.name==null?new IntPtr(target.id):Marshal.StringToHGlobalUni(target.name);
        try {Check(UpdateResource(update,new IntPtr(14),name,target.lang,group,(uint)group.Length));}
        finally {if(target.name!=null) Marshal.FreeHGlobal(name);}
      }
      commit=true;
    } finally {Check(EndUpdateResource(update,!commit));}
    Console.WriteLine("Updated {0} icon group(s), {1} sizes",targets.Count,count);
  }
}
'@
[NativeIconResource]::Apply((Resolve-Path -LiteralPath $Executable).Path,(Resolve-Path -LiteralPath $Icon).Path)
