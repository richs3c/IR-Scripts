# Quick script for IR Triage.

#------------------------------Constants 

$Version = "v1.3"

$ErrorActionPreference = 'SilentlyContinue'

#-------------------------------



######################
##+ config:

#Path to store files.
$Dirpath = "$env:TEMP" + "\Collection\"

#1. Get Process list
$getprocesses = $True

#2. Get Dnscache
$getdnscache = $True

#3. Get Drive Information
$getdrives = $True

#4. Get Network Information
$getnetwork = $True

#5. Get Prefetch
$getprefetch = $True

#6. Get Hosts
$gethosts = $True

#7. Get Netstat
$getnetstat = $True

#8. Get Scheduled Tasks
$getschedtasks = $True

#9. Get Services 
$getservices = $True

#10. Get Routes
#TBC: $getroutes = $False

#11. Get Arp info.
$getarp = $True

#12. Get Reg
$getreg = $True

#13. Get Wmi
$getwmi = $True

#14. Get IIS Data
$getiis = $False

#ZIP results (if zipping is available....)
$zipresults = $True 



#######################
#
# + Utility Funcs
#


function MakeCommaListString {
    param( [string[]] $array)

$asz_list = $array
$result = ""
$len = $asz_list.length -1

foreach ($entry in $asz_list) {
$result += $entry

    if ($len -ne 0 ) {  
            $result +=  "," 
    } 

    $len -= 1 
}

return $result

}



#
# +  Main Prompt
#
Clear-Host
Write-Output  "----------------------------------------------------------------------------"
Write-Output  " IR Script - $Version`n Script Started at: $(Get-Date -Format g)"
Write-Output  "                                                                            "
Write-Output  " Computer: $env:COMPUTERNAME"
Write-Output  " User: $env:USERNAME"
Write-Output  " Working Directory: $Dirpath"
Write-Output  "----------------------------------------------------------------------------`n`n`n"


