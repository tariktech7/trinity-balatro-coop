param([string]$SteamDir='C:\Program Files (x86)\Steam\steamapps\common\Balatro',[string]$TestFile='tests/native/run.lua')
$ErrorActionPreference='Stop'
$project=Split-Path $PSScriptRoot -Parent
Set-Location -LiteralPath $project
if (-not (Test-Path -LiteralPath "$SteamDir\lua51.dll")) { throw 'Balatro Lua runtime not found. Supply -SteamDir.' }
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class TrinityLua {
  [DllImport("kernel32", CharSet=CharSet.Unicode, SetLastError=true)] public static extern bool SetDllDirectory(string path);
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern IntPtr luaL_newstate();
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern void luaL_openlibs(IntPtr state);
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern int luaL_loadfile(IntPtr state,string path);
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern int lua_pcall(IntPtr state,int args,int results,int error);
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern IntPtr lua_tolstring(IntPtr state,int index,out UIntPtr len);
  [DllImport("lua51", CallingConvention=CallingConvention.Cdecl)] static extern void lua_close(IntPtr state);
  public static void Run(string path) {
    IntPtr s=luaL_newstate(); if(s==IntPtr.Zero) throw new Exception("Lua allocation failed");
    try {
      luaL_openlibs(s); int rc=luaL_loadfile(s,path); if(rc==0) rc=lua_pcall(s,0,-1,0);
      if(rc!=0) { UIntPtr n; throw new Exception(Marshal.PtrToStringAnsi(lua_tolstring(s,-1,out n))); }
    } finally { lua_close(s); }
  }
}
'@
try {
  [TrinityLua]::SetDllDirectory($SteamDir) | Out-Null
  [TrinityLua]::Run($TestFile)
} finally { [TrinityLua]::SetDllDirectory($null) | Out-Null }
