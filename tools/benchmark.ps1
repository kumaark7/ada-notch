param(
    [Parameter(Mandatory)][string]$Binary,
    [ValidateSet('Ada','FalseLight')][string]$Product='FalseLight',
    [ValidateSet('matched','eco','balanced','full')][string]$Profile='matched',
    [Parameter(Mandatory)][string]$GpuProbe,
    [int]$Launches=5,
    [int]$Samples=30,
    [int]$RepeatedTransitions=0,
    [switch]$IdleOnly,
    [string]$OnlyFeature
)
$ErrorActionPreference='Stop'
$code=@'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class NotchPerf {
    delegate bool EnumProc(IntPtr h,IntPtr x);
    [DllImport("user32")] static extern bool EnumWindows(EnumProc cb,IntPtr x);
    [DllImport("user32",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,StringBuilder name,int len);
    [DllImport("user32")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
    [DllImport("user32")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
    [StructLayout(LayoutKind.Sequential)] struct Rect { public int L,T,R,B; }
    [DllImport("user32")] static extern int GetWindowRgnBox(IntPtr h,out Rect r);
    [DllImport("user32")] public static extern uint GetGuiResources(IntPtr h,uint type);
    [StructLayout(LayoutKind.Sequential)] public struct Io { public ulong Read,Write,Other,ReadBytes,WriteBytes,OtherBytes; }
    [DllImport("kernel32")] public static extern bool GetProcessIoCounters(IntPtr h,out Io io);
    [DllImport(@"__GPU__",CallingConvention=CallingConvention.Cdecl)] public static extern int sample_gpu(IntPtr h,long[] a,int n);
    [DllImport(@"__GPU__",CallingConvention=CallingConvention.Cdecl)] public static extern int sample_memory(IntPtr h,long[] a,int n);
    [DllImport("ntdll")] static extern int NtQuerySystemInformation(int k,IntPtr b,int n,out int needed);
    public static int Width(IntPtr h) { Rect r; return GetWindowRgnBox(h,out r)>0 ? r.R-r.L : 0; }
    public static IntPtr Window(uint pid,string type) {
        IntPtr found=IntPtr.Zero;
        EnumWindows((h,x)=>{
            uint p; GetWindowThreadProcessId(h,out p);
            if(p!=pid || !IsWindowVisible(h)) return true;
            var s=new StringBuilder(64); GetClassName(h,s,s.Capacity);
            if(s.ToString()!=type) return true;
            found=h; return false;
        },IntPtr.Zero);
        return found;
    }
    // x64 SYSTEM_PROCESS_INFORMATION and SYSTEM_THREAD_INFORMATION layout.
    public static long Switches(uint pid) {
        if(IntPtr.Size!=8) return -1;
        for(int length=1048576;length<=16777216;length*=2) {
            IntPtr block=Marshal.AllocHGlobal(length);
            try {
                int needed;
                int status=NtQuerySystemInformation(5,block,length,out needed);
                if(status==unchecked((int)0xc0000004)) continue;
                if(status<0 || needed<256 || needed>length) return -1;
                for(int offset=0;offset<=needed-256;) {
                    var item=IntPtr.Add(block,offset);
                    int next=Marshal.ReadInt32(item);
                    if(Marshal.ReadInt64(item,80)==pid) {
                        int count=Marshal.ReadInt32(item,4);
                        if(count<0 || 256L+count*80L>(next>0 ? next : needed-offset)) return -1;
                        long sum=0;
                        for(int i=0;i<count;i++) sum+=(uint)Marshal.ReadInt32(item,256+i*80+64);
                        return sum;
                    }
                    if(next<256 || next>needed-offset) return -1;
                    offset+=next;
                }
                return -1;
            } finally { Marshal.FreeHGlobal(block); }
        }
        return -1;
    }
}
'@
if (!('NotchPerf' -as [type])) {
    Add-Type ($code.Replace('__GPU__',(Resolve-Path -LiteralPath $GpuProbe).Path.Replace('"','""')))
}
$base=Join-Path ([IO.Path]::GetTempPath()) ('NotchPerf-'+[guid]::NewGuid().ToString('n'))
$roaming=Join-Path $base Roaming
$profileDir=Join-Path $roaming $Product
$local=Join-Path $base Local
New-Item -ItemType Directory -Path $profileDir,$local -Force | Out-Null
$lines=@('updates=0','background=translucent')
if ($OnlyFeature) {
    $ids='media','shelf','todo','clipboard','calendar','focus','reminders','weather','football','system','claude','notifications','privacy','games'
    if ($OnlyFeature -ne 'none' -and $OnlyFeature -notin $ids) { throw 'Unknown feature for attribution.' }
    $off=($ids | Where-Object {$_ -ne $OnlyFeature}) -join ','
    $lines+=@("performance_profile=$Profile",'mascot=0',"disabled=$off")
} elseif ($Profile -eq 'matched') {
    $lines+=@('mascot=0','disabled=clipboard,weather,football,notifications,privacy,media,games')
} else {
    $lines+="performance_profile=$Profile"
}
Set-Content -LiteralPath (Join-Path $profileDir 'settings.txt') -Value $lines -Encoding ascii
$exe=Join-Path $base "$Product.exe"
Copy-Item -LiteralPath $Binary -Destination $exe
$si=[Diagnostics.ProcessStartInfo]::new($exe)
$si.UseShellExecute=$false
$si.WorkingDirectory=$base
$si.Environment['APPDATA']=$roaming
$si.Environment['LOCALAPPDATA']=$local
foreach($name in @($si.Environment.Keys)) {
    if($name -match '^(ADA|FALSELIGHT)_') { [void]$si.Environment.Remove($name) }
}
function Read-Snapshot($process) {
    $process.Refresh()
    $io=[NotchPerf+Io]::new()
    $hasIo=[NotchPerf]::GetProcessIoCounters($process.Handle,[ref]$io)
    [pscustomobject]@{Cpu=$process.TotalProcessorTime.TotalMilliseconds; Ram=$process.WorkingSet64/1MB
        Private=$process.PrivateMemorySize64/1MB; Handles=$process.HandleCount; Threads=$process.Threads.Count
        Gdi=[NotchPerf]::GetGuiResources($process.Handle,0); User=[NotchPerf]::GetGuiResources($process.Handle,1)
        Switches=[NotchPerf]::Switches($process.Id); Io=$(if($hasIo){$io})}
}
function Wait-Width($window,$initial,$expand) {
    if(![NotchPerf]::PostMessage($window,0x8002,[IntPtr]::Zero,[IntPtr]0x202)){throw 'Tray toggle post failed'}
    $watch=[Diagnostics.Stopwatch]::StartNew()
    do {
        $width=[NotchPerf]::Width($window)
        if($width -gt 0 -and (($expand -and $width -ge $initial*1.7) -or (!$expand -and $width -le $initial+7))){
            return $watch.Elapsed.TotalMilliseconds
        }
        Start-Sleep -Milliseconds 9
    }while($watch.ElapsedMilliseconds -lt 2800)
    throw "No expected window width transition, initial $initial and actual $width"
}
function Measure-Window($process,$window,$mode,$count) {
    $records=@()
    $begin=[long[]]::new(64)
    $finish=[long[]]::new(64)
    $memory=[long[]]::new(8)
    $n=[NotchPerf]::sample_gpu($process.Handle,$begin,$begin.Length)
    $before=Read-Snapshot $process
    $watch=[Diagnostics.Stopwatch]::StartNew()
    for($i=0;$i -lt $count;$i++){
        if($mode -eq 'transitions'){[void][NotchPerf]::PostMessage($window,0x8002,[IntPtr]::Zero,[IntPtr]0x202)}
        Start-Sleep -Seconds 1
        $records+=Read-Snapshot $process
    }
    $seconds=$watch.Elapsed.TotalSeconds
    $after=$records[-1]
    $n2=[NotchPerf]::sample_gpu($process.Handle,$finish,$finish.Length)
    $m=[NotchPerf]::sample_memory($process.Handle,$memory,$memory.Length)
    $engines=@(for($i=0;$i -lt [Math]::Min($n,$n2);$i++){
        if($begin[$i] -ge 0 -and $finish[$i] -ge $begin[$i]){($finish[$i]-$begin[$i])/(100000*$seconds)}
    })
    $data=[ordered]@{App=$Product;Profile=$Profile;Feature=$OnlyFeature;Mode=$mode;Seconds=$seconds
        Cpu=($after.Cpu-$before.Cpu)/(10*$seconds*[Environment]::ProcessorCount)
        Gpu=$(if($engines.Count){($engines|Measure-Object -Maximum).Maximum})
        GpuBudgetMiB=$(if($m -gt 0){$memory[0..($m-1)]|ForEach-Object {$_/1MB}})
        SwitchesPerSecond=$(if($before.Switches -ge 0 -and $after.Switches -ge $before.Switches){($after.Switches-$before.Switches)/$seconds})}
    foreach($key in 'Ram','Private','Handles','Threads','Gdi','User'){
        $data[$key]=($records | Measure-Object -Property $key -Average).Average
    }
    if($before.Io -and $after.Io){
        foreach($key in 'Read','Write','Other','ReadBytes','WriteBytes','OtherBytes') {$data["Io$key"]=$after.Io.$key-$before.Io.$key}
    }
    $tcp=netstat -ano -p tcp
    if($LASTEXITCODE -eq 0){
        $data['TcpV4EndpointsAtEnd']=@($tcp | Select-String ("^\s*TCP\s+.*\s+"+$process.Id+"\s*$")).Count
    }
    [pscustomobject]$data | ConvertTo-Json -Compress
}
$starts=@()
$expands=@()
$collapses=@()
$exits=@()
for($trial=1;$trial -le $Launches;$trial++) {
    $watch=[Diagnostics.Stopwatch]::StartNew()
    $process=[Diagnostics.Process]::Start($si)
    $window=[IntPtr]::Zero
    try {
        do{
            if($process.HasExited){throw "$Product launch exited with code $($process.ExitCode)"}
            $window=[NotchPerf]::Window($process.Id,($Product+'Notch'))
            if($window -ne [IntPtr]::Zero){break}
            Start-Sleep -Milliseconds 5
        }while($watch.ElapsedMilliseconds -lt 10000)
        if($window -eq [IntPtr]::Zero){throw 'No notch window'}
        $starts+=$watch.Elapsed.TotalMilliseconds
        $width=[NotchPerf]::Width($window)
        if($trial -eq $Launches -and $Samples -gt 0){
            Start-Sleep -Seconds 3
            Measure-Window $process $window 'collapsed' $Samples
        }
        if(!$IdleOnly){
            $expands+=Wait-Width $window $width $true
            if($trial -eq $Launches -and $Samples -gt 0){
                Start-Sleep -Seconds 1
                Measure-Window $process $window 'expanded' 10
            }
            $collapses+=Wait-Width $window $width $false
            if($trial -eq $Launches -and $Samples -gt 0){
                Start-Sleep -Seconds 1
                Measure-Window $process $window 'transitions' 10
            }
        }
        if($trial -eq $Launches -and $RepeatedTransitions -gt 0){
            Start-Sleep -Seconds 2
            $before=Read-Snapshot $process
            for($j=0;$j -lt $RepeatedTransitions;$j++){
                [void](Wait-Width $window $width $true)
                [void](Wait-Width $window $width $false)
            }
            Start-Sleep -Seconds 2
            [pscustomobject]@{RepeatedTransitions=$RepeatedTransitions;Before=$before;After=(Read-Snapshot $process)}|ConvertTo-Json -Depth 4 -Compress
        }
    } finally {
        if(!$process.HasExited -and $window -ne [IntPtr]::Zero){
            $watch.Restart()
            [void][NotchPerf]::PostMessage($window,0x10,[IntPtr]::Zero,[IntPtr]::Zero)
            if(!$process.WaitForExit(2000)){
                if($Product -ne 'Ada' -or $process.Path -ne $exe){throw "Graceful shutdown timed out for fixture PID $($process.Id)"}
                # Only the disposable Ada binary can require forced cleanup due to the upstream exit bug.
                $process.Kill()
                [void]$process.WaitForExit(5000)
                $exits+=$null
            }elseif($process.ExitCode -eq 0){$exits+=$watch.Elapsed.TotalMilliseconds}
            else{throw "Unexpected exit code $($process.ExitCode)"}
        }
        $process.Dispose()
    }
}
[pscustomobject]@{App=$Product;Profile=$Profile;Size=(Get-Item $exe).Length;StartupMs=$starts;ExpandMs=$expands
    CollapseMs=$collapses;GracefulExitMs=$exits;Power=(powercfg /getactivescheme|Out-String).Trim()
    Session=[Diagnostics.Process]::GetCurrentProcess().SessionId}|ConvertTo-Json -Compress