if ($getprocesses -eq $True )
{

    #
    # + Processes
    #
    Write-Output "[!] Acquiring Running Processes"
    $out = Get-WmiObject -Class Win32_Process | Select ProcessID,ParentProcessId,ProcessName,ExecutablePath,CommandLine,@{Name='UserName';Expression={$_.GetOwner().Domain+'\'+$_.GetOwner().User}}
    $out | Export-Csv  "$Dirpath$env:COMPUTERNAME-Processes.csv" -NoTypeInformation
}


#
# + DNS Cache - Source: https://richardspowershellblog.wordpress.com/2015/06/28/parsing-ipconfig-displaydns/
#

if ($getdnscache -eq $True )
{

    Write-Output "[!] Acquiring Dns Cache"
    $cache = ipconfig /displaydns
    $arrRecs = @()
    ForEach($strLine in $cache){
        If($strLine -match 'Record Name'){
            
            $hashProp = @{}
            $intLineIndex = $cache.indexOf($strLine)
            ForEach($strSubLine in $cache[$intLineIndex..($intLineIndex + 5)]){
                $arrProp = $strSubLine.split(':')
                
                If($arrProp[0])
                {
                    $arrProp[0] = $arrProp[0].Trim()
                    $hashProp.($arrProp[0].Replace('.','').Trim()) = $arrProp[1].Trim()

               
                }
            }
            if($hashProp){
                $objDNS = New-Object -TypeName PSObject -Property $hashProp
                $arrRecs += $objDNS
            }
        }
    }    

    $arrRecs | Export-Csv "$Dirpath$env:COMPUTERNAME-DNSCache.csv" -NoTypeInformation


}

if ($getdrives -eq $True )
{
    #
    # + Drives
    #
    Write-Output "[!] Acquiring Drive Information"
    $Volumes = Get-WmiObject -Class Win32_Volume | select Label,DeviceID,DriveType,FileSystem,Name,SerialNumber
    $PhysicalDisks =  Get-WmiObject -Class Win32_Diskdrive | select Partitions,DeviceID,Model,Size,Caption
    $LogicalDisks = Get-WmiObject -Class Win32_LogicalDisk | select DeviceID,DriveType,ProviderName,VolumeName

    $Volumes | Export-Csv "$Dirpath$env:COMPUTERNAME-Volumes.csv" -NoTypeInformation
    $PhysicalDisks | Export-Csv "$Dirpath$env:COMPUTERNAME-PhysicalDisks.csv" -NoTypeInformation
    $LogicalDisks | Export-Csv "$Dirpath$env:COMPUTERNAME-LogicalDisks.csv" -NoTypeInformation
}


if ($getnetwork -eq $True )
{
    #
    # + Network Adapter Info
    #

    Write-Output "[!] Acquiring Network Information"
    $Wmiquery = Get-WmiObject -Class Win32_NetworkAdapterConfiguration | select ServiceName,IPAddress,DefaultIPGateway,DHCPEnabled,DNSDomain,Description

    $props = @{ServiceName =  "";IPAddress = "";DefaultIPGateway = "" ;DHCPEnabled = "" ;DNSDomain = "";Description = ""}

    $Adapter = @{}

    foreach ($entry in $Wmiquery) {


    $Adapter[$i] = New-Object psobject -Property $props
    $Adapter[$i].ServiceName = $entry.ServiceName

    if ($entry.IPAddress.Length -gt 0) { $Adapter[$i].IPAddress =  MakeCommaListString($entry.IPAddress) }
    else { $Adapter[$i].IPAddress = "NO_IP_ADDRESS"}

    if ($entry.DefaultIPGateway.Length -gt 0) { $Adapter[$i].DefaultIPGateway =  MakeCommaListString($entry.DefaultIPGateway) }
    else { $Adapter[$i].DefaultIPGateway = "NO_IP_GATEWAY"}

    $Adapter[$i].DHCPEnabled = $entry.DHCPEnabled
    $Adapter[$i].DNSDomain = $entry.DNSDomain
    $Adapter[$i].Description = $entry.Description

    $i++


    }


    $Adapter.Values| Export-Csv "$Dirpath$env:COMPUTERNAME-AdapterInfo.csv" -NoTypeInformation

}

if ($getprefetch -eq $True )
{

    #
    # + Prefetch
    #
    Write-Output "[!] Acquiring Prefetch"
    mkdir $Dirpath"Prefetch" | Out-Null

    Get-ChildItem $env:SystemRoot\Prefetch | select-object Name, FullName, CreationTime, LastAccessTime, LastWriteTime, Mode | Export-Csv "$Dirpath$env:COMPUTERNAME-Prefetch.csv" -NoTypeInformation

    #ZB file/backup mode /TS timestaps /r retries /w waits /NP noprogress
    robocopy $env:SystemRoot\prefetch $Dirpath"Prefetch" /copyall /ZB /TS /r:4 /w:3 /NP | Out-Null

}

if ($gethosts -eq $True )
{
    #
    # + Hosts file
    #
    Write-Output "[!] Acquiring Hosts File"
    Get-Content $env:SystemRoot\system32\drivers\etc\hosts | Out-File "$Dirpath$env:COMPUTERNAME-Hosts.txt"

}

if ($getnetstat -eq $True )
{

    #
    # + Netstat
    #
    Write-Output "[!] Acquiring Netstat Output"
    netstat -ano | Out-File "$Dirpath$env:COMPUTERNAME-Netstat.csv" | Out-Null

}

if ($getschedtasks -eq $True )
{
    #
    # + Scheduled Tasks
    #
    Write-Output "[!] Acquiring Scheduled Tasks"
    schtasks /query /v /fo csv | Out-File "$Dirpath$env:COMPUTERNAME-ScheduledTasks.csv"
}

if ($getservices -eq $True )
{
    #
    # + Services
    #
    Write-Output "[!] Acquiring Services"
    Get-WmiObject win32_service | select Name, DisplayName, State, PathName | Export-Csv "$Dirpath$env:COMPUTERNAME-Services.csv" -NoTypeInformation | Out-Null
}

#if ($getroutes -eq $True )
#{
    #
    # + Routes
    #

    #Get-NetRoute | Export-Csv "$Dirpath$env:COMPUTERNAME-Routes.csv" -NoTypeInformation
#}


if ($getarp -eq $True )
{
    #
    # + ARP table
    #
    Write-Output "[!] Acquiring Arp Table"
    Get-NetNeighbor | Select-Object ifIndex,IPAddress,LinkLayerAddress,State,AddressFamily | Export-Csv "$Dirpath$env:COMPUTERNAME-ArpTable.csv" -NoTypeInformation | Out-Null
}


#really needs to be a CSV...


if ($getreg -eq $True )
{
    Write-Output "[!] Acquiring Registry Information"
    #################################################################################################################
    #
    # + Reg Functions
    #

    #HKCU
    $HKCU_CurrentVersionRun = & reg query "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Run"  2> $null
    $HKCU_RunOnce = & reg query "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\RunOnce"  2> $null

    #HKLM
    $HKLM_CurrentVersionRun = & reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"  2> $null
    $HKLM_RunOnce = & reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce"  2> $null
    $HKLM_Explorerrun = & reg query "HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run" 2> $null
    $HKLM_Bootexec = & reg query "HKLM\SYSTEM\CurrentControlSet\Control\hivelist"  2> $null
    #$HKLM_autochk = & reg query "HKEY_LOCAL_MACHINE\SYSTEM\ControlSet002\Control\Session"  2> $null

    ##Userinit
    $HKLM_Winlogon = & reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon"  2> $null
    #HKLM_notify = & reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\Notify"  2> $null
    $HKLM_boot = & reg query "HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\IniFileMapping\system.ini\boot"  2> $null



    $reg = "

Current User:


HKCU_CurrentVersionRun:
$HKCU_CurrentVersionRun

HKCU_RunOnce:
$HKCU_RunOnce


Local Machine:

HKLM_CurrentVersionRun:
$HKLM_CurrentVersionRun

HKLM_RunOnce:
$HKLM_RunOnce

HKLM_Explorerrun:
$HKLM_Explorerrun


HKLM_Bootexec:
$HKLM_Bootexec


Userinit:

HKLM_Winlogon:
$HKLM_Winlogon

HKLM_boot
$HKLM_boot

    "


    $reg | Out-File "$Dirpath$env:COMPUTERNAME-registry.txt" | Out-Null
}


#Needs further testing.

if ($getwmi -eq $True )
{
    Write-Output "[!] Acquiring WMI Persistance Information"

    ##WMI
    #https://in.security/an-intro-into-abusing-and-identifying-wmi-event-subscriptions-for-persistence/

    $WMI_EventConsumer = Get-WMIObject -Namespace root/Subscription -Class __EventConsumer | Out-File "$Dirpath$env:COMPUTERNAME-WmiConsumers.txt"| Out-Null
    $WMI_EventFilter = Get-WMIObject -Namespace root/Subscription -Class __EventFilter | Out-File "$Dirpath$env:COMPUTERNAME-WmiFilter.txt"| Out-Null 
    $WMI_FilterConsumerBinding = Get-WMIObject -Namespace root/Subscription -Class __FilterToConsumerBinding | Out-File "$Dirpath$env:COMPUTERNAME-WmiBindings.txt"| Out-Null 
	$WMI_MOFDirectory = Get-ChildItem $env:SystemRoot\System32\wbem | Out-File "$Dirpath$env:COMPUTERNAME-WmiMOFDirectory.txt" | Out-Null 

}

#IIS data

if ($getiis -eq $True ) 
{
	Write-Output "[!] Acquiring IIS Information"
	$Running_IIS_Servers = & cmd.exe /c %WINDIR%/system32/inetsrv/appcmd.exe list sites 2> $null
	$Running_IIS_Config =  & cmd.exe /c %WINDIR%/system32/inetsrv/appcmd.exe list sites /config 2> $null
	$Running_IIS_Servers | Out-File "$Dirpath$env:COMPUTERNAME-IIS-Running.txt" | Out-Null
	$Running_IIS_Config | Out-File "$Dirpath$env:COMPUTERNAME-IIS-Config.txt" | Out-Null

}

##################################################################################################################
#
# + CLEANUPcat 
#


#Placeholder.




###################################################################################################################
#
# + Zip Files
#

if($PSVersionTable.PSVersion > 5.0)
{
    Write-Output "[+] Archiving Files "
    if ($zipresults -eq $True )
    {

        Compress-Archive -Path $Dirpath* -CompressionLevel Fastest -DestinationPath $Dirpath"$env:COMPUTERNAME-Collection"

    }
}else{
    Write-Output "[X] Archiving not available. Skipping "
}
Write-Output "[+] Done "
